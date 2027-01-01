# Contributing

Open an issue first if you want to add something new, so we can agree on it before you write code. For a small fix, go straight to a pull request.

Before you send a change:

1. Test on a throwaway server, never one you need. The script changes SSH and firewall settings.
2. Run `baseline.sh` twice. Both runs should finish without errors.
3. Run `check.sh`. Every check should pass.
4. Say in the pull request which Linux version you tested on.

If you report a bug, include the Linux version and the output. Remove usernames, addresses and keys first.
