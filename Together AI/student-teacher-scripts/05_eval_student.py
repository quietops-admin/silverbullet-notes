#!/usr/bin/env python3
"""
05_eval_student.py - Score a model's decisions against ground truth.

Runs the held-out eval rows (batch_inputs_eval.jsonl from step 01) through
any model - the teacher (serverless id), or your fine-tuned student
(dedicated endpoint string like "your-project-slug/valkyrie-student") -
with bounded concurrency, retries, and a resumable checkpoint file. Then
computes agreement with the pipeline's ground-truth direction.

Works in direct chat mode (works for both serverless ids and dedicated
endpoint strings; endpoint strings need --base-url
https://api-inference.together.ai).

Usage:
    export TOGETHER_API_KEY=...
    # Evaluate the teacher itself on held-out rows (baseline):
    python 05_eval_student.py \
        --eval-inputs runs/judge_X/batch_inputs_eval.jsonl \
        --meta runs/judge_X/rows_meta.jsonl \
        --model meta-models/Muse-Glimmer-30B --tag teacher

    # Evaluate your fine-tuned student on its dedicated endpoint:
    python 05_eval_student.py \
        --eval-inputs runs/judge_X/batch_inputs_eval.jsonl \
        --meta runs/judge_X/rows_meta.jsonl \
        --model your-project-slug/valkyrie-student \
        --base-url https://api-inference.together.ai --tag student

    # Compare student vs teacher run (agreement):
    python 05_eval_student.py ... --tag student --compare-with evals/teacher.jsonl
"""

import argparse
import asyncio
import json
import os
import sys

from config import (approx_tokens, cost_usd, display_name_for,
                    parse_teacher_json)

DEFAULT_BASE_URL = "https://api.together.ai"
INFERENCE_BASE_URL = "https://api-inference.together.ai"


def read_jsonl(path):
    with open(path, encoding="utf-8") as f:
        return [json.loads(line) for line in f if line.strip()]


def done_ids(path):
    ids = set()
    if os.path.exists(path):
        for rec in read_jsonl(path):
            if rec.get("content"):
                ids.add(rec["custom_id"])
    return ids


async def run_one(client, model, body, semaphore, retries=3):
    async with semaphore:
        for attempt in range(retries + 1):
            try:
                resp = await client.chat.completions.create(
                    model=model,
                    messages=body["messages"],
                    max_tokens=body.get("max_tokens", 400),
                    temperature=body.get("temperature", 0.0),
                )
                msg = resp.choices[0].message.content
                usage = getattr(resp, "usage", None)
                return {
                    "custom_id": None,  # filled by caller
                    "model": model,
                    "content": msg,
                    "usage": {"prompt_tokens": getattr(usage, "prompt_tokens", 0) or 0,
                              "completion_tokens": getattr(usage, "completion_tokens", 0) or 0},
                }
            except Exception as e:  # noqa: BLE001
                if attempt == retries:
                    return {"custom_id": None, "model": model, "content": None,
                            "error": f"{e.__class__.__name__}: {e}"}
                await asyncio.sleep(2 ** attempt)


async def run_all(client, model, lines, out_path, concurrency, resume):
    semaphore = asyncio.Semaphore(concurrency)
    checkpoint = done_ids(out_path) if resume else set()
    with open(out_path, "a", encoding="utf-8") as f_out:
        async def guarded(line):
            rec = await run_one(client, model, line["body"], semaphore)
            rec["custom_id"] = line["custom_id"]
            f_out.write(json.dumps(rec) + "\n")
            f_out.flush()
            return rec

        todo = [l for l in lines if l["custom_id"] not in checkpoint]
        print(f"{len(lines)} rows, {len(lines) - len(todo)} already done, "
              f"concurrency {concurrency}")
        done = 0
        results = []
        for fut in asyncio.as_completed([guarded(l) for l in todo]):
            results.append(await fut)
            done += 1
            if done % 25 == 0 or done == len(todo):
                print(f"  {done}/{len(todo)}")
        return results


