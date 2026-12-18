# Linux Users and Groups Hardening

### Session 1

All done — every item built and verified. The bundle is in `download/linux-hardening/`:

**Deliverables**
- [linux-hardening-manual.pdf](/home/z/my-project/download/linux-hardening/linux-hardening-manual.pdf) — 25 pages, every claim labeled [DOCS]/[LINUX]/[INFERENCE]
- [sec-audit.sh](/home/z/my-project/download/linux-hardening/sec-audit.sh) — daily 12-section user/group audit, root-owned logs + your mirror
- [sec-diff.sh](/home/z/my-project/download/linux-hardening/sec-diff.sh) — daily critical-set diff + weekly full-FS checksums (tested: caught a planted `authorized_keys` and a new file)
- [install-sec-monitor.sh](/home/z/my-project/download/linux-hardening/install-sec-monitor.sh) — one-shot installer (systemd timers default + cron fallback)
- [setup-hermes-user.sh](/home/z/my-project/download/linux-hardening/setup-hermes-user.sh) — creates the dedicated `hermes` service user per the docs' service-user path
- [cover.html](/home/z/my-project/download/linux-hardening/cover.html) — editable cover source

**Direct answers to your Hermes questions** (full citations in the PDF): the official docs support ONE dedicated OS user via the "Non-Sudo / System Service User Installs" path and mandate "run as non-root"; multiple agents are documented as separate Hermes homes under one account with per-agent gateways — for per-agent OS users/groups the docs say nothing, so the manual states **"I don't have enough information"** rather than inventing a scheme. The docs' own quotes confirm the agent runs with the OS account's full access, which is exactly why the dedicated user is the real boundary.

**Next steps**: on Mint run `setup-hermes-user.sh` → its printed install steps → `install-sec-monitor.sh`; on the VPS run `install-sec-monitor.sh` + the Chapter 9 SSH/firewall steps. Re-run `sudo sec-diff.sh init` after any change you intend.
