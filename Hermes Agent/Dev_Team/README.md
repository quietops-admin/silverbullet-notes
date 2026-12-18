# My Dev Team

This is a strong fit for what the docs actually support — the Agents roster (one chat per agent, each with its own model/SOUL/tools/skills/routines), `delegate_task` + the `advanced-delegation` plugin (route subagents to named model routes like fast/deep/local), and the `hermes-teammates` / `bot-forge` / `heartbeat2` plugins are all built for exactly this. Your "map it to 25%, then move on" pattern maps cleanly onto **worktrees + parallel agent sessions + standing roles that keep working between your messages**. Let me turn it into a concrete two-day plan, grounded in the docs, with the gaps flagged.
Verified: 10 pages, no blank pages, no artifacts, postcheck 0 errors, 11 headings, ~3,240 words plus a 28-entry cheat-sheet.
Short version: **the docs support exactly this team**, and your "local coder + Together-AI reviewer" instinct is right — sharpen it with the `advanced-delegation` plugin's `model_map` so the architect can route each task to a named route (`fast` / `local` / `deep`) instead of hard-switching models. Your 25%-then-move-on superpower maps onto **worktrees + concurrent multi-agent sessions + `heartbeat2` standing roles + the `inbox` plugin** as your dashboard.

[Hermes_Agent_Team_Architect_Plan.docx](/home/z/my-project/download/Hermes_Agent_Team_Architect_Plan.docx) — [PDF copy](/home/z/my-project/download/Hermes_Agent_Team_Architect_Plan.pdf)

What's inside:
- **Team design** — six agents, each with Model / SOUL purpose / Tools / Skills / Routines / Trigger: **Architect** (you, strongest model, whiteboard+sourcebook+inbox), **Coder** (local llama.cpp or Together coding model, file/terminal/execute scoped to a worktree), **Reviewer/QA** (strong Together reasoning model, Git review + `hermes-security` parallel-subagent review, "pushes back"), **Release/PR** (cheap model, Git review + GitHub MCP), **Marketing/Social** (writer model, web + messaging connectors), **Sales** (conversational model, observe-with-approval)
- **Model routing** — `advanced-delegation` `model_map` routes (`fast`/`local`/`deep`); NVIDIA Switchyard as an alternative (try local, escalate on check-fail)
- **Coordination** — `@mentions`, group chats, `delegate_task`, `agent.bot_mode_protocol`, cross-agent `@session`, `inbox`, cron routines
- **Three build paths** — manual / `bot-forge`+`hermes-teammates` / **hybrid (recommended)**
- **Day 1**: prep + Architect + Coder + Reviewer + test the `@coder→@reviewer` loop + export each
- **Day 2**: `advanced-delegation` routing + Release/PR agent (GitHub MCP) + Marketing/Sales agents + `heartbeat2` standing roles + `inbox` oversight + Mobile pairing + export the whole team

Honesty flags (in the doc): the `model_map` per-route YAML and full `delegate_task` semantics are on the separate Delegation Provider Plugins page (not a provided link); the Local Models page covers the llama.cpp runtime but the docs don't recommend a specific coding model — benchmark 1–2; and there's **no off-the-shelf marketing/sales plugin** in the provided marketplace — you build those as custom agents on the `personal-assistant` + messaging-connector primitives.

My recommendation to hit "running in a day or two": do **Day 1 only first** (architect + coder + reviewer on one real project), get the review loop genuinely pushing back, then add the business agents in Day 2. Want me to draft the actual SOUL.md text for the coder and reviewer next, or a one-project dry-run script?
