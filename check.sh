#!/usr/bin/env bash
# Checks that this server is locked down. Run on the server: sudo bash check.sh YOUR_USERNAME
user="${1:?Usage: sudo bash check.sh YOUR_USERNAME}"
[ "$(id -u)" -eq 0 ] || { echo "Run this with sudo"; exit 2; }

failed=0
check() { # check "what it proves" command...
  local name="$1"; shift
  if "$@" >/dev/null 2>&1; then echo "PASS  $name"; else echo "FAIL  $name"; failed=1; fi
}
ssh_setting() { sshd -T | grep -qix "$1 $2"; }
in_sudo() { id -nG "$user" | grep -qw sudo; }
has_key() { [ -s "$(getent passwd "$user" | cut -d: -f6)/.ssh/authorized_keys" ]; }
firewall_on() { ufw status | grep -q "^Status: active"; }
incoming_blocked() { ufw status verbose | grep -q "deny (incoming)"; }
updates_on() { systemctl is-enabled unattended-upgrades && apt-config dump APT::Periodic::Unattended-Upgrade | grep -q '"1"'; }

check "$user exists"                      id "$user"
check "$user can use sudo"                in_sudo
check "$user has an SSH key"              has_key
check "Password logins are refused"       ssh_setting passwordauthentication no
check "Keyboard logins are refused"       ssh_setting kbdinteractiveauthentication no
check "Root cannot log in over SSH"       ssh_setting permitrootlogin no
check "Firewall is on"                    firewall_on
check "Incoming traffic is blocked first" incoming_blocked
check "Automatic updates are on"          updates_on

[ "$failed" -eq 0 ] && echo "All checks passed" || echo "Not finished yet"
exit "$failed"
