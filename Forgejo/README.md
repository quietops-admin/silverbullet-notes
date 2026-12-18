# Forgejo on a VPS — Toolkit

A copy-paste guide plus three scripts that take a fresh Ubuntu/Debian VPS to a locked-down, Cloudflare-fronted Forgejo Git forge.

**No Docker** — native Forgejo binary with systemd. **HTTPS-only git** through Cloudflare. **SQLite** (right-sized for single-user; PostgreSQL migration path in the guide). **Let's Encrypt TLS** via Cloudflare DNS-01 so the proxy never has to come off.

## Files in this folder

| File | What it is | Where it runs |
|------|------------|---------------|
| `forgejo-guide.md` / `.docx` / `.pdf` | The step-by-step guide (three formats) | Read anywhere |
| `forgejo-install.conf` | The one file you edit: domain, admin, Cloudflare token | On the VPS |
| `forgejo-install.sh` | Full install: base prep + Forgejo + nginx + TLS + admin + backup cron | On the VPS, as root |
| `forgejo-backup.sh` | Daily full backup with retention + cron installer | On the VPS, as root |
| `forgejo-update.sh` | Safe version upgrades with sha256 verify + auto-rollback | On the VPS, as root |

## Quick start

### 1. Cloudflare (two one-time jobs)

- **DNS:** an `A` record for `git.example.com` → your VPS IP, **proxied (orange cloud)**.
- **SSL mode:** Full (strict) — not Flexible, or you get redirect loops.
- **API token:** My Profile → API Tokens → Create Token → "Edit zone DNS" template, scoped to your one zone. Paste it into the config below.

### 2. On the VPS

```bash
# Edit the config — DOMAIN, ADMIN_USERNAME, ADMIN_EMAIL, CF_API_TOKEN are required
nano forgejo-install.conf

# Run the installer
chmod +x forgejo-install.sh forgejo-backup.sh forgejo-update.sh
sudo ./forgejo-install.sh
```

It prints each step, asks one confirmation, and ends with your URL, username, and a randomly generated admin password shown **once**. The daily 03:30 backup cron is installed automatically.

### 3. First login (5 minutes, do not skip)

1. Browse to `https://git.example.com`, log in, **change the password**.
2. **Enable 2FA** (Settings → Security). Save the scratch tokens.
3. **Create an access token** (Settings → Applications → scope: `repository`).

### 4. Start using git

```bash
git clone https://git.example.com/you/my-repo.git
# Username: you    Password: <the access token>

# Stop re-typing the token
git config --global credential.helper 'cache --timeout=28800'
```

## What the install script sets up

```
Cloudflare (proxy ON, WAF/DDoS) ──443──► nginx (Let's Encrypt TLS, real-IP restore)
                                              │ 127.0.0.1:3000
                                        Forgejo (systemd, 'git' user, SQLite)
Admin SSH: your own port (2222), Fail2ban, unattended-upgrades
Firewall: 80/443 open to Cloudflare IP ranges ONLY; SSH for admin; nothing else
```

Security properties, in one list:

- Forgejo never listens on a public interface — only `127.0.0.1:3000` behind nginx.
- The web setup wizard is never exposed (`INSTALL_LOCK = true`); the admin account is created from the CLI before nginx serves anything.
- Registration disabled; every page requires your login (`REQUIRE_SIGNIN_VIEW`).
- Even if your origin IP leaks, ports 80/443 only accept Cloudflare's ranges — the only other door is admin SSH.
- Binary integrity verified with SHA256 from the official release; the update script re-verifies and rolls back automatically if the new version fails.
- Secrets in `app.ini` are `640 root:git`; backups live in `700 git:git` — and remember the dump contains those secrets, so offsite copies need the same care.

## Daily operations

```bash
sudo ./forgejo-backup.sh --test        # run a backup now (cron does it at 03:30)
sudo ./forgejo-update.sh --check       # is there a new release?
sudo ./forgejo-update.sh               # upgrade (backup + rollback included)
sudo journalctl -u forgejo -f          # live logs
curl -s http://127.0.0.1:3000/api/health
```

## Troubleshooting quick hits

| Symptom | Fix |
|---------|-----|
| 502 from Cloudflare | Forgejo down: `systemctl status forgejo`, `journalctl -u forgejo -n 50` |
| Redirect loop | Cloudflare SSL mode must be **Full (strict)**, not Flexible |
| Site down, works from server | DNS not propagated, or the record is not proxied (orange cloud) |
| Push fails 413 | Cloudflare 100 MB body limit — push in chunks, use LFS, see guide Part 7 |
| Lost admin password | `sudo -u git forgejo admin user change-password --config /etc/forgejo/app.ini -u admin -p NEWPASS` |
| Cert renewal fails | Token rolled? Update `/etc/letsencrypt/cloudflare.ini` |

The full troubleshooting section is Part 9 of the guide.

## FAQ

**Why no Docker?** You asked for no Docker. Forgejo is a single Go binary with a systemd unit — the standard production method, and one less daemon to secure.

**Why SQLite and not PostgreSQL?** For a single-user instance SQLite is more than enough and removes a service from the attack surface. The guide's Appendix C has the documented migration path if the instance ever outgrows it (multiple users, heavy CI).

**Why HTTPS-only git?** Every clone/push flows through Cloudflare on 443 — no extra open ports, no gray-cloud DNS record, works from any network. Tokens scope what a leak can do. Part 9 of the guide shows how to add SSH later if you ever want it.

**Can I add users later?** Yes: `sudo -u git forgejo admin user create --config /etc/forgejo/app.ini --username NAME --email EMAIL --password PASS` — registration stays closed, you create accounts by hand.

**Where is everything?**

| Path | Contents |
|------|----------|
| `/usr/local/bin/forgejo` | binary (updates keep `.bak-<version>` next to it) |
| `/etc/forgejo/app.ini` | config + secrets (root:git 640) |
| `/var/lib/forgejo/` | data: repos, SQLite DB, LFS, avatars, logs |
| `/var/backups/forgejo/` | daily dumps (14-day retention) |
| `/etc/nginx/sites-available/forgejo.conf` | reverse proxy + TLS |
| `/etc/nginx/snippets/cloudflare-realip.conf` | CF real-IP restoration |
| `/etc/letsencrypt/cloudflare.ini` | DNS-01 token (root-only) |

**License and warranty:** provided as-is with no warranty. Test the backup/restore procedure on a scratch server before you trust it — a backup you have never restored is a hope, not a backup.
