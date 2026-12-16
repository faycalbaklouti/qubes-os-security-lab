# Plan: revision of QubesOS/qubes-app-linux-split-ssh#3 (code and text)

## Problem

In a Fedora-based vault the split-ssh agent service loads every key without the limits in its `.ssh-add-option` file (`-c`, `-h`, `-t`), so a client qube allowed to use the agent signs with those keys freely. The open PR hides every read error; DemiMarie asked on the PR that a file which exists but can't be read be an error instead.

## Facts

- Two loops read the option file with `if [ -r FILE ]; then opts=$(cat -- FILE); fi` under `set -eu`: `src/start-agent` (service, root, `init_t` on Fedora because the script is `lib_t`) and `load_from_dir()` in `src/split-ssh` (CLI, the user).
- Fedora 44 policy: `init_t` may stat `ssh_home_t` files and links but not read or follow them; `cat` runs as `unconfined_service_t` and may read them.
- dash 0.5.12 as a normal user (NOTES.md table): with `-r`, a mode-000 file or a dangling link is skipped and the key loads without options; with `[ -L FILE ] || [ -e FILE ]`, `cat` fails and `set -e` stops the script.

## Options for the code

A. `-r` to `-e` in `start-agent` only: fixes the report, leaves the CLI skipping unreadable files.
B. `-r` to `[ -L FILE ] || [ -e FILE ]` in both loops: one rule for both entry points; every existing entry is read, every read failure stops the script. Two changed lines.
C. B plus moving the helpers to a `bin_t` path (`/usr/libexec/split-ssh`): removes the cause of the denial, but moves files, changes units, spec, Debian list and the Ansible collection's path checks. A second logical change whose design is the maintainers' call.
D. Keep the head's `cat ... || true` and add an existence check with its own error message: more code for the same result.

Preferred: B. Evidence: the request itself (PR #3 comment); the repository's idiom of an unguarded `cat` under `set -e` (`src/start-forwarder`); one check shared by every entry point and no change beyond the issue (repository guide section 7); "this literally has a one-line fix" (qubes-desktop-linux-manager#362).

## Commits and tests

1. Fix commit: the two changed lines, message explains `-L`, `-e` and the SELinux cause; no code comment (qubes-app-u2f#42 style). Ends `Fixes QubesOS/qubes-issues#11396`.
2. Tests commit (`tests: ...`), both tests need the fix, in `TC_00_Direct` with the fixture's key and helpers:
   - test_080: `-c` in `id_test.ssh-add-option`, restart the service, wait (bounded, like `wait_for_socket`) until the vault agent lists the key, then `ssh-add -T id_test.pub` in the vault must be refused (the service's agent has no askpass, so a `-c` key is refused). Fails on `main` on Fedora enforcing, passes on Debian.
   - test_090: mode-000 option file, then a dangling link; `split-ssh reload` must fail, name the file on stderr, and leave the key out of the agent. Fails on `main` everywhere.
3. Runs: `qubes.tests.run` in a private test dom0, Fedora 44 (enforcing) and Debian 13: the shipped 1.1.0, the fix commit's build (existing 8 tests), the tests commit's build (10 tests), 1.1.0 again with the new tests. The user scenario after a vault boot was shown by the w2 run on the same script lines (tree-identical scripts); reused, not redone.

## Options for the text

- Body: symptom, security grounds, cause and fix, the behaviour change (service fails and restarts every 5 s until fixed), the labelling left out; bold Testing and verification fold with 3-5 sentences and the decisive lines; `Fixes`, then the one-sentence disclosure. Written by prose_writer.py from FACTS.md.
- Alternative: `Related to` instead of `Fixes`, because the labelling half stays open. I prefer `Fixes`: the symptom the issue reports is fixed, and the labelling is a cleanup for the maintainers to decide (asked in the reply).
- Title: `Read .ssh-add-option whenever it exists [sec:mid]` (the fix commit subject plus the confirmed tag).
- Reply to DemiMarie: one or two sentences on what changed, one direct question about the labelling.

## Decisions I want criticised

1. Including the CLI loop.
2. Hard failure of the whole service instead of skipping only that key.
3. test_080 in the vault instead of through the client.
4. `Fixes` against `Related to`.
5. Reusing the w2 scenario run for the user-visible proof because the script lines are byte-identical, and re-running only the tests.

## Choice (after round 1, GPT 6.3 Astra)

B in both loops, hard failure through the existing `cat` under `set -eu`, no code comment, labelling left to a direct question in the reply. Two commits: the fix, then `tests:` with three tests (test_080 service applies `-c`, checked in the vault; test_090 CLI fails on a mode-000 file and a dangling link, agent reachable and without the key; test_100 service fails on a dangling link, names it in the journal, and recovers once it is removed). A fresh end-to-end run on the revised build, client view included; w2's run only as support. Body: `Related to QubesOS/qubes-issues#11396`, bold Testing fold plus plain trace folds. Answers: council round-1/RESPONSES.md.
