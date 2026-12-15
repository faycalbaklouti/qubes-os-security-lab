# Plan: revision of QubesOS/qubes-app-linux-split-ssh#3

## Problem

A client qube that the policy lets use a vault's agent can sign with keys the user limited with `-c`, `-h` or `-t`, when the vault is Fedora-based: the agent service loads those keys without their option files. The open PR lets `cat` read the file and hides every failure; DemiMarie asked on the PR that a file which exists but can't be read be an error instead, and on the issue she called it "both an SELinux labeling bug and an error-handling bug" (https://github.com/QubesOS/qubes-issues/issues/11396#issuecomment-7707753660).

## Facts the options rest on

- Two loops read the option file with the same block, `[ -r FILE ]` then `opts=$(cat -- FILE)`: `src/start-agent` (service, root) and `load_from_dir()` in `src/split-ssh` (`add`, `reload` and `enroll`, as the user). Both scripts run under `set -eu`.
- `start-agent` is installed as `/usr/lib/split-ssh/start-agent`, label `lib_t`, so systemd runs it as `init_t`. Fedora 44 policy (`sepol-f44.txt`): `init_t` may `getattr` every file type, regular files and links, and list every directory, but may not read `ssh_home_t` files and may not read (follow) `ssh_home_t` links. The commands it starts from `bin_t` run as `unconfined_service_t`, which may read them.
- With `-e` in place of `-r`, an unreadable regular file makes `cat` fail and the script exit 1, in dash and bash (`sem.txt`). A missing file still means no options. `-e` follows links, so a link the shell can't follow (dangling, or one `init_t` may not read) counts as missing; `-L` uses `lstat` and needs only `getattr`.
- The same `init_t` limit makes `[ -f "$key" ]` skip a private key that is itself a link: that key is not loaded at all. This is the labelling bug, not this PR's.

## Options

A. `-r` becomes `-e` in `start-agent` only. Fixes the reported symptom; `split-ssh add` and `reload` keep skipping an unreadable file.

B. `-r` becomes `-e` in both loops. The CLI behaves like the service. A linked option file is still skipped by the Fedora service, and a dangling link everywhere.

B'. B with `[ -L FILE ] || [ -e FILE ]`: every directory entry with the option file's name is read by `cat`, and every failure to read it is an error.

C. B' plus the labelling fix: install the two helpers where they get `bin_t` (for example `/usr/lib/qubes/`, labelled by `qubes-core-agent-selinux`, not a dependency of the package today), or add a file context for `/usr/lib/split-ssh` in qubes-core-agent-linux. More files, other repositories, and the Ansible collection's tests check the current paths.

D. Keep the head's unconditional `cat` and add an existence check with its own error message. More code than B' for the same behaviour.

## Trade-offs

- A against B': A is the smallest diff, but leaves two loops with different rules for one file.
- B against B': one more test per loop; without it the reported bug stays for linked option files (to be reproduced on the built package, Fedora enforcing).
- B' against C: C removes the cause of the denials, but it is a second logical change whose design is the maintainers' call and reaches into other repositories. With B' the Fedora 44 policy lets the service's shell stat regular option files and links, and `cat` reads them.
- B' against D: `cat` already prints the file name and the reason, and `set -e` already ends the script, as `main` does today for a directory (`sem.txt`).

## What the maintainers would prefer, with evidence

- The request itself: "Can you treat “file exists but cannot be read” as an error?" (https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3#issuecomment-7707738891).
- The repository's idiom for a file that must be readable is an unguarded `cat` under `set -e`: `VAULT=$(cat "$VAULT_FILE")` in `src/start-forwarder`.
- One rule for every entry point and no behaviour change beyond the issue (guide, section 7); inconsistent option handling was rejected in https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/29.
- The explanation in the commit message, not a code comment (https://github.com/QubesOS/qubes-app-u2f/pull/42); "this literally has a one-line fix" (https://github.com/QubesOS/qubes-desktop-linux-manager/pull/362).
- Integration tests in openQA for what users depend on (https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/1).

## Tests and checks

In `TC_00_Direct`, with the existing fixture and helpers:

1. `test_080_agent_applies_add_options`: `-c` in the key's option file, the service restarted, a bounded wait until the client's forwarder lists the key (`ssh-add -L`, the public key `test_030_forwarded_sign` signs with), then `ssh-add -T` must fail with "agent refused operation". test_030 is the positive control on the same key and path. I expect it to fail on `main` in an enforcing Fedora template and to pass on Debian.
2. `test_090_cli_reload_fails_on_unreadable_options`: as the vault user, an option file at mode 000 and then a dangling link; `split-ssh reload work` must exit non-zero, name the file on stderr, and leave the key out of the agent. I expect it to fail on `main` everywhere and on B in the link case.

Runs: the real runner in a private test dom0 (`python3 -m qubes.tests.run`, qubesd stopped), Fedora 44 (enforcing) and Debian 13 templates kept apart, with the shipped 1.1.0, the built package, and 1.1.0 again; the full suite on the first two. A build of B on the same commit as an experiment arm. Then the user scenario by hand: a vault with five keys (three option files, one linked, one key without) and the Ansible boot hook, seen from a client after a vault boot; the CLI with a mode 000 option file; the service with a dangling link, then its recovery once the file is fixed.

Must keep working: a key without an option file loads at boot and signs; `split-ssh reload` still applies the options; `split-ssh add` without arguments scans the directory; a vault restart; the existing eight tests on both templates; a Debian vault behaves as before for readable files. Lint: `shellcheck -x src/* qubes-rpc/qubes.SshAgent` on `main` and the branch (no new findings), `black -l80 --check tests/splitssh`.

## Decisions I want criticised

1. Including the CLI loop when the issue is about the service.
2. A hard failure: the script exits, and the unit's existing `Restart=on-failure` retries every 5 s until the file is fixed. The alternative is to skip only that key with a message.
3. The service's own error path is checked by hand, not by a third test: test_090 runs the same two lines in the CLI.
4. Leaving the labelling out and asking about it.
5. No code comment; the commit message explains why `-e` and `-L`.

## Choice (after round 1)

B', as all three critics chose: `[ -L FILE ] || [ -e FILE ]` before the existing `cat` in both loops, hard failure under `set -eu`, no code comment, labelling left to a direct question for DemiMarie in the reply, and `Fixes QubesOS/qubes-issues#11396` kept because the reported symptom is fixed. One commit, subject `Read .ssh-add-option whenever the file exists`, title `[sec:mid]` as SEC-KIND-XFAM confirmed. Answers to every point: `round-1/RESPONSES.md` of the council item.
