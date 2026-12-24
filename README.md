# Linux server baseline

One script that takes a fresh Ubuntu server and sets up a sudo user, key-only logins, a firewall and automatic updates.

## The problem

A new server is often reachable before anyone has secured it. Setting it up by hand means several small steps, and a mistake in the SSH or firewall step can lock you out.

## What is here now

- `baseline.sh` does the setup.
- `check.sh` tells you which parts are already safe. It changes nothing.

## Set up a server

You need a fresh Ubuntu server you can log in to, and an SSH key. If you have no key yet, run `ssh-keygen -t ed25519` on your own computer.

**1. Copy the scripts and your public key to the server.** Use the key file ending in `.pub`:

```bash
scp baseline.sh check.sh ~/.ssh/id_ed25519.pub YOUR_LOGIN@YOUR_SERVER:
```

**2. Run the setup on the server**, with the username you want:

```bash
sudo bash baseline.sh YOUR_USERNAME id_ed25519.pub
```

It asks you to choose a password if that user has none. The password is only for `sudo`, because password logins are turned off.

**3. Keep that window open and test the login from a second one:**

```bash
ssh YOUR_USERNAME@YOUR_SERVER
```

**4. Check the result on the server:**

```bash
sudo bash check.sh YOUR_USERNAME
```

You get PASS or FAIL for nine things, such as whether password logins are refused and whether the firewall is on.

The firewall blocks everything coming in except SSH. If the server runs a website, open its ports too, for example `sudo ufw allow 443/tcp`.

## How it avoids locking you out

- It checks your key before it changes anything, and stops if the key is missing, broken or a private key.
- It allows the port SSH really uses before it turns the firewall on.
- It asks SSH to test the new settings, and removes them if SSH rejects them.
- It turns the new SSH settings on last, and leaves open sessions open.

You can run it again safely. A second run changes nothing.

## Tested on

Ubuntu 24.04, on a new virtual machine, on 24 December 2026. Other versions are untested.

## What comes next

- 1 January 2027: full test results, what broke along the way, and the first release
