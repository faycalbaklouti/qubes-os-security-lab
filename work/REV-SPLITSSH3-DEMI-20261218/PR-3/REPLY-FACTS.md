# Reply facts: QubesOS/qubes-app-linux-split-ssh#3, answer to DemiMarie's "I would switch to Python for this"

Where it goes: one top-level comment on the PR, posted with the revision (her comments are top-level PR comments, not a review thread). Audience: DemiMarie (Qubes developer, wrote the request). A few plain sentences; no recap of the thread, no argument.

Her two requests: 14 Dec "Can you treat “file exists but cannot be read” as an error? That’s extremely easy in Python."; 18 Dec "I would switch to Python for this."

What changed (the answer first):
- The key loading of both scripts is now one Python program, `load-keys`, installed next to the two helper scripts; the agent service and `split-ssh add` and `reload` both call it.
- An option file that exists but can't be read (permission denied, a dangling link, a directory, a NUL byte in it) is an error: the program prints the file and the reason and does not load that key. `split-ssh add` and `reload` stop there and exit non-zero. The service logs it, skips that key and loads the others (the previous revision made the whole service fail and restart every 5 seconds).
- On Fedora the service runs `load-keys` as the vault user through `runuser`, the way it already ran `ssh-add`, so the option files are read in the SELinux domain that already reads the keys. The start script, its path and its label are unchanged, so the question of 16 Dec (move to `/usr/libexec` or a file context) needs no answer for this fix.
- The rest of `split-ssh` (`list`, `add <args>`, `enroll`) stays shell.

What was tested (one or two sentences; details are in the PR body): Qubes OS 4.3.2 on bare metal, a Fedora 44 vault with SELinux enforcing and a Debian 13 vault, packages built from each commit. Shipped 1.1.0 on Fedora: 5 AVC denials at boot and the client signs with every key, the `-c` one without any confirmation request. This branch, after a vault boot: 0 AVC denials, the client is refused for the `-c`, `-h` and linked-option keys and signs with the plain and `-t` keys, and the `-t 60` key is gone after 131 s; with the agent given a lab askpass program the `-c` key asks for confirmation; `split-ssh reload` with a mode-000 option file prints `<file>: Permission denied` and exits 1 with an empty agent; the service restarted with a dangling option link logs `<file>: No such file or directory`, skips that key and loads the other four. Repository tests: the fix commit alone passes the 8 existing tests on Fedora; the branch passes all 11 on Fedora (`Ran 11 tests in 232.057s`, `OK`) and `Ran 11 tests in 189.803s`, `OK` on Debian; the three new tests on the shipped package: Fedora 3 failures, Debian 2 (test_080 passes there, no SELinux), `Ran 3 tests in 135.973s`, `FAILED (failures=3)`.

Open question: none, unless the live run shows one.

Disclosure, last line (comment form): `Written with AI assistance (code and tests by Claude Fable 5.1, this reply by Claude Fable 5.1 from a fact sheet, the plan, the code and the final tree reviewed by GPT 6.3 Astra in four council rounds, the reply cut by GPT 6.3 Astra).` [adjust to the actual models of the rounds that ran]
