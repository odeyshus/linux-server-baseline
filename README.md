# Linux server baseline

One script that takes a fresh Ubuntu server and sets up a sudo user, key-only logins, a firewall and automatic updates.

## The problem

A new server is often reachable before anyone has secured it. Setting it up by hand means several small steps, and a mistake in the SSH or firewall step can lock you out.

## What is here now

`check.sh` looks at a server and tells you which parts are already safe. It changes nothing. Copy it to an Ubuntu server and run it there with a username that exists on it:

```bash
sudo bash check.sh YOUR_USERNAME
```

You get PASS or FAIL for nine things, such as whether password logins are refused and whether the firewall is on.

## What comes next

- 28 December 2026: `baseline.sh`, the script that does the setup
- 1 January 2027: test results, what broke along the way, and the first release
