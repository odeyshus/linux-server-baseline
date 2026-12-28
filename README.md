# Linux server baseline

One script that takes a fresh Ubuntu server and sets up a sudo user, key-only logins, a firewall and automatic updates.

## The problem

A new server is often reachable before anyone has secured it. Setting it up by hand means several small steps, and a mistake in the SSH or firewall step can lock you out.

## Quick start

You need a fresh Ubuntu 24.04 server, a login on it that can use sudo, and an SSH key pair on your own computer.

1. Copy both scripts and your **public** key (the `.pub` file) to the server:

   ```bash
   scp baseline.sh check.sh YOUR_KEY.pub ubuntu@SERVER_ADDRESS:
   ```

2. Log in to the server and run the script:

   ```bash
   sudo bash baseline.sh YOUR_USERNAME YOUR_KEY.pub
   ```

3. If the script says your new user has no password, set one. You need it for sudo, and SSH will not accept it:

   ```bash
   sudo passwd YOUR_USERNAME
   ```

4. Run the checks:

   ```bash
   sudo bash check.sh YOUR_USERNAME
   ```

5. Keep that window open. In a second one, log in as the new user with `ssh YOUR_USERNAME@SERVER_ADDRESS`. Close the first window only when that works.

## What comes next

- 1 January 2027: test results, what broke along the way, and the first release
