# QubesOS/qubes-app-linux-split-ssh#3: decision

Decision: **rewrite**. The fix becomes smaller (one changed condition in each of the two scripts that read the option file) and gets the tests it never had. Code and tests by Claude Fable 5.2 (commit `28bf64a`, 15 Dec 09:51 UTC). After the writer gate moved the lane to Claude Opus 5.5 (10:12 UTC), Opus revised the commit message (commit `6057992`, same tree `da5be9bc`), then test_090's setup and last check in answer to council round 2 (commit `fd31f51`, tree `419b1be7`), then the commit message once more (commit `f9f8bc95`, same tree `419b1be7`).

## What was read

- The PR as it is: open, one commit `b17a6d9a2db27edecdd5b4801ae63ccee47fce07` on `main` `b7082e9c22cffe763833c6125bdcd1c89332e749`, `src/start-agent` +3 -4, no test. Snapshot of 21:26 UTC on 14 Dec 2026, and the live comment list at 21:52 UTC (`live/pr3_comments.json`): one comment, no review.
- DemiMarie on the PR, 17:23 UTC: "Can you treat “file exists but cannot be read” as an error?  That’s extremely easy in Python." (https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3#issuecomment-7707738891)
- DemiMarie on the issue, 17:24 UTC: "I think this is both an SELinux labeling but and an error-handling bug." (https://github.com/QubesOS/qubes-issues/issues/11396#issuecomment-7707753660)
- Every shipped file of the repository on `main`, the tests, the packaging, and the repository's guide.

## Why the code on the PR can't stay

1. It does the opposite of what the maintainer asked. The head reads the file with `opts=$(cat -- "${key}.ssh-add-option" 2>/dev/null || true)`. Any failure to read the file is hidden, and the key is loaded without its options. On `main` an unreadable file was skipped silently by the `[ -r ]` test; on the head a directory or an I/O error is skipped too (`sem.txt`, rows `prhead`).
2. It has no test. The repository's reviewers ask for an integration test for behaviour users depend on (marmarek on https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/1: "Preferably integration tests to be included in openQA runs"), and the 14 Dec rules require one that fails without the fix.
3. It explains SELinux in a code comment and leans on which process is denied. A smaller change needs neither.
4. `split-ssh add` and `split-ssh reload` read the same file with the same `[ -r ]` block (`src/split-ssh`, `load_from_dir()`), so they skip an unreadable option file as well. The head leaves that untouched.

## Owner note (code skill C1.2)

- Owner: the loop that loads the keys of one agent. It exists twice: in `src/start-agent` (service start, as root) and in `load_from_dir()` of `src/split-ssh` (`add` and `reload`, as the user). Each one reads `<key>.ssh-add-option` and hands its content to `ssh-add`. The file is the user's own, inside the vault; no data from another qube is involved.
- Existing helper or idiom: the repository has no shared file for the two scripts (they also repeat the agent-name check). Its idiom for a file that must be readable is a test followed by an unguarded `cat` under `set -e`: `VAULT=$(cat "$VAULT_FILE")` in `src/start-forwarder`. Fixture: `TC_00_Direct` in `tests/splitssh/tests.py`, with the vault, client, key and running agent from `SplitSSHBase.setUp()` and the helpers `ssh_add()` and `wait_for_socket()`.
- Sibling entry points: `load_from_dir()` has the identical block. `qubes.SshAgent` and `start-forwarder` don't read option files.
- Places this patch will change: the test before `cat` in `src/start-agent`, the same test in `src/split-ssh`, and two tests in `TC_00_Direct`.

Duplication count (C3.7): `[ -r "${key}.ssh-add-option" ]` is in 2 places on the base and 0 on the new head; `[ -L "${key}.ssh-add-option" ] || [ -e "${key}.ssh-add-option" ]` is in 0 places on the base and 2 on the new head, one per existing loop. No place is added.

## The rewrite

`[ -r "${key}.ssh-add-option" ]` becomes `[ -L "${key}.ssh-add-option" ] || [ -e "${key}.ssh-add-option" ]` in both loops; the `cat` that follows stays as it is on `main`. The `-L` was added after council round 1 (GPT and Gemini, blocking): `-e` follows a link, and `init_t` may not read `ssh_home_t` links, so a linked option file would still be skipped by the Fedora service, and a dangling link everywhere. The proof run reproduces that on a build of plain `-e` (branch `exp-eonly`, never submitted).

- A missing file still means no options.
- A file that exists is read by `cat`. If `cat` fails, the assignment fails and `set -e` ends the script with status 1 and the message from `cat`. Checked in dash and in bash's POSIX mode (`sem.txt`).
- On Fedora the script's own test no longer decides. `init_t` may `getattr` every file type but may not read `ssh_home_t` files (`sepol-f44.txt`: `allow init_t file_type:file { getattr relabelfrom relabelto }`), so `-e` is true where `-r` was false, and `cat` runs as `unconfined_service_t` (`type_transition init_t bin_t:process unconfined_service_t`).

Tests, both in `TC_00_Direct`:

- The agent service applies the option file: with `-c` in the key's option file and the service restarted, the agent lists the key and refuses to sign with it. On `main` this fails on a Fedora template and passes on Debian.
- An unreadable option file is an error: with the file at mode 000, and then as a dangling link, `split-ssh reload` fails, names the file on stderr, and leaves the agent empty. On `main` this fails on every template.

Observed on the shipped 1.1.0 packages (lab run of 15 Dec, `tests-*-1-stock.log`): on Fedora 44 the 8 existing tests pass and both new tests fail ("the agent signed without confirmation", "reload ignored the file: install -m 000 /dev/null"); on Debian 13 test_080 passes and test_090 fails. The built package and the reverted arm follow in the same run.

No third test covers the service with a file it can't read. Two such cases fail on `main`: a dangling link (the key is loaded without its options) and a valid link on Fedora (the shell may not follow it). Both are shown by hand on the built packages instead: scenario step E2 (dangling link, service restarted) and the key `linked-options` (Fedora, enforcing, on the fix and on the plain `-e` experiment build). So dropping `-L` from `start-agent` alone turns no automated test red; the same expression in `split-ssh` is covered by test_090's second case. Council round 2 weighed this (GPT N6: keep it in the package run; Gemini N2: optional second pass), and the round-2 answers record why the test stays one behaviour.

## What was asked, and what was not (C6.3)

The comment in one sentence: an option file that exists but can't be read should stop the key from being loaded with an error, instead of being skipped.

Asked for:
- An existing but unreadable `.ssh-add-option` file is an error.

Not asked for, and not in the revision:
- A rewrite in Python. The scripts are POSIX `sh` (guide, section 2), and `-e` with `set -e` gives the same result.
- The SELinux labelling. She names it as a second bug on the issue and doesn't ask for it in the PR. See below.
- Any change to `ssh-add ... 2>/dev/null || true` in `start-agent`, to the restart policy of the unit, or to how a `-c` key behaves without an askpass program.

## The labelling part

The helpers are installed in `/usr/lib/split-ssh/` and get `lib_t`. The policy has no transition for `lib_t`, so systemd runs them as `init_t`. Three ways to fix that were looked at:

- Install them under `/usr/lib/qubes/`, which `qubes-core-agent-selinux` already labels `bin_t` (`selinux/qubes-misc.fc`: `/usr/lib/qubes(/.*)?`). This moves two files and changes the units, the Makefile, the spec and the Debian file list. The test playbook of qubes-ansible-collections checks the old paths (`tests/verify-split-ssh.yml`, lines 15, 78 and 123).
- Add a file context for `/usr/lib/split-ssh` to the policy in qubes-core-agent-linux. That is another repository.
- `SELinuxContext=` in the unit. It can't work as long as the script is `lib_t`: `unconfined_service_t` has no `entrypoint` permission on `lib_t` files (`sepol-f44.txt`). The PR body's sentence that this "would also work" is wrong and must not be repeated.

- Found later (reply council, Gemini 4 Carbon; checked in a Fedora 44 container, `labels-f44.txt`): install them under `/usr/libexec/split-ssh/`. Fedora's base policy labels everything under `/usr/libexec` `bin_t`, with no dependency on qubes-core-agent-selinux and no change in another repository; `/usr/lib/qubes/` is `bin_t` only through qubes-core-agent-selinux, which qubes-split-ssh doesn't require. Moving still changes the paths the Ansible collection's tests check.

Which of these the maintainers want is their choice, and the move touches the Ansible collection. It is also a second logical change (C1.6). With `-L` and `-e` the service reads the option file without it. The labelling also makes `[ -f "$key" ]` false for a private key that is itself a link, so such a key isn't loaded at all; that fails closed and is part of the labelling bug, recorded as a tracker note. So it stays out of this revision, and the reply asks DemiMarie one direct question about it.

## Kind and priority

`[sec:mid]`, as confirmed by the cross-family check SEC-KIND-XFAM (`JUDGE-QUEUE/items/SEC-KIND-XFAM-QubesOS-qubes-app-linux-split-ssh-3.json`). The grounds: a compromised client qube that the policy allows to use the agent can sign with keys in the vault without the limits the user set for them (`-c`, `-h`, `-t`). The boundary is the per-key limit enforced by the vault's agent. The precondition is an opt-in setup: qubes-split-ssh with option files in a Fedora-based vault. Shown on Qubes OS 4.3.2 with qubes-split-ssh 1.1.0: after a vault boot the client signed with all three restricted keys. The PR title still carries `[bug:mid]`; the retitle is held in the queue until the proof page no longer says "Not a qube-isolation break". The proof page of this revision doesn't say that.

## Size

`git diff --shortstat` against `main`:

- PR head `b17a6d9`: `1 file changed, 3 insertions(+), 4 deletions(-)`
- Revision `6057992` (tree `da5be9bc`), the round-2 artifact: `3 files changed, 51 insertions(+), 2 deletions(-)`; non-test part `2 files changed, 2 insertions(+), 2 deletions(-)`, tests 49 added lines.
- Revision `f9f8bc95` (tree `419b1be7`), after round 2: the same `3 files changed, 51 insertions(+), 2 deletions(-)` (test_090 changed in place).

The maintainer's comment is about behaviour, not about size, so the tests may add lines. The non-test part must not grow.
