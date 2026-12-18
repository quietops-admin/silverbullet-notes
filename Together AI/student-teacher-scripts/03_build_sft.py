#!/usr/bin/env python3
"""
03_build_sft.py - Turn teacher outputs into a Together fine-tuning dataset.

Joins the batch inputs (prompts) with the teacher outputs on custom_id,
parses the teacher's JSON decision, re-serializes it cleanly, and writes a
conversational-format JSONL (schema per docs.together.ai fine-tuning):

    {"messages": [{"role": "system", ...}, {"role": "user", ...},
                   {"role": "assistant", ...}], "weight": <float>}

Label policies (judge mode):
  weighted    teacher agrees with the pipeline's ground-truth direction ->
              weight 1.0; disagrees -> 0.35 (disagreement still teaches
              calibration; this is the default)
  agree-only  keep only rows where teacher direction == ground truth
  keep-all    weight everything 1.0 (use for postmortem-style data)

Also runs the SDK's local structure check (together.lib.utils.check_file)
on the train file when the package is installed.

Usage:
    python 03_build_sft.py \
        --inputs runs/judge_X/batch_inputs_train.jsonl \
        --outputs runs/judge_X/teacher_outputs.jsonl \
        --meta runs/judge_X/rows_meta.jsonl \
        --out-dir sft/judge_v1
"""

import argparse
import json
import os
import sys

from config import approx_tokens, parse_teacher_json

POLICIES = ("weighted", "agree-only", "keep-all")


def read_jsonl(path):
    with open(path, encoding="utf-8") as f:
        return [json.loads(line) for line in f if line.strip()]


def write_jsonl(path, records):
    with open(path, "w", encoding="utf-8") as f:
        for r in records:
            f.write(json.dumps(r) + "\n")


def assistant_text(parsed):
    return json.dumps(parsed, ensure_ascii=False)


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("--inputs", required=True, help="batch_inputs_train.jsonl")
    ap.add_argument("--outputs", required=True, help="teacher_outputs.jsonl")
    ap.add_argument("--meta", required=True, help="rows_meta.jsonl (ground truth)")
    ap.add_argument("--out-dir", default="sft/judge_v1")
    ap.add_argument("--label-policy", choices=POLICIES, default="weighted")
    ap.add_argument("--agree-weight", type=float, default=1.0)
    ap.add_argument("--disagree-weight", type=float, default=0.35)
    ap.add_argument("--val-frac", type=float, default=0.05,
                    help="validation fraction carved from the kept rows")
    ap.add_argument("--mode", choices=["judge", "postmortem"], default="judge",
                    help="tag + agreement logic (postmortem: agreement ignored)")
    args = ap.parse_args()

    inputs = {r["custom_id"]: r for r in read_jsonl(args.inputs)}
    outputs = {r["custom_id"]: r for r in read_jsonl(args.outputs)}
    metas = {r["custom_id"]: r for r in read_jsonl(args.meta)}

    os.makedirs(args.out_dir, exist_ok=True)
    stats = {"policy": args.label_policy, "mode": args.mode,
             "inputs": len(inputs), "outputs": len(outputs),
             "joined": 0, "missing_output": 0, "parsed_ok": 0, "parse_failed": 0,
             "agreement": None, "kept": 0, "dropped_parse": 0, "dropped_disagree": 0,
             "weight_sum": 0.0, "prompt_tokens": 0, "completion_tokens": 0}

    records = []
    missing = 0
    agree = disagree = 0
    for cid, inp in inputs.items():
        out = outputs.get(cid)
        if out is None or not out.get("content"):
            missing += 1
            continue
        stats["joined"] += 1
        parsed = parse_teacher_json(out["content"])
        if parsed is None or (args.mode == "judge" and not parsed.get("rationale")):
            stats["parse_failed"] += 1
            continue
        stats["parsed_ok"] += 1
        system = inp["body"]["messages"][0]["content"]
        user = inp["body"]["messages"][1]["content"]
        stats["prompt_tokens"] += approx_tokens(system) + approx_tokens(user)
        stats["completion_tokens"] += approx_tokens(out["content"])

        row = metas.get(cid, {}).get("row", {})
        truth = str(row.get("direction", "")).upper()
        if args.mode == "judge" and truth in ("LONG", "SHORT"):
            if parsed["direction"] == truth:
                agree += 1
            else:
                disagree += 1
            if args.label_policy == "agree-only" and parsed["direction"] != truth:
                stats["dropped_disagree"] += 1
                continue
        weight = 1.0
        if args.mode == "judge" and args.label_policy == "weighted":
            weight = args.agree_weight if parsed["direction"] == truth else args.disagree_weight
        rec = {"messages": [{"role": "system", "content": system},
                            {"role": "user", "content": user},
                            {"role": "assistant", "content": assistant_text(parsed)}]}
        if weight != 1.0:
            rec["weight"] = round(weight, 3)
        records.append(rec)
        stats["weight_sum"] += weight

    stats["kept"] = len(records)
    stats["missing_output"] = missing
    if agree + disagree:
        stats["agreement"] = round(agree / (agree + disagree), 4)

    # Time-ordered split: validation = last fraction (chronology preserved).
    n_val = int(round(len(records) * args.val_frac)) if args.val_frac > 0 else 0
    n_val = min(n_val, max(0, len(records) - 1))
    train, val = records[: len(records) - n_val], records[len(records) - n_val:]
    train_path = os.path.join(args.out_dir, "train.jsonl")
    val_path = os.path.join(args.out_dir, "validation.jsonl")
    write_jsonl(train_path, train)
    write_jsonl(val_path, val)
    stats["train"] = len(train)
    stats["validation"] = len(val)
    stats["approx_sft_tokens_per_epoch"] = stats["prompt_tokens"] + stats["completion_tokens"]

    # Local structural check (same check the SDK runs on upload).
    try:
        from together.lib.utils import check_file
        report = check_file(train_path)
        stats["sdk_check"] = bool(report.get("is_check_passed"))
        print(f"SDK structure check on train.jsonl: "
              f"{'PASS' if stats['sdk_check'] else 'FAIL'} "
              f"({report.get('num_samples')} samples)")
    except Exception as e:  # noqa: BLE001
        stats["sdk_check"] = f"skipped ({e.__class__.__name__})"

    with open(os.path.join(args.out_dir, "build_stats.json"), "w", encoding="utf-8") as f:
        json.dump(stats, f, indent=2)
    print(json.dumps(stats, indent=2))
    print(f"\nWrote:\n  {train_path} ({len(train)} rows)\n  {val_path} ({len(val)} rows)")
    print(f"Next: python 04_finetune.py --train {train_path} "
          f"{'--validation ' + val_path if val else ''}".rstrip())
    return 0


if __name__ == "__main__":
    sys.exit(main())