def metrics(runs_path, meta_path, compare_path=None):
    metas = {r["custom_id"]: r.get("row", {}) for r in read_jsonl(meta_path)}
    runs = read_jsonl(runs_path)
    n = parse_ok = 0
    correct = 0
    conf_right, conf_wrong = [], []
    by_outcome = {}
    parse_fail_examples = []
    for rec in runs:
        if not rec.get("content"):
            continue
        n += 1
        parsed = parse_teacher_json(rec["content"])
        if parsed is None or "direction" not in parsed:
            if len(parse_fail_examples) < 3:
                parse_fail_examples.append(rec["content"][:120])
            continue
        parse_ok += 1
        truth = str(metas.get(rec["custom_id"], {}).get("direction", "")).upper()
        if truth not in ("LONG", "SHORT"):
            continue
        ok = parsed["direction"] == truth
        correct += 1 if ok else 0
        (conf_right if ok else conf_wrong).append(parsed["confidence"])
        outcome = str(metas[rec["custom_id"]].get("outcome", "?"))
        d = by_outcome.setdefault(outcome, {"n": 0, "ok": 0})
        d["n"] += 1
        d["ok"] += 1 if ok else 0

    out = {
        "runs": len(runs), "scored": n, "parse_ok": parse_ok,
        "parse_rate": round(parse_ok / n, 4) if n else None,
        "direction_accuracy": round(correct / parse_ok, 4) if parse_ok else None,
        "mean_confidence_correct": round(sum(conf_right) / len(conf_right), 4) if conf_right else None,
        "mean_confidence_wrong": round(sum(conf_wrong) / len(conf_wrong), 4) if conf_wrong else None,
        "by_outcome": {k: {"n": v["n"], "accuracy": round(v["ok"] / v["n"], 4)}
                       for k, v in sorted(by_outcome.items())},
        "parse_fail_examples": parse_fail_examples,
    }

    if compare_path:
        other = {r["custom_id"]: r for r in read_jsonl(compare_path) if r.get("content")}
        same = both = 0
        for rec in runs:
            o = other.get(rec["custom_id"])
            if not o:
                continue
            p1, p2 = parse_teacher_json(rec["content"]), parse_teacher_json(o["content"])
            if p1 and p2 and "direction" in p1 and "direction" in p2:
                both += 1
                same += 1 if p1["direction"] == p2["direction"] else 0
        out["agreement_with_compare"] = round(same / both, 4) if both else None
        out["agreement_n"] = both
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("--eval-inputs", required=True, help="batch_inputs_eval.jsonl")
    ap.add_argument("--meta", required=True, help="rows_meta.jsonl")
    ap.add_argument("--model", required=True,
                    help="serverless model id OR dedicated endpoint string")
    ap.add_argument("--base-url", default=DEFAULT_BASE_URL,
                    help=f"{DEFAULT_BASE_URL} for serverless ids; "
                         f"{INFERENCE_BASE_URL} for dedicated endpoints")
    ap.add_argument("--tag", default=None, help="run tag (default: model name)")
    ap.add_argument("--out-dir", default="evals")
    ap.add_argument("--concurrency", type=int, default=8)
    ap.add_argument("--resume", action="store_true")
    ap.add_argument("--compare-with", default=None,
                    help="another run file (e.g. evals/teacher.jsonl) for agreement")
    ap.add_argument("--gate", type=float, default=None,
                    help="exit code 3 if direction accuracy is below this "
                         "(e.g. 0.60) - useful as a release gate)")
    args = ap.parse_args()

    os.makedirs(args.out_dir, exist_ok=True)
    tag = args.tag or args.model.replace("/", "_").replace(":", "-")
    runs_path = os.path.join(args.out_dir, f"{tag}.jsonl")

    from together import AsyncTogether
    client = AsyncTogether(base_url=args.base_url)

    lines = read_jsonl(args.eval_inputs)
    asyncio.run(run_all(client, args.model, lines, runs_path,
                        args.concurrency, args.resume))

    m = metrics(runs_path, args.meta, args.compare_with)
    usage = {"prompt_tokens": 0, "completion_tokens": 0}
    for rec in read_jsonl(runs_path):
        u = rec.get("usage") or {}
        usage["prompt_tokens"] += u.get("prompt_tokens", 0)
        usage["completion_tokens"] += u.get("completion_tokens", 0)
    usd = cost_usd(args.model, usage["prompt_tokens"], usage["completion_tokens"])
    m["usage"] = usage
    m["cost_usd"] = usd
    m["model"] = args.model

    report_path = os.path.join(args.out_dir, f"{tag}_report.json")
    with open(report_path, "w", encoding="utf-8") as f:
        json.dump(m, f, indent=2)
    print(json.dumps(m, indent=2))

    print(f"\nReport: {report_path}")
    print(f"Runs:   {runs_path}")
    if args.gate is not None:
        acc = m["direction_accuracy"] or 0.0
        if acc < args.gate:
            print(f"GATE FAILED: direction accuracy {acc:.2%} < {args.gate:.2%}")
            return 3
        print(f"gate passed: {acc:.2%} >= {args.gate:.2%}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
