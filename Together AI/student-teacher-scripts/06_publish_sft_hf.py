#!/usr/bin/env python3
"""
02_run_batch.py - The teacher-generation batch runner (Together AI Batch API).

Takes the batch_inputs_*.jsonl from step 01, uploads it to the Files API,
creates a batch job against /v1/chat/completions, polls until COMPLETED,
downloads the results (and the error file - a COMPLETED batch can still
contain failed requests), and writes a joined, resumable teacher_outputs
file plus a cost report.

Batch API facts (docs.together.ai, verified 2026-12-01):
- max 50,000 requests per batch; input file up to 100 MB; 10 MB per line
- 24-hour completion window; most batches under 1,000 requests finish in
  minutes; files are retained for 7 days
- results come back in arbitrary order -> join on custom_id
- you are billed only for successful responses
- separate rate-limit pool from the real-time API

Usage:
    export TOGETHER_API_KEY=...
    python 02_run_batch.py --inputs runs/judge_X/batch_inputs_train.jsonl
    python 02_run_batch.py --inputs ... --max-per-batch 10000 --poll 60 --yes
    # after an interrupted run, add --resume to skip already-finished ids
"""

import argparse
import json
import os
import sys
import time

from config import cost_usd, display_name_for, price_for

TERMINAL_OK = ("COMPLETED",)
TERMINAL_BAD = ("FAILED", "EXPIRED", "CANCELLED")
CHUNK_PREFIX = "raw_batch_output"


def read_jsonl(path):
    with open(path, encoding="utf-8") as f:
        return [json.loads(line) for line in f if line.strip()]


def write_jsonl(path, records):
    with open(path, "w", encoding="utf-8") as f:
        for r in records:
            f.write(json.dumps(r) + "\n")


def load_done_ids(out_path):
    if not os.path.exists(out_path):
        return set()
    done = set()
    with open(out_path, encoding="utf-8") as f:
        for line in f:
            if line.strip():
                try:
                    done.add(json.loads(line)["custom_id"])
                except Exception:
                    pass
    return done


def download_file(client, file_id, dest):
    with client.files.with_streaming_response.content(id=file_id) as resp:
        with open(dest, "wb") as f:
            for chunk in resp.iter_bytes():
                f.write(chunk)


def run_chunk(client, chunk_path, out_dir, poll_seconds, ci, n_chunks):
    """Upload one chunk, create+poll its batch, download raw results."""
    name = os.path.basename(chunk_path)
    file_resp = client.files.upload(file=chunk_path, purpose="batch-api", check=False)
    print(f"[chunk {ci + 1}/{n_chunks}] uploaded {name} -> {file_resp.id}")
    response = client.batches.create(input_file_id=file_resp.id,
                                     endpoint="/v1/chat/completions")
    batch = response.job
    print(f"[chunk {ci + 1}/{n_chunks}] batch {batch.id} created; polling "
          f"every {poll_seconds}s (24h window)")
    while True:
        batch = client.batches.retrieve(batch.id)
        print(f"  {batch.status}: {getattr(batch, 'progress', 0) or 0:.0f}%")
        if batch.status in TERMINAL_OK:
            break
        if batch.status in TERMINAL_BAD:
            raise RuntimeError(f"batch {batch.id} ended with {batch.status}")
        time.sleep(poll_seconds)
    raw_out = os.path.join(out_dir, f"{CHUNK_PREFIX}_{ci:02d}.jsonl")
    download_file(client, batch.output_file_id, raw_out)
    print(f"  results -> {raw_out}")
    err_id = getattr(batch, "error_file_id", None)
    if err_id:
        try:
            err_out = os.path.join(out_dir, f"{CHUNK_PREFIX}_{ci:02d}.errors.jsonl")
            download_file(client, err_id, err_out)
            print(f"  error file -> {err_out} (inspect it: COMPLETED batches "
                  "can contain failed lines)")
        except Exception as e:  # noqa: BLE001
            print(f"  warning: could not download error file: {e}")
    return raw_out


