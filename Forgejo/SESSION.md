
Got it — I'll make those calls for you with a "logical but locked-down" mindset:

- **Database: SQLite.** For a single-user instance, PostgreSQL is genuinely over-engineering — SQLite handles a personal git forge easily, and fewer running services = smaller attack surface. (I'll include the upgrade path to PostgreSQL in the guide in case the instance ever grows.)
- **TLS: Let's Encrypt via Cloudflare DNS token**, Cloudflare proxy stays ON — your origin IP stays hidden, you get DDoS/WAF protection, and the cert is real and auto-renews.
- **Git access: HTTPS-only.** Everything flows through Cloudflare on 443 — no extra open ports, no gray-cloud DNS record, clones use a Forgejo access token. Your admin SSH (port 2222) stays separate.

Let me verify the current Forgejo release details from Codeberg before writing the scripts, so the download step is correct.
Latest is v17.0.2 with `.sha256` checksums published. Now let me confirm the official install layout.
I have everything verified: latest release v17.0.2, official layout, systemd unit, and asset naming. Since this is a fresh server, the install script will include an idempotent base-prep phase that complements (never conflicts with) the VPS hardening toolkit you already have.

Let me build the Forgejo toolkit in its own subfolder to keep it separate from the VPS setup files.
Now the main install script.
Now the backup script.
Now the update script.
Now the step-by-step guide document.
Now convert to DOCX and PDF. First, a CSS variant with a Forgejo-appropriate accent color.
Both formats generated. Now the README for the Forgejo toolkit.
One fix needed in the backup script — the redirect pattern. Let me fix it properly.
The warning is a false positive (our script guarantees root before that line, so the root-shell redirect is intentional), but let me suppress it cleanly with a justification.
All scripts clean. Now the document quality checks.
One page (7) shows low ink density mid-document — let me check what's on it.
Page 7 has a few lines then the tall `app.ini` heredoc moved whole to the next page (`page-break-inside: avoid`), leaving a gap. Let me test whether allowing long code blocks to flow across pages gives a better result overall.
Better fill (page 7: 1.5%→8.1%, 17 pages). But my sed also changed the table rule — tables should NOT split. Let me fix precisely: only code blocks flow.
Final PDF regenerated: 17 pages, well-filled, only the document's last page is sparse (normal). Full final verification:
Everything is built, checked, and clean. All files live in the `forgejo/` folder next to your VPS toolkit:

## The toolkit

- [forgejo-guide.pdf](/home/z/my-project/download/forgejo/forgejo-guide.pdf) · [forgejo-guide.docx](/home/z/my-project/download/forgejo/forgejo-guide.docx) · [forgejo-guide.md](/home/z/my-project/download/forgejo/forgejo-guide.md) — 17-page step-by-step guide (Cloudflare setup, manual install, TLS, lockdown, daily git use, backups, restore, troubleshooting)
- [forgejo-install.sh](/home/z/my-project/download/forgejo/forgejo-install.sh) + [forgejo-install.conf](/home/z/my-project/download/forgejo/forgejo-install.conf) — the one-script install: base prep → Forgejo (SHA256-verified from Codeberg) → Nginx → Let's Encrypt via your CF token → admin account → backup cron
- [forgejo-backup.sh](/home/z/my-project/download/forgejo/forgejo-backup.sh) — daily full dump, 14-day retention
- [forgejo-update.sh](/home/z/my-project/download/forgejo/forgejo-update.sh) — safe upgrades with auto-rollback
- [README.md](/home/z/my-project/download/forgejo/README.md) — quick start + FAQ

## The decisions you delegated to me

**SQLite** (right-sized, one less service to secure — PostgreSQL migration path is Appendix C), **Let's Encrypt via Cloudflare DNS token** (proxy stays ON, origin IP hidden, auto-renews), **HTTPS-only git** (no extra ports — everything flows through Cloudflare on 443 with tokens). Bonus hardening: the firewall only accepts 80/443 **from Cloudflare's IP ranges**, so even a leaked origin IP is unreachable; Forgejo binds to localhost only; registration is off and all pages require your login.

## Your 10-minute path

1. Cloudflare: proxied A record, SSL mode **Full (strict)**, one API token ("Edit zone DNS", scoped to your zone)
2. Edit `forgejo-install.conf` (4 required fields) → `sudo ./forgejo-install.sh`
3. Log in, change the printed password, enable 2FA, create a git access token
4. `git clone https://git.example.com/you/repo.git` — you're live

One caveat worth knowing: Cloudflare's free plan caps request bodies at 100 MB, so a single huge push can 413 — the guide's Part 7 covers the workarounds (chunk it, LFS, or briefly gray-cloud).