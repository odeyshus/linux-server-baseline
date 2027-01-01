# Linux server baseline

One script that takes a fresh Ubuntu server and sets up a sudo user, key-only logins, a firewall and automatic updates.

## The problem

A new server is often reachable before anyone has secured it. Setting it up by hand means several small steps, and a mistake in the SSH or firewall step can lock you out. `baseline.sh` does the steps in a safe order, and `check.sh` tells you whether they worked.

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

## Key decisions

- The script checks the username and key file before it changes anything. It stops if you give it a private key by mistake.
- The SSH settings go in `00-baseline.conf`. sshd keeps the first value it reads, so this file has to come before any that the server image brings along.
- The firewall allows the port SSH is using before it is switched on.
- The new user still needs a password for sudo. A stolen SSH key alone does not give root.
- Running the script again is safe. It adds the user, the key and the firewall rule only if they are missing.

## Result

On a clean Ubuntu 24.04 server, the script ran twice with no errors in 2 and 4 seconds, and `check.sh` passed 9 of 9 checks. It had passed 2 of 9 before the first run.

I then put the image's own SSH and firewall settings back and tried real connections from another computer, before and after running the script again:

| Attempt | Before | After |
| --- | --- | --- |
| New user, with the key | Not tried | Accepted |
| `ubuntu` user, with the right password | Accepted | Refused |
| Root, with a key | Accepted | Refused |
| A web server on port 8099, which nobody opened | Answered | Blocked |

## What broke and how I fixed it

| What happened | Why | How I fixed it |
| --- | --- | --- |
| My user had no working SSH key after my first try at adding one. | The server had a file with a wrong name, `authorized_keysSHA256:...`, holding part of a file path. SSH only reads `authorized_keys`. | I copied the `.pub` file to the server and used `install` to put it in place with the right name, owner and permissions. |
| "Password logins are refused" passed before I had changed anything. | The Ubuntu image I used already turns them off, so the test proved nothing. | I turned password logins on first. The server offered `publickey,password` before the script and only `publickey` after it. |
| The same key was in `authorized_keys` twice. | The key file came from Windows, and its line ended in `\r\n`. The script compared whole lines and saw a different key. | The script now ignores `\r` when it compares keys. |
| My first login tests on the clean server all said "refused", even with the right key. | My test script had picked up the wrong address, so it never reached the server. | I fixed the address and made the test stop unless root can log in before the script runs. |

## Known limitations

- I have only tested it on Ubuntu 24.04.
- It leaves other users and their SSH keys alone, including the `ubuntu` user that came with the image.
- SSH stays open to every address, and nothing blocks repeated login attempts.
- Updates install by themselves, but the server does not restart itself when one needs a reboot.

## Contributing

Bug reports and small fixes are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Licence

[MIT](LICENSE)
