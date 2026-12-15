# qubes-app-linux-split-ssh

| | |
|---|---|
| Family | `apps` ([family guide](../families/apps.md)) |
| Languages | Python |
| Test | integration tests `tests/splitssh/tests.py` (`TC_00_Direct`, `qubes.tests.extra`) |
| Lint | none in CI (`shellcheck -x src/* qubes-rpc/qubes.SshAgent` locally, no new findings) |
| Reuse | the argument check at the top of `qubes-rpc/qubes.SshAgent` |
| Fixtures | `TC_00_Direct` |

Read at `main` b7082e9c22cf (2026-10-22). The repository is young: 5 commits since June 2026 and 3 PRs (one of them ours, still open). The numbers are too small to be norms, so this guide leans on the code and on the sister repos maintained by the same people (split-gpg, split-gpg2: see their guides and the family guide).

## 1. What it is

Split SSH keeps SSH private keys in a vault qube. The vault runs one `ssh-agent` per named keyring (`split-ssh-agent@<agent>.service`). Client qubes forward a local socket over qrexec (`qubes.SshAgent+<agent>`, `split-ssh-forwarder@<agent>.service`), and dom0 policy decides which client reaches which agent. The default policy denies everything (`qubes-rpc/qubes.SshAgent.policy`). The files came from the qubes-ansible-collections role ("Files are imported from https://github.com/QubesOS/qubes-ansible-collections/pull/1", `e7d3b1be3a`), and that collection still automates setup.

## 2. Code style

- Everything that ships is POSIX `sh`: `#!/bin/sh` plus `set -eu` in `qubes-rpc/qubes.SshAgent`, `src/split-ssh`, `src/start-agent` and `src/start-forwarder`; `src/qubes-ssh.sh` is a profile.d snippet with `# shellcheck shell=sh`. Keep new code POSIX (no bash arrays or `[[ ]]`); shellcheck finds 1 info-level note on `main` (SC2015), and the files carry `# shellcheck disable=` comments where intended.
- Indentation is 4 spaces. The later `enroll` code (`0acfe76e60`) uses 2 spaces and has trailing spaces; don't copy that, and don't reformat it in an unrelated change.
- Untrusted input is the qrexec argument in the vault: `untrusted_agent="${QREXEC_SERVICE_ARGUMENT:-}"` (`qubes-rpc/qubes.SshAgent:5`). It must start with `[A-Za-z0-9]`, contain only `[A-Za-z0-9_.-]`, and be at most 64 characters (`:7-25`) before it becomes `agent=` (`:27`). The CLI and `start-agent` repeat the same two `case` checks (`src/split-ssh:26-33`, `src/start-agent:10-16`) without the length cap. Any new input path reuses this exact allow-list.
- Errors go to stderr with `exit 1`. The RPC service prefixes `split-SSH:` (`qubes.SshAgent:8`); the CLI doesn't. Quote every expansion; `-- "$key"` guards file names.
- Paths: sockets in `/run/split-ssh/` (vault) and `~/.split-ssh/` (client), keys in `~/.ssh/identities.d/<agent>/`, vault name in `/rw/config/split-ssh-vault`, default agent in `/rw/config/split-ssh-default-agent`.
- Tests are Python, black-clean at `-l80` (0 changes) and `.format()` style; `self.assertEqual(..., msg)` with decoded stderr in the message (`tests/splitssh/tests.py:47`).

## 3. Tests and CI

- `.gitlab-ci.yml`: shared r4.3 templates only, meaning package builds for dom0 and Fedora, Debian, Ubuntu and Arch templates, plus install and reproducible-build jobs. No shellcheck job; run `shellcheck -x src/* qubes-rpc/qubes.SshAgent` yourself and add no new warnings.
- Integration tests: `tests/splitssh/tests.py`, class `TC_00_Direct` (8 tests: key held by the agent, CLI list, reload and add, forwarded list and sign, the key staying in the vault, bad agent names). Registered as `splitssh = splitssh.tests:list_tests` under `qubes.tests.extra.for_template` (`tests/setup.py`) and shipped in `qubes-split-ssh-dom0`. In a disposable test dom0: `sudo -E python3 -m qubes.tests.run -v splitssh.tests/TC_00_Direct_<template>`.
- marmarek asked for exactly this kind of test when the repo was created ([#1](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/1): "Preferably integration tests to be included in openQA runs"). A behaviour change adds or changes a `TC_00_Direct` test.

## 4. Packaging

- RPM: `rpm_spec/split-ssh.spec.in` (VM `qubes-split-ssh`, `Requires: socat, openssh-clients, qubes-core-agent-qrexec`) and `rpm_spec/split-ssh-dom0.spec.in` (deny-all policy as `%config(noreplace)` in `/etc/qubes/policy.d/90-qubes-split-ssh.policy`, plus the tests). Debian: `debian/qubes-split-ssh.install` lists the 7 VM files. Arch: `archlinux/PKGBUILD.in`.
- A new file goes into the `Makefile` `install-vm-common` (or `install-dom0`), `debian/qubes-split-ssh.install` and both spec `%files` sections.
- `version` and `debian/changelog` move only in marmarek's `version X.Y.Z` commit (`b7082e9c22`). Contributors don't touch them.

## 5. Commits

- Only 5 commits: `Initial commit`, `Initial split-ssh packaging`, `Add split-ssh integration tests` (fepitre), `added higher level enroll subcommand` (contributor), `version 1.1.0`. Median subject 27 characters, no prefixes yet.
- Follow the family norm instead (the family guide, 173 commits): imperative, capitalised, no period, about 40 characters. Use `component: summary` with a lowercase verb when it helps (`tests: ...`, `rpm: ...`). The merged `added higher level enroll subcommand` (lowercase, past tense) is the exception, not the model.
- The body explains why and ends with `Fixes QubesOS/qubes-issues#N` when there is an issue.

## 6. PR descriptions

- Two merged PRs: [#1](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/1), 19 words (where the files came from), and [#2](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/2), 49 words (what the subcommand does, plus one example command). No headings, folds or test logs.
- Our open [#3](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3) has 562 visible words and headings, far longer than anything merged here. Size ours to the sister repos instead (split-gpg2: median 23 words since Dec 2024).
- Examples: [#1](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/1) (fepitre), [#2](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/2) (unamed01).

## 7. What reviewers ask for

- Integration tests in openQA for anything users depend on ([#1](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/1)).
- Awareness of the Ansible automation that already covers setup ([#2](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/2): "there exists also https://github.com/QubesOS/qubes-ansible-collections/"). Setup helpers may belong there.
- From the sister repos with the same reviewers: one name check shared by every entry point, default-deny policy, no behaviour change beyond the issue, and no version bumps (split-gpg and split-gpg2 guides).

## 8. Avoid

- Bash-only syntax in these `sh` scripts; unquoted expansions; a second, different agent-name check.
- Writing to `/rw/config/rc.local` or other user config without asking (the `enroll` prompt does ask).
- Loosening the `deny` default policy, or letting the qrexec argument reach a path before the allow-list check.
- Long PR bodies with headings and pasted logs in the visible text.

## 9. Sources

- Code: `main` b7082e9c22cf; line numbers above refer to it. shellcheck baseline: data/shellcheck-baseline.json.
- Commits: full history (5 commits), data/commits-qubes-app-linux-split-ssh.json.
- PRs: the 14 Dec 2026 PR dataset (prs/qubes-app-linux-split-ssh.jsonl, 3 PRs); data/prs-qubes-app-linux-split-ssh.csv.
