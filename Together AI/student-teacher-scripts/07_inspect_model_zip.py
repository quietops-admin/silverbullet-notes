#!/usr/bin/env python3
"""
07_inspect_model_zip.py - You found the zipped models. Now what?

Safely inspects a zipped (or unzipped) model directory and tells you:
  - what is actually inside (files, sizes, formats)
  - safetensors vs PyTorch .bin vs LoRA adapter (adapter_config.json)
  - architecture from config.json (model_type, layers, hidden size, dtype)
  - approximate parameter count from file sizes
  - what is missing for a clean Hugging Face upload
  - the exact commands to publish and to serve it on Together AI

Nothing is uploaded and nothing is billed. Use --extract-to to unpack.

Usage:
    python 07_inspect_model_zip.py --zip /path/to/qwen_student.zip
    python 07_inspect_model_zip.py --dir /path/to/unzipped_model
    python 07_inspect_model_zip.py --zip model.zip --extract-to ./qwen_student
"""

import argparse
import json
import os
import sys
import zipfile

TOKENIZER_FILES = ("tokenizer.json", "tokenizer_config.json",
                   "special_tokens_map.json", "vocab.json", "merges.txt",
                   "tokenizer.model")
CONFIG_FILE = "config.json"
LORA_MARKER = "adapter_config.json"

BYTES_PER_PARAM = {"fp16": 2, "bf16": 2, "fp32": 4, "fp8": 1, "int8": 1}


def human(n):
    for unit in ("B", "KB", "MB", "GB"):
        if n < 1024 or unit == "GB":
            return f"{n:.1f} {unit}" if unit != "B" else f"{n} B"
        n /= 1024
    return f"{n} GB"


def params_estimate(weights, dtype):
    bytes_per = BYTES_PER_PARAM.get(dtype, 2)
    total_weight_bytes = sum(s for _, s in weights)
    return total_weight_bytes / bytes_per


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("--zip", help="path to a .zip of the model")
    ap.add_argument("--dir", help="path to an already-unzipped model dir")
    ap.add_argument("--extract-to", default=None,
                    help="also extract the zip to this directory")
    args = ap.parse_args()

    files = []
    if args.zip:
        if not os.path.isfile(args.zip):
            print(f"ERROR: {args.zip} not found"); return 1
        with zipfile.ZipFile(args.zip) as z:
            for info in z.infolist():
                if not info.is_dir():
                    files.append((info.filename, info.file_size))
            if args.extract_to:
                os.makedirs(args.extract_to, exist_ok=True)
                z.extractall(args.extract_to)
                print(f"Extracted to {args.extract_to}")
            # try to read config.json straight from the archive
            cfg_names = [n for n in z.namelist()
                         if os.path.basename(n) == CONFIG_FILE]
            cfg = None
            if cfg_names:
                try:
                    cfg = json.loads(z.read(cfg_names[0]).decode("utf-8"))
                except Exception:
                    cfg = None
    elif args.dir:
        for root, _dirs, fnames in os.walk(args.dir):
            for f in fnames:
                p = os.path.join(root, f)
                files.append((os.path.relpath(p, args.dir), os.path.getsize(p)))
        cfg = None
        p = os.path.join(args.dir, CONFIG_FILE)
        if os.path.isfile(p):
            try:
                cfg = json.loads(open(p, encoding="utf-8").read())
            except Exception:
                cfg = None
    else:
        print("Pass --zip or --dir"); return 1

    if not files:
        print("No files found"); return 1

    print(f"\n=== Contents ({len(files)} files) ===")
    for n, s in sorted(files)[:40]:
        print(f"  {human(s):>10}  {n}")
    if len(files) > 40:
        print(f"  ... and {len(files) - 40} more")

    weights = [(n, s) for n, s in files
               if n.endswith((".safetensors", ".bin", ".pt", ".pth"))]
    names = {os.path.basename(n) for n, _ in files}
    fmt = ("safetensors" if any(n.endswith(".safetensors") for n, _ in weights) and not any(n.endswith((".bin", ".pt", ".pth")) for n, _ in weights)
           else "pytorch-bin" if any(n.endswith((".bin", ".pt", ".pth")) for n, _ in weights)
           else "none")
    is_lora = any(n == LORA_MARKER for n in names) or any(LORA_MARKER in x for x, _ in files)
    has_tok = bool(names.intersection(TOKENIZER_FILES))
    has_cfg = CONFIG_FILE in names
    dtype = (cfg or {}).get("torch_dtype", "fp16")

    print("\n=== Diagnosis ===")
    print(f"  weights format    : {fmt}" + ("  (safetensors preferred for HF)" if fmt != "safetensors" and fmt != "none" else ""))
    print(f"  LoRA adapter      : {'YES - base model needed to merge/serve' if is_lora else ('no (full weights)' if weights else 'unknown')}")
    print(f"  config.json       : {'present' if has_cfg else 'MISSING'}")
    print(f"  tokenizer files   : {'present' if has_tok else 'MISSING'}")
    print(f"  README/model card : {'present' if 'readme.md' in {n.lower() for n in names} else 'MISSING (write one before publishing)'}")
    if weights:
        est = params_estimate(weights, str(dtype))
        print(f"  approx parameters : ~{est/1e9:.2f}B (dtype {dtype}, from file sizes)")
    if cfg:
        keys = ["model_type", "architectures", "hidden_size",
                "num_hidden_layers", "vocab_size", "max_position_embeddings"]
        present = {k: cfg.get(k) for k in keys if k in cfg}
        print(f"  config summary    : {json.dumps(present)}")

    print("\n=== Problems and fixes ===")
    problems = []
    if fmt == "pytorch-bin":
        problems.append("PyTorch .bin/pickle files: convert to safetensors before "
                        "upload (HF blocks pickle on some routes; safer anyway). "
                        "Load with transformers and re-save: "
                        "model.save_pretrained(out_dir, safe_serialization=True)")
    if not has_cfg:
        problems.append("No config.json: the model cannot be loaded or imported "
                        "anywhere. Find the config from the original base model "
                        "repo (e.g. Qwen/Qwen2.5-Coder-7B-Instruct) and drop it in.")
    if not has_tok:
        problems.append("No tokenizer files: copy them from the base model repo.")
    if is_lora:
        problems.append("LoRA adapter only: keep adapter_config.json + adapter "
                        "weights together; either merge into the base for "
                        "standalone sale or ship base+adapter as a bundle.")
    if not problems:
        print("  none - looks publishable")
    for p in problems:
        print(f"  - {p}")

    print("\n=== Next commands ===")
    print("  # publish to the Hub (from the extracted dir):")
    print("  hf upload crucible-data/<model-name> <extracted-dir> . --repo-type model")
    print("  # serve it on Together AI (dedicated endpoint from a HF repo,")
    print("  # see the Hands-On Companion guide, chapter 5):")
    print("  tg endpoints deploy <model-or-import> --endpoint <name>")
    return 0


if __name__ == "__main__":
    sys.exit(main())
