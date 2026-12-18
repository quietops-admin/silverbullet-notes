---
title: "Linux VPS Setup & Hardening Guide"
subtitle: "From first SSH key to a locked-down server — copy, paste, done."
author: "Z.ai"
date: "2026-12-07"
---

# Linux VPS Setup & Hardening Guide

*From first SSH key to a locked-down server — copy, paste, done.*

**Audience:** First-time VPS owner who wants clear copy-paste commands, with lean reusable scripts for the next time.
**Target OS:** Ubuntu 22.04 / 24.04 and Debian 12 (apt-based).
**Version:** 1.0  ·  **Date:** 2026-12-07

---

## Prerequisites & How to Use This Guide

Before you start you need three things on hand.

1. **A VPS from any provider** (DigitalOcean, Hetzner, Vultr, Linode, OVH, AWS Lightsail, etc.). After creating the server the provider gives you a **public IPv4 address** and a **root password** (or a pre-installed SSH key). Write both down.
2. **A local terminal.** On Linux or macOS open the built-in Terminal. On Windows use **WSL** (Ubuntu inside Windows) or **Git Bash** — the commands in this guide assume a POSIX shell and the OpenSSH client. PowerShell works for the local SSH steps but the `ssh-copy-id` helper is missing on Windows, so use WSL if you can.
3. **Basic comfort** with copy-pasting into a terminal. No deep Linux knowledge is assumed — every command is explained in plain English right next to it.

This guide ships with three companion files in the same folder:

| File | What it does |
|------|--------------|
| `vps-setup.conf` | One small config file you edit per new VPS (IP, user, key name, port, etc.). |
| `vps-setup.sh` | Reads the config, creates a local SSH key, copies it to the server, and runs the first-login setup for you. |
| `vps-harden.sh` | Interactive menu — pick which hardening tools to install on this VPS. Re-run any time. |

The workflow is always the same: **create key → log in → first steps → harden → verify**. Parts 1–4 walk you through it manually so you understand every command. Parts 5–6 show the same steps automated by the scripts. Use the manual steps once to learn, then use the scripts for every VPS after that.

One rule throughout: **never disable your working SSH access before you have a second way in.** Keep a second terminal open and logged in while you change SSH settings. If the new config breaks something, the second terminal is still connected and you can fix it from inside.

---

## Part 1 — Create an SSH Key on Your Local Machine

### Why a key, not a password

A password can be guessed by bots that try thousands of combinations per second. An SSH key is a file with ~100 random characters that cannot be guessed and is never sent over the network. The private half stays on your laptop; the public half goes on the server. The server can verify you own the private key without ever seeing it. This is the single biggest security upgrade you can make on a new VPS.

We use the **ed25519** key type. It is short, fast, and modern. The older RSA keys still work but ed25519 is the current best practice.

### Generate the key

Run this **on your local machine**, not on the server.

```bash
# Create an ed25519 key with a comment so you remember what it's for
ssh-keygen -t ed25519 -C "your_email@example.com - vps-2026-12"
```

You will be prompted for three things:

1. **File in which to save the key** — press `Enter` to accept the default `~/.ssh/id_ed25519`, or type a custom path if you want a key just for this VPS, for example `~/.ssh/vps_prod_key`. Using a separate file per server is a good habit: if one key leaks, only that one server is at risk.
2. **Passphrase** — optional but recommended. This encrypts the private key file on disk, so if your laptop is stolen the key cannot be used without the passphrase. Press `Enter` for no passphrase if you want fully automated logins (for scripts); type a passphrase for everyday manual use.
3. **Same passphrase again** — confirm.

When it finishes you have two files in `~/.ssh/`:

```
~/.ssh/id_ed25519       <- private key, NEVER share, NEVER upload
~/.ssh/id_ed25519.pub   <- public key, this one goes on servers
```

### (Optional) Start the ssh-agent and add the key

If you set a passphrase you do not want to type it on every login. The **ssh-agent** remembers the passphrase for your terminal session.

```bash
# Start the agent (run once per terminal session)
eval "$(ssh-agent -s)"

# Add your key to the agent (asks for the passphrase once)
ssh-add ~/.ssh/id_ed25519
```

On macOS you can add this to `~/.ssh/config` so the passphrase is stored in the Keychain permanently:

```
Host *
    AddKeysToAgent yes
    UseKeychain yes
    IdentityFile ~/.ssh/id_ed25519
```