def harvest(raw_paths, inputs_path, model_hint):
    """Join raw batch output lines back to inputs on custom_id."""
    inputs = {r["custom_id"]: r for r in read_jsonl(inputs_path)}
    records, usage_total = [], {"prompt_tokens": 0, "completion_tokens": 0, "total_tokens": 0}
    n_err = 0
    for raw_path in raw_paths:
        for line in read_jsonl(raw_path) if os.path.exists(raw_path) else []:
            cid = line.get("custom_id")
            if cid not in inputs:
                continue
            resp = line.get("response") or {}
            status_code = resp.get("status_code")
            body = resp.get("body") or {}
            model = (inputs[cid]["body"]).get("model", model_hint)
            if status_code == 200 and body.get("choices"):
                msg = body["choices"][0].get("message", {}).get("content", "")
                usage = body.get("usage", {}) or {}
                for k in usage_total:
                    usage_total[k] += usage.get(k, 0) or 0
                records.append({"custom_id": cid, "model": model, "content": msg,
                                "status_code": status_code,
                                "usage": {k: usage.get(k, 0) for k in
                                          ("prompt_tokens", "completion_tokens", "total_tokens")}})
            else:
                n_err += 1
                records.append({"custom_id": cid, "model": model, "content": None,
                                "status_code": status_code or "missing",
                                "error": json.dumps(resp)[:500]})
    records.sort(key=lambda r: r["custom_id"])
    # Defensively de-duplicate: if a custom_id appears more than once
    # (overlapping chunks, retried chunks), keep the successful response.
    deduped = {}
    for r in records:
        prev = deduped.get(r["custom_id"])
        if prev is None or (r["status_code"] == 200 and prev["status_code"] != 200):
            deduped[r["custom_id"]] = r
    records = [deduped[k] for k in sorted(deduped)]
    n_err = sum(1 for r in records if r["status_code"] != 200)
    return records, usage_total, n_err


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("--inputs", required=True, help="batch_inputs_*.jsonl from step 01")
    ap.add_argument("--out-dir", default=None, help="dir of the inputs file (default)")
    ap.add_argument("--max-per-batch", type=int, default=10_000,
                    help="requests per batch job (hard max 50,000; best practice 1k-10k)")
    ap.add_argument("--poll", type=int, default=30, help="poll interval seconds (30-60)")
    ap.add_argument("--resume", action="store_true",
                    help="skip custom_ids already present in the outputs file")
    ap.add_argument("--yes", action="store_true", help="skip the cost confirmation prompt")
    args = ap.parse_args()

    in_path = os.path.abspath(args.inputs)
    out_dir = args.out_dir or os.path.dirname(in_path)
    out_path = os.path.join(out_dir, "teacher_outputs.jsonl")
    report_path = os.path.join(out_dir, "batch_cost_report.json")
    os.makedirs(out_dir, exist_ok=True)

    from together import Together
    client = Together()  # reads TOGETHER_API_KEY

    lines = read_jsonl(in_path)
    if not lines:
        print("empty input file"); return 1
    models = {l["body"].get("model") for l in lines}
    if len(models) != 1:
        print(f"ERROR: a batch must be single-model, found {models}"); return 1
    model = models.pop()

    if args.resume:
        done = load_done_ids(out_path)
        before = len(lines)
        lines = [l for l in lines if l["custom_id"] not in done]
        print(f"resume: {before - len(lines)} already done, {len(lines)} to go")
    if not lines:
        print("nothing to do"); return 0

    size_mb = os.path.getsize(in_path) / 1e6
    if size_mb > 100:
        print(f"ERROR: input file {size_mb:.1f} MB exceeds the 100 MB batch limit; "
              "reduce --max-per-batch? no - split the INPUT file in step 01")
        return 1

    # ---- cost confirmation ----
    est_in = sum((len(json.dumps(l)) // 4) for l in lines)
    price = price_for(model)
    est_usd = cost_usd(model, est_in, len(lines) * 250)
    print(f"\nAbout to run {len(lines):,} requests on model {model}")
    print(f"({display_name_for(model)}; input file {size_mb:.1f} MB)")
    if est_usd is not None:
        print(f"Rough cost estimate: ${est_usd:,.2f} (upper bound; batch bills "
              "only successful responses)")
    else:
        print("Cost estimate: unknown model - add it to config.py SERVERLESS_PRICES")
    if not args.yes:
        reply = input("Proceed? [y/N] ").strip().lower()
        if reply not in ("y", "yes"):
            print("aborted (nothing was charged)"); return 1

    # ---- chunk, run, harvest ----
    tmp_dir = os.path.join(out_dir, "chunks")
    os.makedirs(tmp_dir, exist_ok=True)
    chunks = chunk_file_to_disk(in_path, tmp_dir, args.max_per_batch)
    raw_paths = []
    interrupted = False
    try:
        for ci, (chunk_path, _n) in enumerate(chunks):
            raw_paths.append(run_chunk(client, chunk_path, out_dir, args.poll, ci, len(chunks)))
    except (KeyboardInterrupt, RuntimeError) as e:
        interrupted = True
        print(f"\nInterrupted: {e}")
        print("Raw results so far are kept. Re-run with --resume to continue.")

    records, usage_total, n_err = harvest(raw_paths, in_path, model)
    write_jsonl(out_path, records)

    usd = cost_usd(model, usage_total["prompt_tokens"], usage_total["completion_tokens"])
    report = {
        "model": model, "display_name": display_name_for(model),
        "requests_input": len(lines), "records_written": len(records),
        "failed_lines": n_err,
        "prompt_tokens": usage_total["prompt_tokens"],
        "completion_tokens": usage_total["completion_tokens"],
        "cost_usd": usd,
        "cost_note": None if usd is not None else
            "model not in config.py price table - add it and re-check",
    }
    with open(report_path, "w", encoding="utf-8") as f:
        json.dump(report, f, indent=2)
    print(json.dumps(report, indent=2))
    print(f"\nWrote {out_path}")
    if not interrupted:
        print(f"Next: python 03_build_sft.py --inputs {in_path} --outputs {out_path}")
    return 1 if interrupted else (0 if n_err == 0 else 2)


def chunk_file_to_disk(input_path, tmp_dir, max_per_batch):
    with open(input_path, encoding="utf-8") as f:
        lines = [line for line in f if line.strip()]
    chunks = []
    for ci in range(0, len(lines), max_per_batch):
        chunk_path = os.path.join(tmp_dir, f"chunk_{len(chunks):02d}.jsonl")
        with open(chunk_path, "w", encoding="utf-8") as f:
            f.writelines(lines[ci: ci + max_per_batch])
        chunks.append((chunk_path, len(lines[ci: ci + max_per_batch])))
    return chunks


if __name__ == "__main__":
    sys.exit(main())
