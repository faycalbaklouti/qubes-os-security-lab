# REV-SPLITSSH3-DEMI-20261218: lane notes

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-18T20:21Z
guide read: qubes-app-linux-split-ssh 2026-12-18T20:21Z (qubes-code-quality/references/repos/qubes-app-linux-split-ssh.md, family apps.md)

## Models (from this session's own run)

- Turn 1 (20:19-20:4x UTC): anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5). Reading, duplicate check, the SELinux policy query, the design reasoning.
- 20:3x UTC: provider fallback to ai-gateway-anthropic/claude-opus-5-5 (same model, other route) for part of turn 1; back to anthropic/claude-opus-5-5 afterwards.
- Turn 2 (from 20:4x UTC, orchestrator check): anthropic/claude-opus-5-5 declined the attempt (usage-policy refusal or provider safety stop; no tool call ran in it); this turn runs on anthropic/claude-fable-5-1 (thinking max). Work from here is Claude Fable 5.1's until the session returns to Opus 5.5.

## State read (snapshot taken 2026-12-18T19:25:42Z, plus the brief)

- PR QubesOS/qubes-app-linux-split-ssh#3: open, mergeable, head `selinux-option-files` = 612d6d38cf (2 commits on main b7082e9c22: f437b3c344 fix in both shell loops, 612d6d38cf tests). No review, no labels. Comments: DemiMarie 14 Dec 17:23 ("treat file exists but cannot be read as an error, easy in Python"), ours 16 Dec 18:05 (shell revision; asks libexec vs file context), DemiMarie 18 Dec 20:17 (brief): "I would switch to Python for this."
- Issue QubesOS/qubes-issues#11396: open, `P: default`, `pr submitted`; DemiMarie 14 Dec: "both an SELinux labeling but and an error-handling bug."
- Duplicates: repository PRs are #1 (merged), #2 (merged), #3 (ours); `main-staging` == `main`; GitHub search `split-ssh python org:QubesOS` finds no other PR or issue moving split-ssh to Python; qubes-ansible-collections has no code change for it (its tests check `/usr/lib/split-ssh/start-agent` and `/usr/lib/split-ssh/start-forwarder` exist). JUDGE-QUEUE: RESUBMIT-V3-app-linux-split-ssh-PR-3 and DISCLOSURE-REVIEW-20261217-p3-...-c7780729994 are in done/; nothing open for this PR.

## SELinux facts (Fedora 44 container, selinux-policy-targeted-44.13-1.fc44, tmp/sepol/query.out, 20:27 UTC)

- `/usr/lib/split-ssh/*` is `lib_t`; `init_t` running a `lib_t` file stays `init_t` (no transition rule); `init_t` has no `read` on `ssh_home_t` files or links (getattr only). So a Python start-agent at the same path would be denied every option-file read: fails closed, feature dead on Fedora.
- `runuser`, `ssh-add`, `python3`, `cat` are `bin_t`; `type_transition init_t bin_t:process unconfined_service_t`; `unconfined_service_t` running a `lib_t` file stays `unconfined_service_t` and may read `ssh_home_t` (files_unconfined_type). That is the domain in which the service's `ssh-add` already reads the key files today.
- `/usr/libexec/split-ssh/start-agent` would be `bin_t`, but moving the scripts changes the paths the Ansible collection's verify test checks (tests/verify-split-ssh.yml).
- Qubes' own policy module (qubes-core-agent-linux selinux/qubes-misc.fc) labels `/usr/lib/qubes(/.*)?` as `bin_t`; split-ssh does not install there.

## Owner note (C1.2)

