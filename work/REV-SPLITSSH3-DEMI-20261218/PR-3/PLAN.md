# Plan: QubesOS/qubes-app-linux-split-ssh#3, revision after "I would switch to Python for this"

## Problem

In a Fedora vault the split-ssh agent service loads keys without the limits in their `.ssh-add-option` files, because the shell's `-r` test runs as `init_t` and fails. Our pushed revision keeps shell (`[ -L ] || [ -e ]`, then `cat` under `set -e`); DemiMarie asked that an existing but unreadable file be an error, "extremely easy in Python", and on 18 Dec: "I would switch to Python for this."

## Facts

- Fedora 44 policy (container query): a `lib_t` script started by systemd stays `init_t`, which may not read `ssh_home_t`; `runuser`, `ssh-add`, `python3` are `bin_t`, and `init_t` running them becomes `unconfined_service_t`, which may read `ssh_home_t` and stays itself when it runs a `lib_t` file. That is how the service's `ssh-add` reads the keys today.
- `/usr/libexec/split-ssh/` would get `bin_t`, but the Ansible collection's verify test checks `/usr/lib/split-ssh/start-agent` and `start-forwarder`.
- Two loops today: `start-agent` (root, ignores ssh-add failures, no "no keys" check) and `split-ssh load_from_dir()` (the user, stops at the first failing ssh-add, errors on a missing directory and on no keys).
- Her comments are about the option-file handling and the key loading, not the whole CLI.

## Options for the code

A. One Python program `src/load-keys <keydir>` replaces both loops. `start-agent` runs it as the vault user through `runuser` with `SSH_AUTH_SOCK` in the environment (the repository's idiom for ssh-agent, ssh-add and socat); `split-ssh` calls it directly. Semantics: a key's option file is read whenever the path exists (`lexists`, so a dangling link counts); a read error prints `<file>: <reason>`, skips that key, and the program exits 1 after loading the others; a failing ssh-add also sets exit 1 and continues; no keys found exits 1. Service: `|| true` as before (the agent keeps the keys that loaded; errors in the journal). CLI: exit 1 propagates. Packaging: Makefile, spec (`%files`, `Requires: python3`), debian (install list, `Depends: python3`), PKGBUILD (`python`). Diff: about 35 lines of Python, two loops removed, 6 packaging lines.
B. Rewrite `start-agent` itself in Python at the same path: still `lib_t`, so every option-file read is denied on Fedora; fails closed but the feature stops working there unless the path moves or a policy module is added. Two changes in one.
C. Rewrite the whole `split-ssh` CLI in Python and have `start-agent` call `split-ssh add` as the user: no new file, but rewrites `enroll` (another contributor's code) and the whole CLI for a bug in one loop.
D. Keep the pushed shell revision and only reply: ignores her stated preference.

Preferred: A. Evidence: her two comments on #3; the repository already runs what touches the user's keys as the user through `runuser` (`start-agent` lines 28 and 48, `start-forwarder` line 32); one check shared by every entry point (repository guide section 7; code skill C3.7); integration tests in `TC_00_Direct` (marmarek on #1); the smallest change that answers the request (C1.4).

## Decisions to criticise

1. The service keeps running and skips only the key whose option file can't be read (error in the journal, exit status ignored as for a failing ssh-add), instead of the pushed revision's unit failure that restarts every 5 s with no keys. Per-key limits are independent; a passphrase-protected key already fails to load in the service without stopping it; a restart loop blocks every key of that agent.
2. A key file that exists but can't be read is reported the same way, instead of being skipped silently as `grep -q` did.
3. One semantics for both callers: the CLI keeps going after a failing key and exits 1 at the end, where today it stops at the first.
4. `Fixes QubesOS/qubes-issues#11396` instead of `Related to`: the symptom is fixed, and the `lib_t` label of `start-agent` no longer decides what the service reads. The reply asks whether she still wants the helpers moved to `/usr/libexec`.
5. The rest of the CLI (`list`, `add <args>`, `enroll`) stays shell; the reply asks whether she wants it in Python too.
6. Tests: test_080 (`-c` applied by the service) and test_090 (reload fails on mode 000 and a dangling link, names the file) as pushed; test_100 becomes: the service reports the file in its journal, skips that key and still loads a second key without options.

## Commits

1. `Read .ssh-add-option whenever it exists`: `src/load-keys`, `start-agent`, `split-ssh`, Makefile, spec, debian, PKGBUILD; body explains the Fedora cause and the semantics; `Fixes QubesOS/qubes-issues#11396`.
2. `tests: cover unreadable .ssh-add-option files`: three tests and `wait_for()` in `TC_00_Direct`.

## Proof

Bare-metal Qubes OS 4.3.2, packages built from each commit with the repository's spec and debian files, Fedora 44 (enforcing) and Debian 13 template clones. Scenario from a client qube before (shipped 1.1.0) and after: a `-c` key signs without a confirmation request on Fedora before, asks after (an askpass logger set on the vault's unit as a lab instrument; without it the agent refuses, as test_080 shows); unreadable option file: reload exits 1 naming the file, the service logs it and the key is absent; regression: plain key, `-t` lifetime, vault boot autostart, `split-ssh add` and `reload`, `ps -Z` of the loader and `ausearch` for denials. Repository tests with qubesd stopped under the host lock, admin socket in a private directory: shipped package with the new tests (fail), branch (pass), fix commit alone (8 pass).

## Text

Body by prose_writer.py: security grounds, what changed and why, bold Testing and verification fold, decisive-line folds, `Fixes`, disclosure. Reply: what moved to Python, how an unreadable file fails now, what was tested, the two questions.
