# Shape review context: QubesOS/qubes-app-linux-split-ssh#3, final tree 953d3d79570b72facc1e8a6007bca98e669c38b9

Base: upstream main b7082e9c22cf (1.1.0). Series: 9219516 "Read .ssh-add-option whenever it exists" (tree 27c0d8158a21) and 04f49c6 "tests: cover unreadable .ssh-add-option files" (tree 953d3d79570b). Author of the code: Claude Fable 5.1 (refusal fallback for Claude Opus 5.5). Rounds so far: 1 plan, 2 patch, 3 shape (all GPT 6.3 Astra; answers in round-1/, round-2/ and round-3/RESPONSES.md). This is the shape round on the exact tree after round 3's one blocking point was fixed: the reviewer may only remove.

## Change since round 3 (tree 4f35db1bff0e)

Round 3 found that test_090 created its third case (`printf -- '-c\0\n' > <option file>`) while the second case had left a dangling link at that path, so the shell followed the link and the setup failed for an unprivileged user before `reload` ran (reproduced: 0, 0, 1 "Permission denied"). The three cases are now ordered so that each command replaces the file the one before it left (printf, then `install -m 000 /dev/null`, then `ln -sf /nonexistent`; replayed as an unprivileged user: 0, 0, 0), with a one-line comment on why the order matters. Nothing else changed: patch 1 is byte-identical to round 3's, patch 2 differs only by that reorder and comment (+1 line).

## What was asked

DemiMarie on the PR: "Can you treat “file exists but cannot be read” as an error? That’s extremely easy in Python." and "I would switch to Python for this." Her comment on the issue: "both an SELinux labeling bug and an error-handling bug." Not asked: moving the helpers to /usr/libexec, a policy module, a rewrite of the rest of the CLI (list, add <args>, enroll).

## Owner note (C1.2)

1. Owner of the state: the loop that loads one agent's keys from ~/.ssh/identities.d/<agent>/ and gives ssh-add each key's option file. On main it exists twice: src/start-agent (service, root, init_t on Fedora, per-key || true, stderr dropped) and load_from_dir() in src/split-ssh (the user, stops at the first failing ssh-add, errors on a missing directory and on no keys).
2. Existing idiom reused: runuser -u "$USER" -- for everything that touches the user's keys (start-agent: ssh-agent, ssh-add; start-forwarder: socat); the CLI's -- guard before the key path; errors to stderr with exit 1; the CLI's own "no key directory" check stays in shell.
3. Siblings: qubes.SshAgent and start-forwarder read no option files.
4. Places changed: new src/load-keys (Python); start-agent's loop becomes one runuser call; load_from_dir()'s loop becomes one call; Makefile install line; rpm spec (%files, Requires python3); debian install list and control (python3); PKGBUILD (python). Tests in their own commit.

## Duplication (C3.7)

- "read the option file and call ssh-add": 2 places on base, 1 on head.
- agent-name allow-list: 3 places on base (qubes.SshAgent, split-ssh, start-agent), 3 on head (untouched; load-keys takes a directory path from a caller that already checked the name).
- poll loop in tests: 1 on base (wait_for_socket), 1 on head (wait_for, called by wait_for_socket and the new waits).

## Size (C3.1)

git diff --shortstat main: 9 files, +172 -39; non-test lines 108 (+73 -35): load-keys 61, start-agent -14, split-ssh -18, packaging +7. Over the 30-line budget because the maintainer asked for Python and the two shell loops are folded into one program; the shell that remains in both scripts is the call.

## Semantics (harness as user nobody against a real ssh-agent, 15 cases; and the bare-metal runs)

Missing option file: no options. Mode 000, dangling link, directory, NUL byte: "<file>: <reason>", that key not loaded; default mode exits 1 there (CLI), --ignore-errors reports and loads the rest, exit 0 (service). Link to a readable file: options applied. Unreadable or non-key candidates, hidden files, .pub and option files: skipped. Empty or missing directory: "no keys found", exit 1 (0 with --ignore-errors). A key named -dash loads (--). Shipped 1.1.0 on Qubes OS 4.3.2 bare metal: the three new tests fail on Fedora 44 enforcing (test_080 "the agent signed without confirmation") and test_090/test_100 fail on Debian 13. With the fix commit installed, Fedora 44 enforcing after a vault boot: 0 AVC denials, the agent refuses to sign with the -c, -h and linked-option keys and signs with the plain and -t keys, load-keys runs as unconfined_service_t through runuser (a lib_t probe reading an option file fails as init_t and succeeds through runuser); Debian 13: the same refusals. Repository tests on the bare-metal host: fix commit alone, Fedora 44, 8 tests OK; the branch (this tree's test file), Fedora 44 `Ran 11 tests in 232.057s` OK and Debian 13 `Ran 11 tests in 189.803s` OK, test_090 included with its three cases in the new order; the three new tests on the shipped package again: 3 failures (test_090 now fails at its first case, "reload ignored: printf -- '-c\0\n' >").

## Lint on the final tree

black -l80 clean (load-keys, tests.py); mypy --strict clean; py_compile ok; shellcheck only the pre-existing SC2015 in enroll; pylint only C0114/C0116/C0103 conventions (no pylint in this repository's CI).

## The five questions

1. The smallest change that fixes the symptom, and whether the diff does only that.
2. The owner of the state and every place in the diff that computes, filters or schedules the same thing (file and line).
3. The existing helper, constant or fixture that already does part of it, and what was searched.
4. The hunks, branches and tests to delete.
5. Changes beyond the bug.
Verdict: ship or shrink.