### Verify the key exists

```bash
ls -l ~/.ssh/id_ed25519*
```

You should see two files with permissions `-rw-------` (private) and `-rw-r--r--` (public). If the private key has loose permissions, SSH will refuse to use it. Fix with:

```bash
chmod 700 ~/.ssh
chmod 600 ~/.ssh/id_ed25519
chmod 644 ~/.ssh/id_ed25519.pub
```

You now have a key. The next step is to put the **public** half on the server.

---

## Part 2 — Log Into Your VPS for the First Time

You will need the **public IP** of your VPS and the **root password** the provider emailed you. In all examples below replace `1.2.3.4` with your VPS IP.

### Log in as root over SSH

```bash
ssh root@1.2.3.4
```

The first time you connect you will see a message like:

```
The authenticity of host '1.2.3.4 (1.2.3.4)' can't be established.
ED25519 key fingerprint is SHA256:abcd1234...
Are you sure you want to continue connecting (yes/no/[fingerprint])?
```

Type `yes` and press Enter. This records the server's fingerprint in `~/.ssh/known_hosts` so that future changes (a man-in-the-middle attack, or a reinstalled server) produce a warning instead of silent acceptance.

Enter the root password when prompted. You will not see the characters as you type — this is normal, not a bug.

You are now inside the server. The prompt changes from your local username to `root@vps:~#`.

### Run the very first update

A fresh VPS image is usually a few weeks out of date. Update the package lists and the installed packages right away:

```bash
apt update && apt full-upgrade -y
```

`apt update` refreshes the list of available packages. `apt full-upgrade` installs new versions, including ones that need new dependencies. The `-y` answers yes to all prompts.

If the kernel was updated, reboot to load it:

```bash
reboot
```

Your SSH connection will drop. Wait 20–30 seconds and reconnect with `ssh root@1.2.3.4`.

### Set the hostname and timezone

Give the server a name so its logs and prompts are easy to recognize:

```bash
# Replace 'web-prod-01' with whatever name makes sense for you
hostnamectl set-hostname web-prod-01

# Set the timezone (list zones with: timedatectl list-timezones)
timedatectl set-timezone America/Toronto

# Verify
hostnamectl
timedatectl
```

You are still logged in as **root**, which has unlimited power and is the account every bot on the internet is trying to break into. The next part fixes that.

---

## Part 3 — First Steps Inside the VPS

### Create a non-root user with sudo

Working as root is dangerous — one typo like `rm -rf /` can destroy the system, and any compromised program also has full power. The Linux convention is to use a normal account for everyday work and switch to root only when needed, via `sudo` (which logs every privileged command).

Create your user. Replace `deploy` with whatever username you like:

```bash
# Create the user, a home directory, and add to the sudo group
adduser deploy
usermod -aG sudo deploy
```

`adduser` will prompt for a full name, room number, etc. — you can leave them blank by pressing Enter. The important fields are the **password** (use a long, random one — a password manager can generate it) and the confirmation.

`usermod -aG sudo deploy` adds the new user to the `sudo` group. On Ubuntu and Debian, members of `sudo` are allowed to run any command as root by typing their own password.

### Copy your SSH key to the new user

Your public key (the `~/.ssh/id_ed25519.pub` from Part 1) needs to be on the server in the new user's `~/.ssh/authorized_keys` file. The easiest way is `ssh-copy-id` run from your **local** machine — but you cannot use it yet because the new user is not allowed to log in over SSH until the key is in place.

The simplest one-liner, run **on the server** while logged in as root, creates the directory and the file with the correct permissions:

```bash
# Run this ON THE SERVER as root.
# Paste your PUBLIC key (the contents of ~/.ssh/id_ed25519.pub on your laptop)
# between the quotes where it says PASTE_PUBLIC_KEY_HERE.

mkdir -p /home/deploy/.ssh
echo 'PASTE_PUBLIC_KEY_HERE' > /home/deploy/.ssh/authorized_keys
chown -R deploy:deploy /home/deploy/.ssh
chmod 700 /home/deploy/.ssh
chmod 600 /home/deploy/.ssh/authorized_keys
```

To get the public key contents on your laptop, run from a **local** terminal:

```bash
cat ~/.ssh/id_ed25519.pub
```

Copy the entire output (it starts with `ssh-ed25519 ` and ends with your comment), paste it between the single quotes in the `echo` line above, and run that block on the server.

