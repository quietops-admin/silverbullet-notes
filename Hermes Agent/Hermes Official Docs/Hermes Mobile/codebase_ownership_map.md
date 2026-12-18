# Codebase Ownership Map

Hermes is a large repository, and most contributions touch exactly one subsystem. This page maps each subsystem to its source directories and the documentation entry point you should read before changing it. Use it to find the right starting doc, the right place for a change, and the right test directory (tests mirror source: code in `tools/` is tested in `tests/tools/`, plugins in `tests/plugins/<type>/`, and so on).

| Subsystem | Source directories | Docs entry point |
|-----------|-------------------|------------------|
| Agent core (loop, transports, compression) | `agent/`, `run_agent.py` | [Agent Loop](https://hermesagent.com/docs/developer-guide/agent-loop), [Context Compression & Caching](https://hermesagent.com/docs/developer-guide/context-compression-and-caching) |
| Prompt assembly | `agent/prompt_builder.py`, `agent/system_prompt.py` | [Prompt Assembly](https://hermesagent.com/docs/developer-guide/prompt-assembly) |
| Model providers & transports | `agent/transports/`, `plugins/model-providers/`, `hermes_cli/models.py` | [Adding Providers](https://hermesagent.com/docs/developer-guide/adding-providers), [Model Provider Plugins](https://hermesagent.com/docs/developer-guide/model-provider-plugin), [Provider Runtime](https://hermesagent.com/docs/developer-guide/provider-runtime) |
| Built-in tools | `tools/` | [Adding Tools](https://hermesagent.com/docs/developer-guide/adding-tools), [Tools Runtime](https://hermesagent.com/docs/developer-guide/tools-runtime) |
| Messaging gateway | `gateway/`, `plugins/platforms/` | [Gateway Internals](https://hermesagent.com/docs/developer-guide/gateway-internals), [Adding Platform Adapters](https://hermesagent.com/docs/developer-guide/adding-platform-adapters) |
| CLI | `hermes_cli/` | [Extending the CLI](https://hermesagent.com/docs/developer-guide/extending-the-cli) |
| Plugins system | `plugins/` | [Build a Hermes Plugin](https://hermesagent.com/docs/developer-guide/plugins) |
| Skills (bundled & optional) | `skills/`, `optional-skills/` | [Creating Skills](https://hermesagent.com/docs/developer-guide/creating-skills) |
| Cron / scheduled jobs | `cron/` | [Cron Internals](https://hermesagent.com/docs/developer-guide/cron-internals) |
| Session storage | `persistence/`, `persistence/sqlite/`, `persistence_assembly.py` | [Session Storage](https://hermesagent.com/docs/developer-guide/session-storage) |
| Browser stack | `tools/browser_use_cli.py` (`browser_exec`), `browser/session*.py`, `browser/launcher.py`, `browser/supervisor.py`, `tools/browser_cdp_tool.py` | [Browser Supervisor](https://hermesagent.com/docs/developer-guide/browser-supervisor) |
| Egress firewall | `agent/proxy_sources/iron_proxy.py` | [Egress Internals](https://hermesagent.com/docs/developer-guide/egress-internals) |
| ACP (IDE integration) | `acp_adapter/` | [ACP Internals](https://hermesagent.com/docs/developer-guide/acp-internals) |
| Desktop app | `apps/desktop/` | [Desktop Plugin SDK](https://hermesagent.com/docs/developer-guide/desktop-plugin-sdk), [Worktree UI Development](https://hermesagent.com/docs/developer-guide/worktree-ui-dev) |
| TUI | `ui-tui/`, `tui_gateway/` | [Worktree UI Development](https://hermesagent.com/docs/developer-guide/worktree-ui-dev) |
| Docs site | `apps/docs/` | [Contributing](https://hermesagent.com/docs/developer-guide/contributing) |
| Tests | `tests/`, `tests-js/` | [Contributing → Before Submitting](https://hermesagent.com/docs/developer-guide/contributing#before-submitting) |

A few conventions that fall out of this map:

- **Changes should stay inside their subsystem.** A plugin that needs to edit core files is a design smell — widen the generic plugin surface instead (see the contribution rubric in the repository's `AGENTS.md`).
- **Run the mirror test directory for every source directory you touch.** A change to `plugins/platforms/telegram/` needs `tests/plugins/platforms/` green, not just the test file you happened to think of.
- **When two subsystems are involved, the narrower one owns the change.** Prefer a fix in an adapter or plugin over a branch in the agent core; the core is a narrow waist, and every addition there is paid for on every API call.

Source: https://hermesagent.com/docs/developer-guide/codebase-ownership
