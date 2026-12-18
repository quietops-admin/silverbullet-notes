---
title: "Forgejo Cheat Sheet"
subtitle: "Daily commands, paths, and fixes — one page."
author: "Z.ai"
date: "2026-12-07"
---

# Forgejo Cheat Sheet

*Daily commands, paths, and fixes — one page. Pin it next to your terminal.*

**Domain in examples:** `git.example.com` · **Admin user:** `admin` · **Repo:** `my-repo`
Replace with yours.

---

## Service control

```bash
sudo systemctl status forgejo              # is it up?
sudo systemctl restart forgejo             # after editing app.ini
sudo systemctl stop forgejo                # before a manual backup or upgrade
sudo systemctl start forgejo
sudo journalctl -u forgejo -f              # live logs (Ctrl+C to stop)
sudo journalctl -u forgejo --since "1 hour ago"
sudo journalctl -u forgejo -p err           # errors only
```

## Health checks

```bash
# Local — does Forgejo answer?
curl -s http://127.0.0.1:3000/api/health

# Through nginx (bypasses Cloudflare)
curl -s --resolve git.example.com:443:127.0.0.1 https://git.example.com/api/health

# From your laptop — through Cloudflare
curl -s https://git.example.com/api/health
```

## Git — clone, push, token

```bash
# Clone over HTTPS (token is the password, NOT your login password)
git clone https://git.example.com/admin/my-repo.git
# Username: admin
# Password: <paste your access token>

# Cache token in memory for 8 hours (recommended)
git config --global credential.helper 'cache --timeout=28800'

# Or store in plaintext on disk (less safe)
git config --global credential.helper store

# LFS — track large files
git lfs install                            # once per machine
git lfs track "*.zip" "*.psd"               # patterns to store in LFS
git add .gitattributes && git commit -m "Enable LFS"

# Create a new repo locally and push to Forgejo
mkdir my-repo && cd my-repo
git init
git remote add origin https://git.example.com/admin/my-repo.git
git add . && git commit -m "Initial commit"
git push -u origin main
```

## Admin CLI (run as root, runs as the `git` user)

```bash
# List users
sudo -u git forgejo admin user list --config /etc/forgejo/app.ini

# Create a user (registration is disabled; this is how you add one)
sudo -u git forgejo admin user create \
  --config /etc/forgejo/app.ini \
  --username NAME --email EMAIL --password PASS

# Reset a password (including your own if locked out)
sudo -u git forgejo admin user change-password \
  --config /etc/forgejo/app.ini -u admin -p NEWPASSWORD

# Promote a user to admin
sudo -u git forgejo admin user change-admin \
  --config /etc/forgejo/app.ini -u NAME --admin

# Regenerate secrets if app.ini is lost (rare; full restore is more common)
forgejo generate secret SECRET_KEY
forgejo generate secret INTERNAL_TOKEN
forgejo generate secret LFS_JWT_SECRET
```

## Backups

```bash
# Run one now (verbose)
sudo ./forgejo-backup.sh --test

# Install the daily 03:30 cron (already done by the install script)
sudo ./forgejo-backup.sh --install-cron

# See what's there
ls -lh /var/backups/forgejo/
tail -20 /var/log/forgejo-backup.log

# Offsite copy (DO THIS — local backups survive bad updates, not dead disks)
rsync -avz /var/backups/forgejo/ user@your-laptop:~/forgejo-backups/
# or use rclone to push to B2/R2/S3
```

## Updates

```bash
# Is there a new release?
sudo ./forgejo-update.sh --check

# Apply (backup → download → verify sha256 → swap → restart → health check)
sudo ./forgejo-update.sh

# After a few good days, remove the old binary backup
ls /usr/local/bin/forgejo.bak-* && rm /usr/local/bin/forgejo.bak-<old-version>
```

## TLS certificate

```bash
# Will renewal work? (run monthly)
sudo certbot renew --dry-run

# List certificates
sudo certbot certificates

# Renewal timer running?
systemctl list-timers certbot.timer

# If the Cloudflare token was rolled, update it:
sudo nano /etc/letsencrypt/cloudflare.ini
sudo chmod 600 /etc/letsencrypt/cloudflare.ini
sudo certbot renew --dry-run
```

## Nginx