### Test the new login in a SECOND terminal

This is the most important habit in the whole guide. Do NOT close your root SSH session yet. Open a **second local terminal** and try logging in as the new user:

```bash
ssh deploy@1.2.3.4
```

If everything worked, you are now logged in as `deploy`. Test that `sudo` works:

```bash
sudo whoami
# should print: root
```

If `sudo whoami` prints `root` you are good. **Keep both terminals open** — the root terminal is your safety net while you change SSH settings in Part 4. You can close the root terminal only after Part 4 is verified and you can still log in as `deploy`.

### What you have now

- A non-root user `deploy` with sudo rights.
- Your SSH key in `deploy`'s `authorized_keys`.
- The system updated and the hostname/timezone set.

You are still logging in over the default SSH port 22 with password authentication still enabled. The next part locks that down.

---

## Part 4 — Securing the VPS (Manual Method)

This part walks through each hardening layer with copy-paste commands. The same layers are available as automated menu items in `vps-harden.sh` (Part 6).

**Order matters.** Configure the firewall to allow your SSH port BEFORE enabling it, or you lock yourself out. Test key-based login in a second terminal BEFORE disabling password login, or you cannot get back in.

### 4.1 Configure the firewall with UFW

UFW (Uncomplicated Firewall) is a front-end for iptables/nftables. The default policy is to deny all incoming traffic and allow all outgoing traffic, then you punch holes for the services you actually run.

```bash
sudo apt install -y ufw

# Default policies
sudo ufw default deny incoming
sudo ufw default allow outgoing

# Allow SSH BEFORE enabling the firewall.
# If you already changed the SSH port (Section 4.3), allow THAT port here instead.
sudo ufw allow OpenSSH
# or, for a custom port like 2222:
# sudo ufw allow 2222/tcp

# Allow common web ports if you will run a website (skip if not)
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp

# Enable the firewall
sudo ufw enable
# Type 'y' when it asks if it could disrupt SSH — you already allowed SSH above.

# Verify
sudo ufw status verbose
```

### 4.2 Install Fail2ban

Fail2ban watches the SSH log and bans IPs that fail too many logins. It is the single most effective anti-bot tool on a public-facing server.

```bash
sudo apt install -y fail2ban

# fail2ban ships with sensible defaults for sshd. Verify the sshd jail is active:
sudo systemctl enable --now fail2ban
sudo fail2ban-client status sshd
```

If you change the SSH port later, edit `/etc/fail2ban/jail.local` and set `port = 2222` (or whatever you chose) under the `[sshd]` section, then `sudo systemctl restart fail2ban`.

### 4.3 Harden SSH (custom port, key-only, no root)

This is the highest-impact change and the easiest to get wrong, so follow it in order and keep that second terminal open.

Pick a new SSH port between 1024 and 65535 — something easy to remember but not 22. The example uses `2222`.

```bash
# Make a backup of the sshd config
sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak

# Edit the config (nano is friendlier than vi if you are new)
sudo nano /etc/ssh/sshd_config
```

Find and change (or add) these lines:

```
Port 2222
PermitRootLogin no
PasswordAuthentication no
PubkeyAuthentication yes
AllowUsers deploy
```

Save and exit (`Ctrl+O`, Enter, `Ctrl+X` in nano). Then tell the firewall about the new port and validate the config:

```bash
# Allow the new SSH port BEFORE restarting sshd
sudo ufw allow 2222/tcp

# Validate the config (catches typos before they lock you out)
sudo sshd -t
# no output = good; any output = fix it before continuing

# Restart sshd to apply
sudo systemctl restart ssh
```

**Test from a third local terminal** with the new port:

```bash
ssh -p 2222 deploy@1.2.3.4
```

If login works, you can also remove the old `OpenSSH` rule from UFW (which allowed port 22):

```bash
sudo ufw delete allow OpenSSH
```

Only now, with key login working on the new port, can you safely close the root terminal from Part 3. From now on your only way in is `ssh -p 2222 deploy@1.2.3.4` using your private key.

### 4.4 Enable automatic security updates

Ubuntu and Debian ship `unattended-upgrades` for this. It installs security patches automatically and can reboot the server automatically when a kernel update requires it (you control that behaviour).

```bash
sudo apt install -y unattended-upgrades apt-listchanges

# Enable with the default security-only policy
sudo dpkg-reconfigure -plow unattended-upgrades
# Answer 'Yes' to 'Automatically download and install stable updates'

# Verify it is active
systemctl status unattended-upgrades --no-pager
```

