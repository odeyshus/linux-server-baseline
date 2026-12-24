#!/usr/bin/env bash
# Sets up a fresh Ubuntu server: a sudo user, key-only logins, a firewall and automatic updates.
# Run on the server: sudo bash baseline.sh YOUR_USERNAME YOUR_PUBLIC_KEY_FILE
# Safe to run again. Everything that could lock you out is checked before SSH or the firewall changes.
set -euo pipefail

user="${1:?Usage: sudo bash baseline.sh YOUR_USERNAME YOUR_PUBLIC_KEY_FILE}"
key_file="${2:?Usage: sudo bash baseline.sh YOUR_USERNAME YOUR_PUBLIC_KEY_FILE}"
ssh_conf=/etc/ssh/sshd_config.d/00-baseline.conf  # 00 so it is read first: SSH keeps the first value it finds

step() { echo; echo "== $1"; }
stop() { echo "STOPPED: $1" >&2; exit 1; }

# Check everything first. Nothing on the server changes until this part has passed.
[ "$(id -u)" -eq 0 ] || stop "run this with sudo"
grep -qx 'ID=ubuntu' /etc/os-release || stop "this script is only for Ubuntu"
[ "$user" != root ] || stop "choose a username other than root"
[ -f "$key_file" ] || stop "cannot find the key file $key_file"
key="$(tr -d '\r' < "$key_file")"  # files copied from Windows can carry stray \r characters
[[ "$key" =~ ^(ssh-|ecdsa-|sk-) && "$key" != *$'\n'* ]] || stop "$key_file must hold one public key. Use the file ending in .pub"
ssh-keygen -l -f - <<< "$key" > /dev/null 2>&1 || stop "$key_file is not a valid public key"

step "Packages"
for package in ufw unattended-upgrades; do
  if ! dpkg -s "$package" > /dev/null 2>&1; then
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y "$package"
  fi
done

step "User $user"
id "$user" > /dev/null 2>&1 || adduser --disabled-password --gecos "" "$user"
usermod -aG sudo "$user"
# sudo asks for a password, so a user without one could log in but never use sudo.
if [ "$(passwd -S "$user" | cut -d' ' -f2)" != P ]; then
  echo "Choose a password for $user. It is only for sudo, never for logging in over SSH."
  passwd "$user"
fi

step "SSH key"
home="$(getent passwd "$user" | cut -d: -f6)"
group="$(id -gn "$user")"
keys="$home/.ssh/authorized_keys"
install -d -m 700 -o "$user" -g "$group" "$home/.ssh"
touch "$keys"
if ! grep -qxF "$key" "$keys"; then
  [ -z "$(tail -c 1 "$keys")" ] || echo >> "$keys"  # do not join two keys on one line
  echo "$key" >> "$keys"
fi
chown "$user:$group" "$keys"
chmod 600 "$keys"

step "SSH settings"
cat > "$ssh_conf" << 'EOF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
EOF
mkdir -p /run/sshd  # sshd needs this folder to test its settings when no one is connected
if ! sshd -t; then
  rm "$ssh_conf"
  stop "SSH rejected the new settings, so they were removed"
fi

step "Firewall"
# Allow SSH on whichever port it really uses before turning the firewall on.
ports="$(sshd -T | awk '$1 == "port" { print $2 }')"
[ -n "$ports" ] || stop "cannot tell which port SSH uses, so the firewall was left alone"
for port in $ports; do ufw allow "$port/tcp"; done
ufw default deny incoming
ufw default allow outgoing
ufw --force enable

step "Automatic updates"
cat > /etc/apt/apt.conf.d/20auto-upgrades << 'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF
systemctl enable --now unattended-upgrades

# Last, so the new rules only take effect once everything else has worked. Open sessions stay open.
step "Turn on the SSH settings"
systemctl try-reload-or-restart ssh

echo
echo "Done. Keep this window open, and test the login from a second one: ssh $user@YOUR_SERVER"
echo "Then check the result: sudo bash check.sh $user"