```bash
sudo nginx -t                               # validate config
sudo systemctl reload nginx                  # apply changes (no downtime)
sudo systemctl restart nginx                 # harder restart
sudo tail -50 /var/log/nginx/access.log
sudo tail -50 /var/log/nginx/error.log
```

## Firewall (UFW)

```bash
sudo ufw status verbose                      # see all rules
sudo ufw status numbered                      # find a rule to delete
sudo ufw delete N                             # remove rule N

# Temporarily allow your IP for a gray-cloud push (Cloudflare 100 MB limit)
sudo ufw allow from YOUR.IP.HERE to any port 443 proto tcp
# ... push ...
sudo ufw delete allow from YOUR.IP.HERE to any port 443 proto tcp

# Refresh Cloudflare IP ranges (rare; CF changes them every few years)
# Re-run forgejo-install.sh — it overwrites the rules and the nginx snippet
```

## Where everything lives

| Path | What | Owner |
|------|------|-------|
| `/usr/local/bin/forgejo` | binary | root, 755 |
| `/etc/forgejo/app.ini` | config + secrets | root:git, 640 |
| `/var/lib/forgejo/data/` | SQLite DB, repos, LFS, avatars | git:git |
| `/var/lib/forgejo/custom/` | templates, options | git:git |
| `/var/lib/forgejo/log/` | Forgejo's own logs | git:git |
| `/var/backups/forgejo/` | daily dumps (14-day retention) | git:git, 700 |
| `/etc/nginx/sites-available/forgejo.conf` | reverse proxy | root |
| `/etc/nginx/snippets/cloudflare-realip.conf` | CF real-IP restore | root |
| `/etc/letsencrypt/live/<domain>/` | TLS cert + key | root |
| `/etc/letsencrypt/cloudflare.ini` | CF DNS-01 token | root, 600 |
| `/etc/systemd/system/forgejo.service` | systemd unit | root |

## After editing `app.ini`

```bash
sudo nano /etc/forgejo/app.ini
sudo systemctl restart forgejo
sudo journalctl -u forgejo -n 20             # confirm it came back
```

## Troubleshooting — fast fixes

| Symptom | One-line fix |
|---------|--------------|
| 502 Bad Gateway | `sudo systemctl status forgejo && sudo journalctl -u forgejo -n 50` |
| Redirect loop (page reloads forever) | Cloudflare SSL/TLS mode → **Full (strict)** (was Flexible) |
| Site down for me, up for server | DNS not propagated, or A record not proxied (orange cloud) |
| Let's Encrypt renewal failing | Check `/etc/letsencrypt/cloudflare.ini` token; `certbot renew --dry-run` |
| Push fails with 413 | Cloudflare 100 MB body limit — chunk it, use LFS, or briefly gray-cloud + allow your IP in UFW |
| Lost admin password | `sudo -u git forgejo admin user change-password --config /etc/forgejo/app.ini -u admin -p NEWPASS` |
| Locked out of 2FA | Create a rescue admin via CLI, log in, reset 2FA from web UI |
| Forgejo won't start after config edit | `sudo journalctl -u forgejo -n 30` — usually an `app.ini` typo |
| Forgot SSH port | `sudo ss -tlnp | grep ssh` |
| Fail2ban banned me | `sudo fail2ban-client set sshd unbanip YOUR.IP` |

## Common `app.ini` tweaks

Edit `/etc/forgejo/app.ini`, then `sudo systemctl restart forgejo`:

```ini
[server]
DOMAIN = git.example.com
ROOT_URL = https://git.example.com/

[service]
DISABLE_REGISTRATION = true         # already set — keep it
REQUIRE_SIGNIN_VIEW = true           # already set

[mailer]
ENABLED = false                     # set true + configure SMTP to get email notifications
```

Full reference: <https://forgejo.org/docs/latest/admin/config-cheat-sheet/>

## Weekly 60-second check

```bash
sudo systemctl is-active forgejo nginx
sudo journalctl -u forgejo --since "7 days" -p warning..alert | tail -20
sudo tail -10 /var/log/forgejo-backup.log
ls -lh /var/backups/forgejo/ | tail -3
sudo certbot renew --dry-run | tail -3
df -h /var/lib/forgejo
```

---

*Keep this open in a tab. The full guide with explanations is `forgejo-guide.pdf` / `.docx` / `.md`.*