To review what it has installed:

```bash
tail -50 /var/log/unattended-upgrades/unattended-upgrades.log
```

### 4.5 AppArmor and kernel sysctl hardening

AppArmor confines programs to a list of allowed resources. On Ubuntu it is installed and enabled by default; on Debian you may need to install it.

```bash
sudo apt install -y apparmor apparmor-utils
sudo systemctl enable --now apparmor
sudo aa-status
```

For kernel-level hardening, add a sysctl snippet. These settings block common network attacks and reduce information leaks.

```bash
sudo tee /etc/sysctl.d/99-hardening.conf > /dev/null <<'EOF'
# Disable packet forwarding (turn OFF if this is a router or VPN server)
net.ipv4.ip_forward = 0

# Block source-routed packets
net.ipv4.conf.all.accept_source_route = 0
net.ipv4.conf.default.accept_source_route = 0

# Block ICMP redirect acceptance
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0
net.ipv6.conf.all.accept_redirects = 0
net.ipv6.conf.default.accept_redirects = 0

# Enable reverse path filtering
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1

# Log martian packets
net.ipv4.conf.all.log_martians = 1

# Enable TCP SYN cookies (SYN flood protection)
net.ipv4.tcp_syncookies = 1

# Ignore ICMP echo requests (ping) - optional, comment out if you need ping
net.ipv4.icmp_echo_ignore_all = 1
EOF

sudo sysctl --system
```

If you depend on ping for monitoring, comment out the last line and re-run `sudo sysctl --system`.

### 4.6 (Optional) Tailscale for private access

Tailscale builds a private mesh between your devices. Once it is running you can SSH to the VPS over a private IP that is not exposed to the public internet, and you can even close port 22 entirely.

```bash
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up

# It will print a URL. Open it in a browser on your laptop and approve the device.
# After approval, note the 100.x.y.z address it gives the VPS.
```

You can now SSH from your laptop using `ssh -p 2222 deploy@100.x.y.z` and (if you also keep UFW allowing the tailscale interface) drop the public SSH rule entirely.

### 4.7 (Optional) CrowdSec instead of (or with) Fail2ban

CrowdSec is a modern replacement for Fail2ban that shares attack signals across all users, so an IP attacking one server gets banned on every server. It also has a free web console.

```bash
curl -s https://packagecloud.io/install/repositories/crowdsec/crowdsec/script.deb.sh | sudo bash
sudo apt install -y crowdsec crowdsec-firewall-bouncer
sudo cscli metrics
```

You can run CrowdSec alongside Fail2ban, but most people pick one. If you switch, uninstall Fail2ban (`sudo apt remove fail2ban`) to avoid conflicts.

### 4.8 (Optional) ClamAV and Lynis for scanning and auditing

ClamAV scans files for known malware signatures. It is most useful if your VPS handles user-uploaded files or runs a mail server.

```bash
sudo apt install -y clamav clamav-daemon
sudo systemctl enable --now clamav-daemon
# Update signatures manually the first time
sudo systemctl stop clamav-freshclam
sudo freshclam
sudo systemctl start clamav-freshclam
# Scan a directory
clamscan -r /home/deploy
```

Lynis is an auditing tool that produces a report of security recommendations. Run it after hardening to see what else you could improve.

```bash
sudo apt install -y lynis
sudo lynis audit system
# Read the warnings and suggestions; do NOT blindly apply every one.
# Key sections in the output: Warnings, Suggestions, Hardening Index.
```

### 4.9 Verify the hardened state

Run this checklist at the end:

```bash
# Firewall is up and only your ports are open
sudo ufw status verbose

# SSH config validates and key login works on the new port
sudo sshd -t
ssh -p 2222 deploy@1.2.3.4   # from your laptop, should succeed

# fail2ban (or crowdsec) is running
sudo fail2ban-client status        # or: sudo cscli metrics

# Automatic updates active
systemctl is-active unattended-upgrades

# AppArmor enforcing
sudo aa-status | head -5

# No new suspicious logins
sudo journalctl -u ssh --since "1 hour ago" | tail -30
```

If everything above looks right, your VPS is in good shape. You can close the root terminal you opened back in Part 2.

---

## Part 5 — Using the Setup Script

The manual steps in Parts 1–3 are the same every time. The `vps-setup.sh` script automates them so a new VPS is ready in under a minute.

