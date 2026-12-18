#!/usr/bin/env bash
#===============================================================================
# setup-hermes-user.sh — create the dedicated OS user for Hermes Agent
#-------------------------------------------------------------------------------
# WHAT THIS SCRIPT DOES (LOCAL LINUX MINT, Ubuntu-based):
#
#   1. Creates a dedicated service account named "hermes" — a real account
#      with a home directory (needed by the Hermes source installer and the
#      per-agent homes under ~/.hermes/profiles), but with the password
#      LOCKED so nobody can log in as it interactively, and NO sudo rights.
#   2. Locks the account password (passwd -l) and tightens home permissions
#      to 0750 (owner rwx, group rx, no access for others).
#   3. Enables systemd lingering for the account, exactly as the official
#      Hermes documentation's "Non-Sudo / System Service User Installs"
#      section prescribes for a Linux user service that must survive logout:
#          sudo loginctl enable-linger SERVICE_USER
#   4. Prints the remaining steps from that same official section for you to
#      run AS the hermes user (installer, PATH, hermes doctor).
#
# WHY A DEDICATED USER (sources: official Hermes docs):
#   - "Run the source installer as the intended service user. Its home, tool
#     store, configuration, and launcher must belong to that user."
#       — https://hermesagent.com/docs/getting-started/installation
#   - "Run as non-root — never run the gateway as root."
#       — https://hermesagent.com/docs/user-guide/security
#     (Gateway Deployment Checklist)
#   - "On the default local terminal backend, the agent still has the same
#     filesystem access as your user account."
#       — https://hermesagent.com/docs/user-guide/profiles
#     A separate OS account is the actual permission boundary between the
#     agent's work and YOUR files.
#
# WHAT THIS SCRIPT DOES *NOT* DO:
#   - It does NOT install Hermes (the official installer must run as the
#     service user itself, so it is left to you, command printed below).
#   - It does NOT give hermes any sudo rights (that is the point).
#   - It does NOT create per-agent OS users: the official documentation
#     describes multiple agents as separate Hermes homes
#     (~/.hermes/profiles/<name>/) under ONE account, each with its own
#     gateway process — not as separate OS users. There is no official
#     per-agent OS user/group procedure to follow.
#
# USAGE:  sudo ./setup-hermes-user.sh [username]
#         default username: hermes
#===============================================================================

set -u
USER_NAME="${1:-hermes}"
[ "$(id -u)" -eq 0 ] || { echo "run with sudo" >&2; exit 2; }
echo "This creates/verifies the dedicated service user \"$USER_NAME\" (no sudo, locked password)."
echo ""

#-------------- create the account (idempotent) --------------------------------
if id "$USER_NAME" >/dev/null 2>&1; then
    echo "- user $USER_NAME already exists:"
    id "$USER_NAME"
else
    echo "- creating $USER_NAME: system account, home /home/$USER_NAME, shell /bin/bash"
    # -r   : system account (uid < 1000, never shown on login screens)
    # -m   : create the home directory (required by the Hermes installer)
    # shell /bin/bash: the service user must be able to run the installer and
    # hermes commands via 'sudo -u hermes ...' and systemd user units.
    useradd -r -m -d "/home/$USER_NAME" -s /bin/bash \
        -c "Hermes Agent service user (no sudo)" "$USER_NAME"
    echo "- locking the password (no interactive logins as this user)"
    passwd -l "$USER_NAME"
    echo "- setting home permissions to 0750"
    chmod 750 "/home/$USER_NAME"
    echo "- user created:"
    id "$USER_NAME"
fi

#-------------- linger (official docs step) -------------------------------------
echo "- enabling lingering so user services survive logout (official docs step):"
if command -v loginctl >/dev/null 2>&1; then
    loginctl enable-linger "$USER_NAME" 2>/dev/null \
        && echo "  loginctl enable-linger $USER_NAME — done" \
        || echo "  (loginctl failed — if this box is not booted with systemd, skip this step)"
else
    echo "  loginctl not available; on Mint/Ubuntu run: sudo loginctl enable-linger $USER_NAME"
fi

#-------------- what to run next (as the service user) --------------------------
cat <<EOF

==========================================================================
NEXT STEPS — run these as the $USER_NAME user (from the official docs,
https://hermesagent.com/docs/getting-started/installation):

1) As an administrator, install build prerequisites first if you have not:
     sudo apt update
     sudo apt install -y build-essential git curl ca-certificates
   (plus Chromium libraries only if the agent will browse locally — see docs)

2) As the service user, run the regular installer:
     sudo -u $USER_NAME bash -lc 'curl -fsSL https://hermesagent.com/install.sh | bash'
   Security note: review install.sh in a browser before piping it to bash.

3) Make the launcher reachable in that user's shell environment:
     sudo -u $USER_NAME bash -lc 'echo "export PATH=\\"\$HOME/.local/bin:\$PATH\\"" >> ~/.bashrc'

4) Health check from that account:
     sudo -u $USER_NAME bash -lc 'hermes doctor'

5) After configuring, tighten secrets exactly as the docs checklist says:
     sudo -u $USER_NAME chmod 600 /home/$USER_NAME/.hermes/.env
   and give each agent an explicit working directory in its config.yaml:
     terminal:
       backend: local
       cwd: /srv/projects/<project>     # absolute path

6) Create additional agents as separate Hermes homes (NOT OS users):
     sudo -u $USER_NAME bash -lc 'hermes profile create coder'
   Each agent then runs its own gateway:
     sudo -u $USER_NAME bash -lc 'coder gateway install'   # systemd user service

7) Let only your own admin user read the agent's data (example):
     sudo -u $USER_NAME bash -lc 'chmod 700 /home/$USER_NAME/.hermes'
EOF
echo ""
echo "setup-hermes-user.sh done."
exit 0
