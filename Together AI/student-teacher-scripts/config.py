"""
Shared configuration for the Valkyrie distillation toolkit.

PRICE TABLE: serverless chat prices from https://www.together.ai/pricing,
verified 2026-12-01. USD per 1M tokens. Batch API runs at these rates for
most models (a documented 50% batch discount applies only to selected
models such as openai/whisper-large-v3 and nvidia/parakeet-tdt-0.6b-v3;
always check the "Batch API price" column on the pricing page).

Exact model IDs change as the catalog rotates. Confirm every ID with:
    tg models list        # or the models dashboard at api.together.ai
Two IDs are confirmed verbatim from docs.together.ai (2026-12-01):
    Qwen/Qwen3.5-9B            (fine-tuning quickstart)
    meta-models/Muse-Glimmer-30B  (batch tutorial)
"""

import json
import re

# ---------------------------------------------------------------------------
# 1. Serverless price menu (verified 2026-12-01)
#    display name -> (input $/1M, output $/1M, cached-input $/1M or None)
# ---------------------------------------------------------------------------
SERVERLESS_PRICES = {
    "Ternary Bonsai 27B":              (0.00, 0.00, None),
    "Tev1 4B Experimental":             (0.042, 0.00, None),
    "Qwen3.5 9B":                      (0.17, 0.25, None),
    "Qwen3.8 Flash":                   (0.15, 0.47, None),
    "GLM-5.3-Flash":                   (0.15, 0.50, 0.03),
    "MiniMax M3.1 Flash":              (0.15, 0.60, 0.015),
    "NVIDIA Nemotron 3.5 Super VL":    (0.15, 0.50, 0.02),
    "gpt-oss-120B":                    (0.15, 0.60, None),
    "Ripple-65B Preview":              (0.20, 0.60, 0.02),
    "DeepSeek V4.1 Flash":             (0.30, 1.20, 0.006),
    "DeepSeek V4.1 Flash 1017":        (0.30, 1.20, 0.006),
    "Qwen3.7-Plus":                    (0.32, 1.28, None),
    "Inkling 2 Small":                 (0.30, 1.00, 0.03),
    "Muse Glimmer 30B":                (0.35, 1.50, 0.04),
    "Beam 1.0 501B A23B":              (0.40, 1.20, 0.04),
    "Elorian Glimpse 1.0":             (0.60, 3.00, 0.06),
    "Tencent Hy4":                     (0.83, 2.50, 0.042),
    "DeepSeek V4 Pro 0813":            (1.32, 3.96, 0.13),
    "Muse Spark Open 816B A42B":       (1.25, 4.25, 0.15),
    "GLM-5.3":                         (1.40, 4.40, 0.26),
    "GLM-5.2":                         (1.40, 4.40, 0.26),
    "Qwen4 Max":                       (1.50, 4.50, 0.075),
    "Qwen3.7-Max":                     (2.50, 7.50, 0.50),
    "Kimi K3.1 Pro":                   (2.00, 10.00, 0.20),
    "Kimi K3":                         (3.00, 15.00, 0.30),
}

# Confirmed exact model IDs (docs.together.ai, 2026-12-01).
KNOWN_MODEL_IDS = {
    "Qwen/Qwen3.5-9B": "Qwen3.5 9B",
    "meta-models/Muse-Glimmer-30B": "Muse Glimmer 30B",
}

# Default student base model (fine-tunable via LoRA on Together AI).
STUDENT_MODEL = "Qwen/Qwen3.5-9B"

# ---------------------------------------------------------------------------
# 2. Price lookup
# ---------------------------------------------------------------------------

def price_for(model_key):
    """Return (input_usd_per_1M, output_usd_per_1M, cached_in) or None.

    Accepts an exact model ID (e.g. 'Qwen/Qwen3.5-9B') or a display name
    (e.g. 'Qwen3.5 9B', case-insensitive). Unknown -> None so callers can
    warn instead of silently under-reporting cost.
    """
    if not model_key:
        return None
    if model_key in KNOWN_MODEL_IDS:
        return SERVERLESS_PRICES[KNOWN_MODEL_IDS[model_key]]
    key = model_key.strip().lower()
    for name, prices in SERVERLESS_PRICES.items():
        if name.lower() == key:
            return prices
    for mid, name in KNOWN_MODEL_IDS.items():
        if mid.lower() == key:
            return SERVERLESS_PRICES[name]
    return None


def display_name_for(model_key):
    """Best-effort human-readable name for a model ID / display string."""
    if not model_key:
        return "unknown"
    if model_key in KNOWN_MODEL_IDS:
        return KNOWN_MODEL_IDS[model_key]
    if model_key in SERVERLESS_PRICES:
        return model_key
    return model_key


def cost_usd(model_key, prompt_tokens, completion_tokens):
    """Dollar cost for a request volume, or None if the model is unknown."""
    p = price_for(model_key)
    if p is None:
        return None
    return (prompt_tokens / 1_000_000) * p[0] + (completion_tokens / 1_000_000) * p[1]


# ---------------------------------------------------------------------------
# 3. Valkyrie schema
# ---------------------------------------------------------------------------

PILLARS = [
    ("pillar_1_trend_alignment", "trend_alignment"),
    ("pillar_2_momentum_state", "momentum_state"),
    ("pillar_3_volatility_regime", "volatility_regime"),
    ("pillar_4_volume_conviction", "volume_conviction"),
    ("pillar_5_mean_reversion", "mean_reversion"),
    ("pillar_6_structure_clarity", "structure_clarity"),
]

# Columns that reveal the pipeline's own decision or the realized trade
# result. Excluded from "judge" prompts so the teacher cannot leak the
# label the student is supposed to learn.
LEAKY_COLUMNS = [
    "direction", "score", "outcome", "mfe", "mae", "terminal_return",
    "bars_used", "hit_bar", "invalid_reason", "calmar_tier",
    "is_signal_065", "is_signal_070", "labeler_version", "score_version",
]