### How it works

You edit **one** small config file, `vps-setup.conf`, with the details for this VPS. Then you run `vps-setup.sh` from your **local** machine. The script:

1. Reads the config.
2. Generates an ed25519 key locally (skipped if the key file already exists).
3. Copies the public key to the server using the root password (one-time, via `ssh-copy-id`).
4. SSHes in as root and runs the first-login setup: `apt update && full-upgrade`, sets hostname and timezone, creates the sudo user, installs the key for that user.
5. Verifies that key login as the new user works on the SSH port you chose.

Nothing destructive — the script only adds, never removes. You can re-run it safely.

### The config file

Open `vps-setup.conf` in any text editor. It looks like this (a full template ships in the same folder):

```bash
# === Required ===
VPS_IP="1.2.3.4"
VPS_USER="root"                # initial user, usually root for a fresh VPS
NEW_USERNAME="deploy"          # the sudo user the script will create
KEY_NAME="vps_prod_key"        # filename for the new key in ~/.ssh/

# === Optional (defaults shown) ===
SSH_PORT="22"                  # port to connect on for first login
NEW_SSH_PORT="2222"            # port SSH will move to (set by the script)
HOSTNAME="web-prod-01"
TIMEZONE="America/Toronto"
KEY_COMMENT="vps - 2026-12"
```

Edit one field per line. Comments with `#` are ignored. Save the file.

### Run the script

From your local machine, in the same folder as the script and the config:

```bash
chmod +x vps-setup.sh
./vps-setup.sh
```

The script will:

- Ask you to confirm the config it loaded (one `y/N` prompt).
- Ask for the root password once (this is the only time the password is used; from then on the script uses the SSH key).
- Print each step it is running so you can follow along.
- End with a `ssh -p 2222 deploy@1.2.3.4` line you can copy to test the new login.

If anything goes wrong the script stops and prints the failing command. The most common issue is the wrong root password — re-check the email from your provider and re-run.

### Reusing it for a second VPS

Copy the folder, edit `vps-setup.conf` with the new IP, hostname, and (optionally) a new key name, and run again. Each VPS gets its own key file by default, so a key compromised on one VPS does not affect the others.

### What the script does NOT do

- It does **not** enable the firewall or change SSH settings beyond setting the new port. That is the hardening script's job, and it is interactive so you can pick what to install on this VPS.
- It does **not** disable root login or password authentication. The hardening script does that, but only after you confirm key login works.
- It does **not** reboot. If `apt full-upgrade` installs a new kernel you will see a notice to reboot at the end.

---

## Part 6 — Using the Hardening Script

`vps-harden.sh` is the security half of the toolkit. It is **interactive** — every run shows a menu and you pick which tools to install on this VPS. That way one VPS can run every hardening layer, another can run only the basics, and you can come back later to add more.

### Run it

Log into the VPS as your sudo user (not root), upload the script, and run:

```bash
# On your laptop, copy the script to the VPS:
scp -P 2222 vps-harden.sh deploy@1.2.3.4:~/

# On the VPS:
chmod +x vps-harden.sh
sudo ./vps-harden.sh
```

You will see a menu like this:

```
============================================================
  VPS Hardening Menu — pick what to install on this server
============================================================
  1) UFW firewall                    [installed: no]
  2) SSH hardening (port, key-only, no root)  [installed: no]
  3) Fail2ban                        [installed: no]
  4) Unattended-upgrades (auto security patches)  [installed: no]
  5) AppArmor + sysctl kernel hardening  [installed: no]
  6) Tailscale (private mesh)         [installed: no]
  7) CrowdSec (community threat intel)  [installed: no]
  8) ClamAV + Lynis (scanner + audit)  [installed: no]
  9) Select ALL
  a) Apply selected items
  q) Quit
------------------------------------------------------------
Enter choice(s), comma-separated (e.g. 1,2,4): 
```

Type the numbers of the items you want to install, comma-separated, for example `1,2,3,4,5` to install the firewall, harden SSH, install Fail2ban, turn on auto-updates, and lock down the kernel. Press Enter. The script installs each one in order, prints what it is doing, and at the end runs the verification checklist from Part 4.9.

The `[installed: yes]` markers update as you go, so a second run a week later shows you what is already in place.

### Order the script enforces for safety

