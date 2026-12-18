#!/usr/bin/env python3
"""
01_make_teacher_inputs.py - Build Batch API input files from your dataset.

Reads the Valkyrie signal rows (from the Hugging Face Hub or a local
CSV/Parquet export of the full dataset), builds teacher prompts, and
writes:

  batch_inputs_train.jsonl  Batch API lines: {"custom_id", "body": {model, messages, ...}}
  batch_inputs_eval.jsonl   Same shape, held-out rows used later by 05_eval_student.py
  rows_meta.jsonl           custom_id -> original row (ground truth for evaluation)

The "judge" mode (default) hides every outcome column so the teacher cannot
leak the label the student must learn. "postmortem" mode includes the
realized outcome and produces explanation data instead.

Usage:
    # From the public sample on the Hub (needs no HF token):
    python 01_make_teacher_inputs.py \
        --source crucible-data/valkyrie-confluence-sample \
        --model meta-models/Muse-Glimmer-30B \
        --out-dir runs/glimmer

    # From a local export of the FULL dataset:
    python 01_make_teacher_inputs.py \
        --source /path/to/valkyrie_full.csv \
        --model meta-models/Muse-Glimmer-30B \
        --mode judge --eval-frac 0.05 --out-dir runs/glimmer

    # Small pilot first (always recommended):
    python 01_make_teacher_inputs.py --source ... --model ... --limit 100 --out-dir runs/pilot
"""

import argparse
import json
import os
import random
import sys

from config import (DEFAULT_GENERATION, LEAKY_COLUMNS, build_messages,
                    approx_tokens, display_name_for)

MAX_CUSTOM_ID_LEN = 64  # Batch API contract (docs.together.ai)


def load_rows(source):
    """Load rows from a HF repo id or a local csv/parquet file."""
    from datasets import load_dataset

    if os.path.isfile(source):
        ds = load_dataset("csv", data_files=source, split="train")
    elif source.endswith((".parquet", ".pq")):
        ds = load_dataset("parquet", data_files=source, split="train")
    else:
        ds = load_dataset(source, split="train")
    return [dict(r) for r in ds]


def make_line(custom_id, model, system, user, max_tokens, temperature):
    body = {
        "model": model,
        "messages": [
            {"role": "system", "content": system},
            {"role": "user", "content": user},
        ],
        "max_tokens": max_tokens,
        "temperature": temperature,
    }
    return {"custom_id": custom_id, "body": body}


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("--source", required=True,
                    help="HF dataset id (e.g. crucible-data/valkyrie-confluence-sample) "
                         "or a local .csv/.parquet path")
    ap.add_argument("--model", required=True,
                    help="EXACT Together model id for the batch body (a batch is single-model). "
                         "Get ids from: tg models list")
    ap.add_argument("--mode", choices=["judge", "postmortem"], default="judge",
                    help="judge = label-only distillation (no leakage); "
                         "postmortem = outcome-aware explanation data")
    ap.add_argument("--out-dir", default=None,
                    help="output dir (default runs/<mode>_<modelsafe>)")
    ap.add_argument("--limit", type=int, default=0,
                    help="use only the first N rows (0 = all)")
    ap.add_argument("--eval-frac", type=float, default=0.05,
                    help="fraction held out for evaluation (default 0.05)")
    ap.add_argument("--split-mode", choices=["time", "random"], default="time",
                    help="'time' takes the LAST rows as eval (respects chronology); "
                         "'random' shuffles with --seed first")
    ap.add_argument("--seed", type=int, default=13)
    ap.add_argument("--temperature", type=float, default=None,
                    help="override generation temperature (default: 0.0 judge / 0.3 postmortem)")
    ap.add_argument("--max-tokens", type=int, default=None,
                    help="override max completion tokens (default: 400 judge / 600 postmortem)")
    ap.add_argument("--skip-invalid", action="store_true",
                    help="drop rows with a non-null invalid_reason")
    args = ap.parse_args()

    gen = DEFAULT_GENERATION[args.mode]
    temperature = args.temperature if args.temperature is not None else gen["temperature"]
    max_tokens = args.max_tokens or gen["max_tokens"]

    model_safe = args.model.replace("/", "__").replace(":", "-")
    out_dir = args.out_dir or f"runs/{args.mode}_{model_safe}"
    os.makedirs(out_dir, exist_ok=True)

    print(f"Loading rows from {args.source} ...")
    rows = load_rows(args.source)
    n_all = len(rows)
    if args.skip_invalid:
        n_before = len(rows)
        rows = [r for r in rows if not r.get("invalid_reason")]
        skipped_invalid = n_before - len(rows)
    else:
        skipped_invalid = 0
    if args.limit:
        rows = rows[: args.limit]
    if not rows:
        print("No rows after filtering."); return 1

    if args.split_mode == "random":
        random.Random(args.seed).shuffle(rows)
    n_eval = max(1, int(round(len(rows) * args.eval_frac))) if args.eval_frac > 0 else 0
    n_eval = min(n_eval, len(rows) - 1) if len(rows) > 1 else 0
    eval_rows = rows[len(rows) - n_eval:] if n_eval else []
    train_rows = rows[: len(rows) - n_eval] if n_eval else rows

    paths = {k: os.path.join(out_dir, k) for k in
             ("batch_inputs_train.jsonl", "batch_inputs_eval.jsonl", "rows_meta.jsonl")}
    meta_f = open(paths["rows_meta.jsonl"], "w", encoding="utf-8")
    train_f = open(paths["batch_inputs_train.jsonl"], "w", encoding="utf-8")
    eval_f = open(paths["batch_inputs_eval.jsonl"], "w", encoding="utf-8")

    stats = {"source": args.source, "model": args.model, "mode": args.mode,
             "rows_loaded": n_all, "rows_used": len(rows),
             "rows_skipped_invalid": skipped_invalid,
             "train": len(train_rows), "eval": len(eval_rows),
             "prompt_tokens_total": 0, "temperature": temperature, "max_tokens": max_tokens}

    def emit(row, i, fh):
        system, user = build_messages(row, args.mode)
        custom_id = f"row-{i:06d}"
        assert len(custom_id) <= MAX_CUSTOM_ID_LEN
        fh.write(json.dumps(make_line(custom_id, args.model, system, user,
                                      max_tokens, temperature)) + "\n")
        meta = {"custom_id": custom_id, "row": row}
        meta_f.write(json.dumps(meta) + "\n")
        stats["prompt_tokens_total"] += approx_tokens(system) + approx_tokens(user)

    for i, row in enumerate(train_rows):
        emit(row, i, train_f)
    for j, row in enumerate(eval_rows):
        emit(row, len(train_rows) + j, eval_f)

    for fh in (meta_f, train_f, eval_f):
        fh.close()

    # Sanity: judge mode prompts must not contain leaked columns' values.
    if args.mode == "judge":
        with open(paths["batch_inputs_train.jsonl"], encoding="utf-8") as f:
            first = json.loads(f.readline())
        user_text = first["body"]["messages"][1]["content"]
        leaked = [c for c in LEAKY_COLUMNS if f"{c}=" in user_text]
        if leaked:
            print(f"WARNING: judge prompt contains leaky columns: {leaked}")

    print(json.dumps(stats, indent=2))
    print(f"\nWrote:\n  {paths['batch_inputs_train.jsonl']}"
          f"\n  {paths['batch_inputs_eval.jsonl']}"
          f"\n  {paths['rows_meta.jsonl']}")
    print(f"\nNext: python 02_run_batch.py --inputs {paths['batch_inputs_train.jsonl']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
