#!/usr/bin/env python3
"""
04_finetune.py - Launch the LoRA distillation job on Together AI.

Uploads the SFT dataset (upload is free; the platform validates it), waits
for server-side validation to reach COMPLETED, and prints a live price
estimate via client.fine_tuning.estimate_price(). Nothing is billed until
you re-run with --launch.

Pricing mechanics (docs.together.ai, 2026-12-01):
- billed per token processed:
    total = n_epochs x train_tokens + n_evals x validation_tokens
- $4.00 minimum per job; failed jobs are fully refunded
- after training, hosting on a dedicated endpoint is billed separately

Usage:
    export TOGETHER_API_KEY=...
    # Dry run (recommended first): upload + estimate, no job created
    python 04_finetune.py --train sft/judge_v1/train.jsonl \
        --validation sft/judge_v1/validation.jsonl

    # Real run: creates a billed job and polls it to completion
    python 04_finetune.py --train sft/judge_v1/train.jsonl \
        --validation sft/judge_v1/validation.jsonl \
        --suffix valkyrie-sft-v1 --launch
"""

import argparse
import json
import os
import sys
import time

from config import STUDENT_MODEL

JOB_STATES_TERMINAL = ("completed", "error", "cancelled")
POLL_SECONDS = 60
SAFETY_HOURS = 6


def wait_for_file(client, file_id):
    while True:
        meta = client.files.retrieve(file_id)
        status = meta.processing_status
        if status == "COMPLETED":
            return meta
        if status in ("INVALID_FORMAT", "FAILED"):
            raise SystemExit(f"file {file_id} rejected: "
                             f"{getattr(meta, 'validation_report', status)}")
        print(f"  file {file_id}: {status}")
        time.sleep(5)


def upload(client, path):
    print(f"Uploading {path} ...")
    resp = client.files.upload(file=path, purpose="fine-tune", check=True)
    print(f"  -> {resp.id}")
    meta = wait_for_file(client, resp.id)
    return resp.id, meta


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("--train", required=True, help="sft train.jsonl")
    ap.add_argument("--validation", default=None, help="sft validation.jsonl")
    ap.add_argument("--model", default=STUDENT_MODEL,
                    help=f"base model to fine-tune (default {STUDENT_MODEL})")
    ap.add_argument("--suffix", default="valkyrie-sft-v1",
                    help="appended to the output model name (max 64 chars)")
    ap.add_argument("--n-epochs", type=int, default=3)
    ap.add_argument("--learning-rate", type=float, default=1e-5)
    ap.add_argument("--n-checkpoints", type=int, default=1)
    ap.add_argument("--n-evals", type=int, default=10,
                    help="evaluations against the validation file (needs --validation)")
    ap.add_argument("--full", action="store_true",
                    help="full fine-tune instead of LoRA")
    ap.add_argument("--launch", action="store_true",
                    help="actually create the billed job (without it: estimate only)")
    ap.add_argument("--wandb-key-env", default="WANDB_API_KEY",
                    help="env var holding an optional W&B key")
    args = ap.parse_args()

    from together import Together
    client = Together()

    train_id, _ = upload(client, args.train)
    val_id = None
    if args.validation:
        val_id, _ = upload(client, args.validation)

    # ---- live price estimate (free) ----
    print("\nRequesting a live price estimate ...")
    try:
        estimate = client.fine_tuning.estimate_price(
            training_file=train_id,
            model=args.model,
            n_epochs=args.n_epochs,
            training_method={"method": "sft"},
            training_type={"type": "Full"} if args.full else
                           {"type": "Lora", "lora_r": 8},
        )
        print(json.dumps(estimate, indent=2, default=str))
    except Exception as e:  # noqa: BLE001
        print(f"estimate_price unavailable ({e.__class__.__name__}: {e})")
        print("The CLI prints an estimate too:  tg fine-tuning create ... (before confirming)")

    if not args.launch:
        print("\nDry run complete - NO job was created, nothing billed.")
        print(f"Re-run with --launch to fine-tune {args.model} "
              f"(${4:.2f} minimum charge applies at job creation).")
        return 0

    # ---- create the job ----
    kwargs = dict(
        training_file=train_id,
        model=args.model,
        n_epochs=args.n_epochs,
        n_checkpoints=args.n_checkpoints,
        learning_rate=args.learning_rate,
        train_on_inputs="auto",
        suffix=args.suffix,
        lora=not args.full,
    )
    if val_id:
        kwargs["validation_file"] = val_id
        kwargs["n_evals"] = args.n_evals
    wb = os.environ.get(args.wandb_key_env)
    if wb:
        kwargs["wandb_api_key"] = wb

    job = client.fine_tuning.create(**kwargs)
    print(f"\nJob created: {job.id} (states: pending -> queued -> running -> "
          "uploading -> completed)")

    deadline = time.time() + SAFETY_HOURS * 3600
    while True:
        status = client.fine_tuning.retrieve(id=job.id)
        print(f"  {status.status}")
        if status.status in JOB_STATES_TERMINAL:
            break
        if time.time() > deadline:
            raise SystemExit(f"Job still {status.status} after {SAFETY_HOURS}h; "
                             f"check the dashboard for {job.id}")
        time.sleep(POLL_SECONDS)

    if status.status != "completed":
        print(f"Job ended with status {status.status}; failed jobs are refunded.")
        return 2

    model_object_id = getattr(status, "api_model_object_id", None) or \
        getattr(status, "model_object_id", None)
    print(f"\nFine-tune completed.")
    print(f"  job id           : {job.id}")
    print(f"  model object id  : {model_object_id}")
    print(f"  model object name: {getattr(status, 'api_model_object_name', None) or getattr(status, 'model_object_name', None)}")
    print("\nDeploy it (dedicated endpoint, billed per minute while running):")
    print(f"  tg endpoints deploy \"{model_object_id}\" --endpoint valkyrie-student")
    print(f"  tg endpoints get <ENDPOINT_ID>   # until DEPLOYMENT_STATE_READY")
    print("Then evaluate:  python 05_eval_student.py --help")
    return 0


if __name__ == "__main__":
    sys.exit(main())