Items 1 (UFW) and 2 (SSH hardening) are linked: if you pick SSH hardening the script will automatically open the new SSH port in UFW before changing the SSH config, then validate the config with `sshd -t`, then restart sshd, and finally walk you through testing the new port from a second terminal before continuing. You will not be locked out by a typo.

### Re-running later

Run `sudo ./vps-harden.sh` again any time. Already-installed items are detected and skipped, so adding CrowdSec a month after the initial install is one menu selection. The script is idempotent — safe to run repeatedly.

### What the script will NOT do

- It will not uninstall anything. If you want to remove an item, do it manually (e.g. `sudo apt remove fail2ban`).
- It will not make configuration choices for you that depend on your environment (e.g. whether to expose SSH publicly when Tailscale is installed). It prints clear guidance instead and lets you decide.

---

## Part 7 — Post-Setup Verification & Maintenance

After hardening, run this checklist once a week (or after any change):

```bash
# 1. Firewall still up and tight
sudo ufw status verbose

# 2. SSH config still validates
sudo sshd -t && echo "sshd config OK"

# 3. Fail2ban / CrowdSec still protecting
sudo fail2ban-client status sshd    # or: sudo cscli metrics

# 4. Auto-updates active and recently ran
systemctl is-active unattended-upgrades
tail -20 /var/log/unattended-upgrades/unattended-upgrades.log

# 5. AppArmor still enforcing
sudo aa-status | head -5

# 6. Recent SSH logins (look for unknown IPs)
sudo journalctl -u ssh --since "yesterday" | grep Accepted

# 7. Failed login attempts (Fail2ban should be banning these)
sudo journalctl -u ssh --since "yesterday" | grep Failed | tail -20

# 8. Disk and memory health
df -h
free -h
```

A simple monthly routine:

- Run `sudo apt update && sudo apt full-upgrade -y` once even with auto-updates on, to catch non-security updates.
- Run `sudo lynis audit system` once a month and read the Warnings section.
- Check `sudo cscli metrics` (if CrowdSec is installed) for the attack trends on your server.

Set up log summaries with logwatch if you want a daily email:

```bash
sudo apt install -y logwatch
# Default daily summary is mailed to root; check /var/log/syslog for output
```

---

## Part 8 — Troubleshooting & Recovery

The most common VPS disasters all involve losing SSH access. Every one of them is recoverable if you keep your head.

### "I locked myself out of SSH"

Every VPS provider has a **web console** (sometimes called VNC, KVM, or rescue mode) in their control panel. It gives you a terminal that does not depend on SSH. Log into the provider dashboard, open the console, sign in as root (or with the rescue password the provider gives you), and fix the broken config.

The usual fixes:

```bash
# Edit the SSH config back to a known-good state
nano /etc/ssh/sshd_config
sshd -t && systemctl restart ssh

# Or restore the backup you made in 4.3
cp /etc/ssh/sshd_config.bak /etc/ssh/sshd_config
sshd -t && systemctl restart ssh

# If UFW blocked you, allow SSH from the console:
ufw allow OpenSSH
# or for a custom port:
ufw allow 2222/tcp
```

### "Fail2ban banned my own IP"

If you mistyped your SSH key passphrase five times, Fail2ban may have banned your IP. Fix from the web console or another IP:

```bash
# List current bans
sudo fail2ban-client status sshd

# Unban your IP (replace 5.6.7.8 with your home/office IP)
sudo fail2ban-client set sshd unbanip 5.6.7.8

# To whitelist your IP permanently, add it to /etc/fail2ban/jail.local:
# [DEFAULT]
# ignoreip = 127.0.0.1/8 ::1 5.6.7.8
# then:
sudo systemctl restart fail2ban
```

### "SSH key permission denied"

The most common cause is wrong permissions on the local key or the remote `authorized_keys`.

On your **local** machine:

```bash
chmod 700 ~/.ssh
chmod 600 ~/.ssh/id_ed25519
chmod 644 ~/.ssh/id_ed25519.pub
```

On the **server** (via web console if needed):

```bash
chmod 700 /home/deploy/.ssh
chmod 600 /home/deploy/.ssh/authorized_keys
chown -R deploy:deploy /home/deploy/.ssh
```

Debug a failing key with verbose SSH output from your laptop:

```bash
ssh -v -p 2222 deploy@1.2.3.4
# Look for lines starting with 'debug1:' for clues
```

### "I forgot the sudo password for my user"

From the web console, log in as root and reset it:

```bash
passwd deploy
```

