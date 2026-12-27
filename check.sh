#!/usr/bin/env bash
# Checks that this server is locked down. Run on the server: sudo bash check.sh YOUR_USERNAME
user="${1:?Usage: sudo bash check.sh YOUR_USERNAME}"
[ "$(id -u)" -eq 0 ] || { echo "Run this with sudo"; exit 2; }

failed=0
check() { # check "what it proves" "how to fix it" command...
  local name="$1" hint="$2"; shift 2
  if "$@" >/dev/null 2>&1; then
    echo "PASS  $name"
  else
    echo "FAIL  $name"
    echo "      Fix: $hint"
    failed=1
  fi
}
ssh_setting() { sshd -T | grep -qix "$1 $2"; }
in_sudo() { id -nG "$user" | grep -qw sudo; }
has_key() { [ -s "$(getent passwd "$user" | cut -d: -f6)/.ssh/authorized_keys" ]; }
firewall_on() { ufw status | grep -q "^Status: active"; }
incoming_blocked() { ufw status verbose | grep -q "deny (incoming)"; }
updates_on() { systemctl is-enabled unattended-upgrades && apt-config dump APT::Periodic::Unattended-Upgrade | grep -q '"1"'; }

check "$user exists" \
  "Create the user first: sudo adduser $user" \
  id "$user"
check "$user can use sudo" \
  "Add the user to sudo: sudo usermod -aG sudo $user, then log in again" \
  in_sudo
check "$user has an SSH key" \
  "Add your public key to ~/.ssh/authorized_keys. Keep this session open until a new login works, so you do not lock yourself out" \
  has_key
check "Password logins are refused" \
  "Set PasswordAuthentication no in the SSH server config, then reload SSH. Test key login first and keep this session open, so you do not lock yourself out" \
  ssh_setting passwordauthentication no
check "Keyboard logins are refused" \
  "Set KbdInteractiveAuthentication no in the SSH server config, then reload SSH. Test key login first and keep this session open, so you do not lock yourself out" \
  ssh_setting kbdinteractiveauthentication no
check "Root cannot log in over SSH" \
  "Set PermitRootLogin no in the SSH server config, then reload SSH. Make sure $user can use sudo first, so you do not lock yourself out" \
  ssh_setting permitrootlogin no
check "Firewall is on" \
  "Allow SSH first, then turn it on: sudo ufw allow OpenSSH && sudo ufw enable. Do not enable it before allowing SSH, or you may lock yourself out" \
  firewall_on
check "Incoming traffic is blocked first" \
  "Allow SSH first, then run: sudo ufw default deny incoming. Do not block incoming traffic before allowing SSH, or you may lock yourself out" \
  incoming_blocked
check "Automatic updates are on" \
  "Install and enable them: sudo apt install unattended-upgrades && sudo dpkg-reconfigure -plow unattended-upgrades" \
  updates_on

[ "$failed" -eq 0 ] && echo "All checks passed" || echo "Not finished yet"
exit "$failed"