JUDGE_SYSTEM = (
    "You are a systematic crypto trading analyst. You receive the market "
    "state of a BTC/USDT bar summarized by six normalized pillar scores "
    "(0-1 each), penalty flags, and the trade plan. Decide whether a LONG "
    "or SHORT entry at this bar is the higher-expectancy trade, and how "
    "confident you are.\n"
    "Respond with STRICT JSON only. No markdown, no extra text:\n"
    '{"direction": "LONG" | "SHORT", "confidence": <float 0.0-1.0>, '
    '"rationale": "<= 40 words citing pillars>", "risk_note": "<= 20 words"}'
)

POSTMORTEM_SYSTEM = (
    "You are a systematic trading coach reviewing a completed BTC/USDT "
    "trade from a rules-based signal pipeline. You receive the market "
    "state, the pipeline's decision, and the realized outcome. Write a "
    "tight post-mortem.\n"
    "Respond with STRICT JSON only. No markdown, no extra text:\n"
    '{"what_happened": "<= 30 words", "pillar_analysis": "<= 50 words '
    'citing pillars by name>", "lesson": "<= 30 words"}'
)


def _fmt(v, nd=4):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, float):
        return f"{v:.{nd}f}".rstrip("0").rstrip(".")
    return str(v)


def _penalties(v):
    if v is None:
        return "[]"
    if isinstance(v, str):
        return v
    try:
        return "[" + ", ".join(_fmt(x) for x in v) + "]"
    except Exception:
        return str(v)


def build_judge_user(row):
    """Market-state prompt WITHOUT the label columns (no leakage)."""
    pillars = " ".join(f"{alias}={_fmt(row.get(col), 3)}" for col, alias in PILLARS)
    lines = [
        f"pair={_fmt(row.get('pair'))} timeframe={_fmt(row.get('timeframe'))} "
        f"signal_ts={_fmt(row.get('signal_ts'))} close={_fmt(row.get('close'), 2)}",
        f"pillars: {pillars}",
        f"penalty_total={_fmt(row.get('penalty_total'), 2)} "
        f"penalties_applied={_penalties(row.get('penalties_applied'))}",
        f"signal_threshold={_fmt(row.get('threshold_used'), 2)} "
        f"lookback_bars={_fmt(row.get('lookback'))}",
        "trade_plan: "
        f"tp_pct={_fmt(row.get('tp_pct'), 2)} sl_pct={_fmt(row.get('sl_pct'), 2)} "
        f"window_bars={_fmt(row.get('window_bars'))} "
        f"decision_convention={_fmt(row.get('decision_convention'))}",
    ]
    return "\n".join(lines)


def build_postmortem_user(row):
    """Full-row prompt including the pipeline decision and realized outcome."""
    base = build_judge_user(row)
    extra = "\n".join([
        "pipeline_decision: "
        f"direction={_fmt(row.get('direction'))} score={_fmt(row.get('score'))}",
        "realized_outcome: "
        f"result={_fmt(row.get('outcome'))} terminal_return_pct={_fmt(row.get('terminal_return'), 2)} "
        f"mfe_pct={_fmt(row.get('mfe'), 2)} mae_pct={_fmt(row.get('mae'), 2)} "
        f"bars_used={_fmt(row.get('bars_used'))}",
    ])
    return base + "\n" + extra


def build_messages(row, mode="judge"):
    """Return (system, user) prompt pair for a dataset row."""
    if mode == "postmortem":
        return POSTMORTEM_SYSTEM, build_postmortem_user(row)
    return JUDGE_SYSTEM, build_judge_user(row)


# ---------------------------------------------------------------------------
# 4. Teacher output parsing
# ---------------------------------------------------------------------------

def parse_teacher_json(text):
    """Extract the teacher's decision JSON from raw model output.

    Returns a normalized dict or None when no valid decision is present.
    Handles code fences, prose around the JSON, and missing quotes.
    """
    if not text:
        return None
    cleaned = text.strip()
    cleaned = re.sub(r"```(?:json)?", "", cleaned).strip("`").strip()
    start, end = cleaned.find("{"), cleaned.rfind("}")
    if start == -1 or end <= start:
        return None
    candidates = [cleaned[start:end + 1]]
    # Fallback: single-quote variant
    sq = cleaned.find("{")
    if sq != -1:
        candidates.append(cleaned[sq:].replace("'", '"'))
    for cand in candidates:
        try:
            obj = json.loads(cand)
            if not isinstance(obj, dict):
                continue
            direction = str(obj.get("direction", "")).upper()
            if direction in ("LONG", "SHORT"):
                # Judge-style decision
                try:
                    conf = float(obj.get("confidence", 0.5))
                except (TypeError, ValueError):
                    conf = 0.5
                out = {"direction": direction, "confidence": max(0.0, min(1.0, conf))}
                for k in ("rationale", "risk_note"):
                    if k in obj and obj[k]:
                        out[k] = str(obj[k]).strip()
                return out
            # Postmortem-style explanation (no direction required)
            post_keys = [k for k in ("what_happened", "pillar_analysis", "lesson")
                         if obj.get(k)]
            if post_keys:
                return {k: str(obj[k]).strip() for k in post_keys}
        except (json.JSONDecodeError, ValueError):
            continue
    return None


def approx_tokens(text):
    """Rough token estimate: ~4 chars per token for English + JSON."""
    return max(1, len(text or "") // 4)


DEFAULT_GENERATION = {
    "judge":       {"max_tokens": 400, "temperature": 0.0},
    "postmortem":  {"max_tokens": 600, "temperature": 0.3},
}