### "apt update fails with hash sum mismatch"

Usually a stale mirror cache. Fix:

```bash
sudo apt clean
sudo rm -rf /var/lib/apt/lists/*
sudo apt update
```

### "Reboot did not come back"

Most providers let you force-reboot from the dashboard. If that fails, boot into rescue mode, run `fsck -y /dev/sda1` (replace with the right device shown by `lsblk`), and reboot.

---

## Appendix A — Command Quick Reference

### Local SSH commands

```bash
ssh-keygen -t ed25519 -C "comment"     # generate a key
ssh-add ~/.ssh/id_ed25519             # load key into agent
ssh -p 2222 deploy@1.2.3.4            # log in on a custom port
ssh-copy-id -p 2222 deploy@1.2.3.4     # copy public key to server
scp -P 2222 file.txt deploy@1.2.3.4:~/ # copy a file to the server
```

### Server SSH commands

```bash
sudo nano /etc/ssh/sshd_config        # edit config
sudo sshd -t                          # validate config
sudo systemctl restart ssh            # apply changes
sudo systemctl status ssh             # check status
```

### UFW firewall commands

```bash
sudo ufw status verbose               # see rules
sudo ufw allow 2222/tcp               # open a port
sudo ufw delete allow OpenSSH         # remove a rule
sudo ufw disable                      # turn off (use carefully)
sudo ufw reset                        # reset all rules (use carefully)
```

### Fail2ban commands

```bash
sudo fail2ban-client status           # list jails
sudo fail2ban-client status sshd      # see bans in sshd jail
sudo fail2ban-client set sshd unbanip IP   # unban an IP
sudo systemctl restart fail2ban       # reload config
```

### Log commands

```bash
sudo journalctl -u ssh --since today  # today's SSH log
sudo journalctl -p err --since "1 hour ago"  # errors in last hour
sudo journalctl -f                    # follow live logs (Ctrl+C to stop)
tail -50 /var/log/unattended-upgrades/unattended-upgrades.log
```

### Package commands

```bash
sudo apt update                       # refresh package list
sudo apt full-upgrade -y              # upgrade everything
sudo apt autoremove --purge -y        # remove orphan packages
sudo apt install PKG                  # install a package
sudo apt remove PKG                   # remove a package
apt search TERM                       # search for a package
```

---

## Appendix B — Glossary

**SSH (Secure Shell):** A protocol for encrypted remote login and command execution over a network.

**SSH key pair:** Two files — a private key (kept secret on your laptop) and a public key (placed on servers you log into). The server proves you own the private key without you ever sending it.

**ed25519:** A modern public-key algorithm. Preferred over RSA for being shorter, faster, and considered at least as secure.

**authorized_keys:** A file in `~/.ssh/` on the server that lists the public keys allowed to log in as that user.

**sudo:** A command that lets a normal user run a single command as root (or another user), after typing their own password. Every use is logged.

**UFW (Uncomplicated Firewall):** A user-friendly front-end for the iptables/nftables packet filter built into the Linux kernel.

**Fail2ban:** A daemon that watches log files and bans IPs that produce too many failed logins, by inserting temporary firewall rules.

**CrowdSec:** A modern Fail2ban alternative that shares attack signals across all installed servers, so an IP attacking one is banned on all of them.

**unattended-upgrades:** A Debian/Ubuntu package that installs security updates automatically in the background.

**AppArmor:** A Linux security module that confines programs to a whitelist of files and capabilities, limiting the damage of a compromised program.

**sysctl:** A command that reads and changes kernel parameters at runtime. The settings live in `/etc/sysctl.d/`.

**Tailscale:** A mesh VPN built on WireGuard that gives each of your devices a private IP that works anywhere, without exposing services to the public internet.

**Lynis:** An auditing tool that runs hundreds of checks and produces a list of security recommendations for a Linux system.

**ClamAV:** An open-source antivirus engine for detecting malware in files, mostly useful for files exchanged with Windows machines or mail servers.

**ssh-agent:** A background program that holds your decrypted private keys in memory so you do not type the passphrase on every connection.

**Public key vs private key:** The public key (`.pub` file) can be shared freely and goes on every server. The private key (no extension) never leaves your laptop. Anyone with the private key can log in as you — protect it like a password.

---

*End of guide. Re-run `vps-setup.sh` for each new VPS, and `vps-harden.sh` whenever you want to add or check hardening layers.*
