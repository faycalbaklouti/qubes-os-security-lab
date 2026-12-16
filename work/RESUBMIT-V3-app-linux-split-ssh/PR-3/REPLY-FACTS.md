# Reply facts: QubesOS/qubes-app-linux-split-ssh#3, answer to DemiMarie

Where it goes: a top-level comment on the PR, posted together with the revision (her comment was a top-level PR comment, not a review thread).

Her request (2026-12-14, top-level comment): "Can you treat “file exists but cannot be read” as an error?  That’s extremely easy in Python."

What changed (answer first, one or two sentences):
- Yes. Both shell scripts that read the option file (the agent service's start script and `split-ssh add`/`reload`) now only check that the file exists and let `cat` read it. If the file exists but can't be read, `cat` prints the file name and the reason, and the script stops before loading that key.
- For the agent service this means the service fails, and its unit restarts it every 5 seconds until the file is fixed. `split-ssh add` and `reload` exit with an error.
- Both scripts are shell, so the check is there; nothing moved to Python.
- A separate commit adds three integration tests for it.

What is not done, with the reason, as one direct question:
- The SELinux labelling stays as it is. The start script is installed in `/usr/lib/split-ssh/`, gets `lib_t`, and systemd runs it as `init_t`, which can't read files in `~/.ssh`. That's why the old `-r` test failed on Fedora. The question to her: should the script move to `/usr/libexec/split-ssh/` (labelled `bin_t`, so systemd would run it as `unconfined_service_t`), or should the policy get a file context for the current path? Either is a separate change.

Keep out: test results (they're in the PR body), the PR's history, earlier versions, lab details.

Disclosure, last line: `Written with AI assistance: <what the AI did>.` (added by the lane after the cut round).