1. Owner: the loop that loads one agent's keys from `~/.ssh/identities.d/<agent>/` and hands each key's option file to ssh-add. It exists twice on main: `src/start-agent` (service; root; `init_t` on Fedora; ignores ssh-add failures; no "no keys" check) and `load_from_dir()` in `src/split-ssh` (the user; stops at the first failing ssh-add; errors on a missing dir and on no keys). The files are the vault user's.
2. Existing idiom to reuse: `runuser -u "$USER" --` for everything that touches the user's keys (start-agent lines 28 and 48, start-forwarder line 32); the CLI's `-- "$key"` guard; errors to stderr with exit 1.
3. Siblings: `qubes.SshAgent` and `start-forwarder` read no option files.
4. Places this patch changes: new `src/load-keys` (Python); the loop in `src/start-agent` becomes one runuser call; the loop in `load_from_dir()` becomes one call; `Makefile` install line; `rpm_spec/split-ssh.spec.in` (%files, Requires python3); `debian/qubes-split-ssh.install`, `debian/control` (python3); `archlinux/PKGBUILD.in` (python). Tests: `tests/splitssh/tests.py` in their own commit.

Duplication (C3.7): "read the option file and call ssh-add": 2 places on base, 1 on head. Poll loop in tests: 1 on base, 1 on head (wait_for).

## Context trim (21:4x UTC)

- The session context was trimmed while the perf2bm driver ran. Skills still in context verbatim (qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council), re-checked 2026-12-18T21:51:22Z; state rebuilt from NOTES.md, PR-3/, tmp/repo, tmp/proof, council round-1 and the driver logs on perf2bm. Model for this turn: anthropic/claude-fable-5-1 (refusal fallback for Opus 5.5).
- Lint on tree d0cca072c22a (21:5x UTC): shellcheck only the pre-existing SC2015 info in enroll; black -l80 clean (tests.py, load-keys); mypy --strict clean on load-keys; pylint only C0209 (f-strings), the repository tests use .format(); py_compile ok. Semantics check as user nobody with a real ssh-agent: tmp/sem/sem.out.
- 2026-12-18T21:54:18Z: proof instruments v-askpass.sh (pick the service agent by cgroup, not pgrep|head -1, which picked the desktop session agent on Fedora) and v-selinux.sh (systemd-run without --pipe, output via journalctl; auditctl -l; raw ausearch -k) replaced on perf2bm before the fix arms; the stock-run versions are kept in tmp/bm/prev/. The stock scenarios ran with the old versions: their S4 env line (Fedora) and P probe are not usable.
- 2026-12-18T21:56:23Z: run-tests.sh: the wait-for-other-lanes pgrep pattern also matched dom0 qvm-start-daemon (permanent), so every test run would idle 10 min before stopping qubesd; pattern tightened to qvm-(create|clone|remove|start)( |$) and the file replaced by rename on perf2bm while the stock-f44 run (old inode) sat in that wait. Old version in tmp/bm/prev/run-tests.sh.stock-run.

## Round 2 (patch) and the rebuilt series (22:1x-22:3x UTC, Claude Fable 5.1)

- Council round 2 (GPT 6.3 Astra): blocking on (1) an uncaught ValueError for a NUL byte in an option file, reproduced by the critic on the built Debian package, and (2) the fixed-package runs not yet done (by design: the round ran before the fix arms). RESPONSES.md in round-2/ answers all 12 points.
- Fix: read_options() raises OSError(EINVAL, "embedded null byte", path); test_090 gets the NUL case as its third form; commit messages reworded per points 8-11; load-keys header cut to two lines. New commits: fix 9219516 (tree 27c0d8158a21), tests 0cbc1cf (tree 4f35db1bff0e). Harness case 15 (as nobody): CLI exit 1 and empty agent; --ignore-errors loads the other two keys.
- Lint on 4f35db1b: black -l80 clean, mypy --strict clean, py_compile ok, shellcheck only pre-existing SC2015, pylint only C0114/C0116/C0103 conventions (no CI pylint in this repository).
- Driver paused at 22:09:45Z (driver.sh killed after the stock arms; its tpl-install d13 fix child died with it, template left running). driver2.sh redoes both fix installs with the rebuilt packages and runs the remaining arms.
