#!/usr/bin/env python3
"""
00_cost_estimate.py - Price a teacher-generation run before spending money.

Pure-Python (no API key needed). Estimates the serverless/Batch API cost of
running N rows through every model in the config.py price menu, plus the
fine-tuning pricing mechanics. Prices verified 2026-12-01.

Usage:
    python 00_cost_estimate.py --rows 17100
    python 00_cost_estimate.py --rows 100000 --avg-prompt-tokens 650 --avg-completion-tokens 250
    python 00_cost_estimate.py --rows 500 --only "Qwen3.7-Plus,Beam 1.0 501B A23B"

Notes:
- The Batch API bills only for successful responses, so the estimate is an
  upper bound for batch runs of the same volume.
- A documented 50% batch discount applies only to selected models (such as
  openai/whisper-large-v3 and nvidia/parakeet-tdt-0.6b-v3). Check the
  "Batch API price" column per model at https://www.together.ai/pricing.
- For a live per-job fine-tuning estimate, run 04_finetune.py without
  --launch: it uploads the file (free) and calls the platform's
  estimate_price endpoint before creating any billed job.
"""

import argparse
import sys

from config import SERVERLESS_PRICES, STUDENT_MODEL, approx_tokens, display_name_for


def fmt_usd(x):
    return f"${x:,.2f}" if x >= 1 else f"${x:,.4f}"


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("--rows", type=int, default=17_100,
                    help="rows to label (default 17100 = the HF sample size)")
    ap.add_argument("--avg-prompt-tokens", type=int, default=None,
                    help="override prompt token estimate (default: measured ~240 on valkyrie-confluence-sample)")
    ap.add_argument("--avg-completion-tokens", type=int, default=250,
                    help="assumed completion tokens (judge JSON ~250; postmortem ~450)")
    ap.add_argument("--only", type=str, default="",
                    help="comma-separated model display names to include")
    ap.add_argument("--top-n", type=int, default=12,
                    help="how many models to print")
    args = ap.parse_args()

    # Default prompt estimate measured on valkyrie-confluence-sample
    # (system + user prompt, ~4 chars/token). Judge mode.
    sample_prompt_chars = 960
    pt = args.avg_prompt_tokens or approx_tokens("x" * sample_prompt_chars)
    ct = args.avg_completion_tokens
    rows = args.rows

    print(f"Volume: {rows:,} rows | ~{pt} prompt tokens + ~{ct} completion tokens per row")
    print(f"Per model: ~{rows * (pt + ct):,} tokens total\n")

    only = [s.strip().lower() for s in args.only.split(",") if s.strip()]
    rows_out = []
    for name, (pin, pout, _cached) in SERVERLESS_PRICES.items():
        if pin == 0 and pout == 0:
            continue  # skip the free tier in cost ranking
        if only and not any(o in name.lower() for o in only):
            continue
        usd = rows * (pt / 1e6 * pin + ct / 1e6 * pout)
        rows_out.append((usd, name, pin, pout))
    rows_out.sort()

    print(f"{'Model':<28} {'$/1M in':>8} {'$/1M out':>9} {'Est. cost':>12}")
    print("-" * 60)
    for usd, name, pin, pout in rows_out[: args.top_n]:
        print(f"{name:<28} {pin:>8.2f} {pout:>9.2f} {fmt_usd(usd):>12}")
    if not rows_out:
        print("(no matching priced models)")
        return 1

    cheapest = rows_out[0]
    print("-" * 60)
    print(f"Cheapest: {cheapest[1]} at {fmt_usd(cheapest[0])}")
    if rows_out:
        print(f"Free smoke-test tier: Ternary Bonsai 27B ($0.00) - verify it can follow")
        print(f"the JSON contract before spending anything.")

    print(f"\nFine-tuning ({STUDENT_MODEL} as student, LoRA/SFT):")
    print("- Billed per token processed: n_epochs x train tokens + n_evals x val tokens")
    print("- $4.00 minimum per job; failed jobs are fully refunded")
    print("- Live estimate (after building SFT data):  python 04_finetune.py --train sft/train.jsonl")
    return 0


if __name__ == "__main__":
    sys.exit(main())
