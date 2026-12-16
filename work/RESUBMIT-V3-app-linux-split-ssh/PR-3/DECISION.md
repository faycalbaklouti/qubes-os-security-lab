# QubesOS/qubes-app-linux-split-ssh#3: decision

Decision: **rewrite**, written in this lane by Claude Opus 5.5.

## Why the code on the PR can't stay

1. It does the opposite of what DemiMarie asked on the PR. The head reads the option file with `opts=$(cat -- FILE 2>/dev/null || true)`, so any read failure is hidden and the key is loaded without its options.
2. It changes only `src/start-agent`. `load_from_dir()` in `src/split-ssh` (`split-ssh add`, `reload`, `enroll`) has the same `[ -r FILE ]` block and skips an unreadable option file silently too (NOTES.md, shell table).
3. It has no test. The repository's reviewers asked for integration tests in `TC_00_Direct` for behaviour users depend on (marmarek on QubesOS/qubes-app-linux-split-ssh#1).
4. It explains SELinux in a code comment.

## Why the w2 rework isn't reused as is

Lane RESUBMIT-CODE-app-linux-split-ssh-w2 reworked the PR on 15 Dec (commit 527089fb, tree d63c4ac4) along the same lines. It ran on the host behind `aws4`, which no longer answers, and its transcript is not on aws2. Its code therefore counts as unverified. This lane keeps its behaviour and the reasoning recorded in its DECISION.md and proof (both read), and writes every changed line again. What differs:

- The tests go into their own commit, after the fix (15 Dec rule): all three need the fix.
- test_080 checks the restarted agent in the vault, on the vault's own key and public key file, instead of through the client's forwarder. The client path is already covered by test_030 on the same key; the bug is in what the vault's agent holds.
- test_090 checks that the agent is reachable and empty (`ssh-add -l` exit 1, not 2) and that the fixture key is absent, instead of matching ssh-add's message.
- test_100 is new (council round 1, GPT 6.3 Astra, blocking 2; tightened in round 2): with a dangling option link the service must fail on that file (its name in the unit's journal and `NRestarts` above 0, set only when systemd restarts the unit after a failure), then load the key again once the link is removed (the unit's own restart). What a client sees during the failure is shown in the lab scenario, not asserted by the test.
- The poll loop of `wait_for_socket()` moves into `wait_for()`, which the new waits reuse, instead of three copies of the loop (C3.7: poll loop 1 place on base, 1 on head).

## Owner note (C1.2)

- Owner: the loop that loads the keys of one agent from `~/.ssh/identities.d/<agent>/` and hands each key's option file to `ssh-add`. It exists twice: `src/start-agent` (the service, root, `init_t` on Fedora) and `load_from_dir()` in `src/split-ssh` (as the user). The option file is the user's own file in the vault.
- Existing idiom: an unguarded `cat` under `set -eu` for a file that must be readable (`VAULT=$(cat "$VAULT_FILE")` in `src/start-forwarder`). Both loops already run under `set -eu` and already use `opts=$(cat -- FILE)`; only the test in front of it changes. The two scripts share no file (they also each repeat the agent-name check), so there is no helper to put this in.
- Siblings: `qubes.SshAgent` and `start-forwarder` don't read option files.
- Places this patch will change: the `if` test in `src/start-agent`, the same `if` test in `src/split-ssh`; in the tests commit three tests in `TC_00_Direct` and three small helpers in `SplitSSHBase` (`wait_for()` taken out of `wait_for_socket()`, `restart_agent()` and `wait_for_key()`, each with two or more callers).

Duplication (C3.7): `[ -r "${key}.ssh-add-option" ]`: 2 places on base, 0 on head. `[ -L "${key}.ssh-add-option" ] || [ -e "${key}.ssh-add-option" ]`: 0 on base, 2 on head, one per existing loop. No new place.

## The change

`[ -r FILE ]` becomes `[ -L FILE ] || [ -e FILE ]` in both loops. A missing file still means no options. Any directory entry with that name is read by `cat`, and if `cat` fails, the assignment fails and `set -e` stops the script with `cat`'s message, before that key is loaded.

Why it also fixes the Fedora service (from the w2 proof's policy dump, `checks/sepol-f44.txt`, selinux-policy-targeted 44.13): `start-agent` is labelled `lib_t`, so systemd runs it as `init_t`; `init_t` may `getattr` every file type but may not read `ssh_home_t` files or follow `ssh_home_t` links; `cat` (`bin_t`) runs as `unconfined_service_t`, which may read them. So `-r` was false, while `-L` and `-e` are true and `cat` succeeds. `-L` is needed because `-e` follows a link: a link the service's shell may not follow, or a dangling one, would otherwise count as missing.

## What was asked, and what was not (C6.3)

Asked: an option file that exists but can't be read is an error.

Not asked, not in the revision: a rewrite in Python (the scripts are POSIX `sh`); the SELinux labelling of the helpers (DemiMarie names it as a second bug on the issue; it moves files and touches the Ansible collection's path checks, so it is a separate change, and the reply asks her which way she wants it); `ssh-add ... 2>/dev/null || true` in `start-agent`; the unit's restart policy; `-c` keys without an askpass program.

## Behaviour change beyond the fix

An unreadable option file now stops the agent service; the unit's existing `Restart=on-failure`, `RestartSec=5` starts it again every 5 seconds, so that agent offers no keys until the file is fixed. This is what was asked for (fail closed instead of loading the key without its limits).

## Kind and priority

`[sec:mid]` (SEC-KIND-XFAM, cross-family, confirmed). Grounds: a compromised client qube that the user's qrexec policy allows to use a vault's agent can sign with keys whose limits (`-c` confirmation, `-h` destination, `-t` lifetime) the user set in option files, because the Fedora vault's agent service loads them without those limits; the boundary is the vault agent's enforcement of the per-key limits, the private key stays in the vault. Precondition: qubes-split-ssh (opt-in) with option files in a Fedora-based vault (SELinux enforcing is Fedora's default). Shown on Qubes OS 4.3.2 with the shipped 1.1.0.

## Size

`git diff --shortstat main`: PR head `1 file changed, 3 insertions(+), 4 deletions(-)`; the revision `3 files changed, 80 insertions(+), 6 deletions(-)`, of which `src/` is `2 files changed, 2 insertions(+), 2 deletions(-)` and the rest tests (58 test code lines by style-check). The maintainer's comment is about behaviour, not size, so the tests may add lines; the non-test part didn't grow beyond the PR head's.
