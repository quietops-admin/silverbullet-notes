# VPS Hardening

### Session 1

Question:
 - I need a structured, easy to understand setup guide with step by step instructions that are easy to follow for setting up a linux VPS.  From creating an SSH key on local, the exact commands, logging into the server.  Frist steps and what to do in the VPS and the steps to secure it.  I have uploaded several different ways I have used, you do not need to use it to create this, it is only for reference.  If this could be a guide that allows for copy paste and to read and follow.  I need it to have a simple create ssh key and login to VPS, and first steps to secure it to use.  Also a script that could also be used to do this by inserting the VPS info and local info so the script can execute, and it be custom to use multiple times.  Have that one and then an hardening one to install the security tools.  If any questions please ask.

Answer:

Done. Everything is built, syntax-checked, and visually verified.

#### What you got

**The guide** — same content in three formats (so you can read it, print it, or keep it in a git repo):
- [vps-setup-guide.md](/home/z/my-project/download/vps-setup-guide.md) — Markdown source, ~5,200 words, 19 pages
- [vps-setup-guide.docx](/home/z/my-project/download/vps-setup-guide.docx) — Word, with TOC and styled code blocks
- [vps-setup-guide.pdf](/home/z/my-project/download/vps-setup-guide.pdf) — PDF, A4, with cover, TOC, page numbers

The guide walks through every step manually first (Parts 1–4): create the SSH key, log in, do first-login setup, then lock the server down. Parts 5–6 cover the scripts. Parts 7–8 cover verification and recovery. Appendices give you a command quick-reference and a glossary.

**The two scripts** — both pass `bash -n` and `shellcheck` with zero warnings:
- [vps-setup.sh](/home/z/my-project/download/vps-setup.sh) — runs on your laptop, reads [vps-setup.conf](/home/z/my-project/download/vps-setup.conf), generates the SSH key, copies it, runs first-login setup. Edit one config file per new VPS, re-run for the next one.
- [vps-harden.sh](/home/z/my-project/download/vps-harden.sh) — runs on the VPS with sudo, shows an **interactive menu** with all eight hardening layers (UFW, SSH hardening, Fail2ban, unattended-upgrades, AppArmor+sysctl, Tailscale, CrowdSec, ClamAV+Lynis). Each line shows `[installed: yes/no]`. Pick any subset, press `a` to apply. Re-run any time to add more.

**The README** — [README.md](/home/z/my-project/download/README.md) ties it together with quick-start commands, common workflows ("basics only", "private via Tailscale", "CrowdSec instead of Fail2ban", "scan uploads"), and troubleshooting.

#### Safety features baked in

- The hardening script opens the new SSH port in UFW **before** changing the SSH config, validates with `sshd -t`, restarts sshd, then asks you to test login from a second terminal before continuing.
- The sshd config is backed up to a timestamped file before any edit.
- Both scripts are idempotent — already-installed items are detected and skipped, so re-running is safe.
- Neither script uninstalls anything — only adds.

#### Suggested next steps

1. Open `vps-setup.conf` and put in your VPS IP and the username/key name you want.
2. Run `./vps-setup.sh` from your laptop.
3. SSH in, copy `vps-harden.sh` to the server, run `sudo ./vps-harden.sh`, and pick the tools you want for that VPS.
4. For the next VPS, copy the folder, edit `vps-setup.conf`, repeat.
