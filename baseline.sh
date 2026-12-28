#!/usr/bin/env bash
# Sets up a fresh Ubuntu server. Run on the server: sudo bash baseline.sh YOUR_USERNAME YOUR_KEY.pub
# Safe to run again: each step leaves the server the same if it is already done.
set -euo pipefail

usage="Usage: sudo bash baseline.sh YOUR_USERNAME YOUR_KEY.pub"
user="${1:?$usage}"
key_file="${2:?$usage}"
ssh_conf=/etc/ssh/sshd_config.d/00-baseline.conf

stop() { echo "STOPPED: $*" >&2; exit 1; }
step() { echo; echo "== $*"; }

# Check everything first, so a typo cannot leave the server half set up.
[ "$(id -u)" -eq 0 ] || stop "run this with sudo"
[ "$user" != root ] || stop "pick a normal username, not root"
[ -r "$key_file" ] || stop "cannot read $key_file"
grep -q "PRIVATE KEY" "$key_file" && stop "$key_file is a private key. Use the .pub file"
ssh-keygen -lf "$key_file" >/dev/null 2>&1 || stop "$key_file is not an SSH public key"

step "Packages"
missing=()
for package in ufw unattended-upgrades; do
  dpkg -s "$package" 2>/dev/null | grep -q "^Status: install ok installed" || missing+=("$package")
done
if [ "${#missing[@]}" -gt 0 ]; then
  apt-get update
  DEBIAN_FRONTEND=noninteractive apt-get install -y "${missing[@]}"
fi

step "User $user"
id "$user" >/dev/null 2>&1 || adduser --disabled-password --gecos "" "$user"
usermod -aG sudo "$user"

step "SSH key for $user"
home="$(getent passwd "$user" | cut -d: -f6)"
group="$(id -gn "$user")"
keys="$home/.ssh/authorized_keys"
install -d -m 700 -o "$user" -g "$group" "$home/.ssh"
[ -e "$keys" ] || install -m 600 -o "$user" -g "$group" /dev/null "$keys"
[ -z "$(tail -c 1 "$keys")" ] || echo >>"$keys"
# A key file made on Windows can end its lines with \r, so ignore that when comparing.
while read -r line; do
  [ -z "$line" ] || grep -qxF -- "$line" <(tr -d '\r' <"$keys") || echo "$line" >>"$keys"
done < <(tr -d '\r' <"$key_file"; echo)
chown "$user:$group" "$keys"
chmod 600 "$keys"

step "SSH: keys only, no root"
mkdir -p /run/sshd # sshd cannot test its settings without this folder
sshd -t || stop "the SSH settings already on this server have an error. Fix that first"
# sshd keeps the first value it reads, so this file has to sort before the others.
cat >"$ssh_conf" <<'EOF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
EOF
sshd -t
systemctl try-reload-or-restart ssh

step "Firewall"
# Let SSH in before the firewall goes on, or this session would be locked out.
sshd -T | awk '$1 == "port" {print $2}' | while read -r port; do
  ufw allow "$port/tcp" comment SSH
done
ufw default deny incoming
ufw default allow outgoing
ufw --force enable

step "Automatic updates"
cat >/etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF
systemctl enable --now unattended-upgrades apt-daily.timer apt-daily-upgrade.timer

echo
if [ "$(passwd -S "$user" | cut -d' ' -f2)" != P ]; then
  echo "$user has no password yet, and sudo asks for one. Set it now: sudo passwd $user"
fi
echo "Done. Keep this window open and test a new login before you close it."
