# A disposable template whose creator qube was removed can't start disposables

No disposable can be created from a disposable template whose creator qube no longer exists. The usual way to get
such a template is `qvm-backup-restore --paranoid-mode`: the disposable that does the restore creates the qubes
and is removed afterwards, and every restored qube keeps the tag `created-by-disp-backup-restore`. qubesd then
fails with `KeyError: 'disp-backup-restore'` and the tools print "Got empty response from qubesd". Users reported
it in QubesOS/qubes-issues#8618, #9963 and #9256.

This page is the test record for the revision of QubesOS/qubes-core-admin#1025, which makes qubesd skip a creator
that no longer exists. The PR is still open on 18 Dec 2026. On 16 Dec its commit was split into the fix and its
tests, and [a separate page](../QubesOS__qubes-core-admin__1025-commits/README.md) checks the two commits one by one.

| | |
|---|---|
| Commit | `0d9fbc20` "Tolerate created-by-* tags naming removed qubes" on `main` `a9419362` ([patch](patches/0001-Tolerate-created-by-tags-naming-removed-qubes.patch)) |
| Changed | `qubes/ext/admin.py` and `qubes/ext/gui.py` (+10 -2), two tests in `qubes/tests/api_admin.py` (+24) |
| Tested on | Qubes OS 4.3.2 with `qubes-core-dom0` 4.3.53, stock and rebuilt with the change |

## Cause

When a `created-by-*` tag is added to a qube, two qubesd extensions look up the qube that the tag names. They
apply two of that creator's features: `tag-created-vm-with` and `set-created-guivm`. A new disposable copies the
tags of its template, so the lookup also runs for the template's creator. If that qube is gone, the lookup raises
`KeyError`. qubesd logs an unhandled exception and closes the connection without an answer.

With the change both handlers return when the named qube doesn't exist. Nothing changes while it exists.

## Live test

The test used a disposable template, `office-dvm`, that went through a real paranoid mode restore
([01-setup.log](live/01-setup.log)). It was created, backed up to a qube, removed, and restored with
`qvm-backup-restore --paranoid-mode`. Afterwards it carries `created-by-disp-backup-restore`, and
`disp-backup-restore` no longer exists.

Each step ran with the signed stock package, then with the rebuilt one, then with the stock one again.

| Step | Stock 4.3.53 | Rebuilt with the change | Stock again |
|---|---|---|---|
| `qvm-create --class DispVM --template office-dvm --label red named-disp` | exit 1, "Got empty response from qubesd"; journal: `KeyError: 'disp-backup-restore'` | created; it has the template's tags | exit 1, same error |
| `qvm-run -p --no-gui --dispvm=office-dvm 'echo ok'` | exit 255, empty response | prints `ok` | exit 255 |
| `admin.vm.CreateDisposable` on `office-dvm` | fails, empty response | disposable created; its tags include `created-by-disp-backup-restore` and `created-by-dom0` | fails |
| `qvm-tags plain add created-by-disp-backup-restore` | exit 1, empty response | exit 0 | exit 1 |

With the rebuilt package the journal of qubesd has no `KeyError` in any step.

Logs: [02-stock.log](live/02-stock.log), [03-rebuilt.log](live/03-rebuilt.log) (package swap, all steps, swap
back), [04-stock-again.log](live/04-stock-again.log). The same output arranged for a PR description:
[traces.md](traces.md).

### Must keep working

These checks were in the script before the first run. Each ran with the stock package and with the rebuilt one,
with the same result.

| Behaviour the changed code also serves | Check | Result |
|---|---|---|
| A creator that exists still passes on its features | `mgmt` has `tag-created-vm-with=propagated-tag` and `set-created-guivm=mgmt-gui`; `qvm-tags mgmt-child add created-by-mgmt` | `mgmt-child` gets `propagated-tag`, and its `guivm` becomes `mgmt-gui` |
| A disposable of a template whose creator exists | `qvm-create --class DispVM --template mgmt-dvm --label red mgmt-disp` | created, with `created-by-mgmt`, `propagated-tag` and `guivm` `mgmt-gui` |
| Ordinary tags | `qvm-tags plain add work-tag`, `list`, `del work-tag` | all exit 0 |
| Disposables of the default disposable template | `qvm-run -p --no-gui --dispvm=default-dvm 'echo ok'` | prints `ok` |

### Environment

| | |
|---|---|
| System | Qubes OS 4.3.2 (R4.3) running as a QEMU/KVM guest, dom0 kernel 6.18.66-2.qubes.fc41, Xen 4.19.6 ([00-env.log](live/00-env.log)) |
| KSM | off in dom0, on at the KVM host. Nothing in this test depends on timing or memory |
| `qubes-core-dom0`, stock | 4.3.53-1.fc41, the signed package (`rpm -K`: digests signatures OK). It is the newest in `current`; `security-testing` has none; 4.3.55 in `current-testing` has the same two lookups ([00-repositories.txt](live/00-repositories.txt)) |
| `qubes-core-dom0`, rebuilt | 4.3.53-1.pr1025.fc41: tag `v4.3.53` with the change, built with the repository's own spec in a Fedora 41 container ([build-rpm.sh](scripts/build-rpm.sh), [hashes](rpm-build/SHA256SUMS)) |
| `qubes-core-admin-client` | 4.3.36 in dom0 and in the `fedora-44-xfce` template |

The commit is written for `main`. It doesn't cherry-pick onto 4.3 without a conflict, because the lines around
the change differ there ([cherry-pick-release4.3.log](unit/cherry-pick-release4.3.log)). So the rebuilt package
comes from a backport onto `v4.3.53` whose changed code lines are the commit's
([code-on-v4.3.53.diff](patches/code-on-v4.3.53.diff)). The two packages differ only in the three changed files,
their compiled copies and the build date in one man page ([payload-diff.txt](rpm-build/payload-diff.txt)). The
backport has the new unit tests without the last assertion that the commit added. The unit tests below ran on
the commit itself.

Other test runs share this system. The package swap held its package lock for three minutes, and
`rpm -V qubes-core-dom0` printed the same single line before and after (`/var/run/qubes`, a mode difference that
was there before the test). I removed all test qubes at the end ([05-cleanup.log](live/05-cleanup.log)).

## Unit tests and CI commands

Fedora 41 container with the packages of the repository's test and lint jobs
([Containerfile](scripts/Containerfile)).

| Run | Result |
|---|---|
| The two new tests with main's `qubes/ext/admin.py` and `qubes/ext/gui.py` | both fail: `KeyError: 'removed'`, `KeyError: 'test-vm2'` |
| The two new tests on the commit | both pass |
| The commit with the guard taken out of `qubes/ext/admin.py` only, then out of `qubes/ext/gui.py` only | both tests fail each time |
| `black -l80 --check`, `pylint`, `mypy` on `qubes`, on `main` and on the commit | exit 0, pylint 10.00/10, on both |
| `qubes/tests/api_admin.py`, `ext_admin.py`, `ext_gui.py`, `backup.py` | 328 passed on `main`, 330 on the commit, 5 skipped on both |

Logs: [three-arms.log](unit/three-arms.log), [checks-main-a9419362.log](unit/checks-main-a9419362.log),
[checks-commit-0d9fbc20.log](unit/checks-commit-0d9fbc20.log).

## Not covered

- Real hardware. Qubes OS ran as a QEMU/KVM guest, and the test is functional only.
- That `created-by-*` tags stay refused for callers other than dom0. The live run added the tags from dom0. An
  existing unit test covers the refusal, and the change doesn't touch that check.
- Qubes OS 4.2 and older.

## About the logs

The raw logs name each test qube with a prefix for this test run. The published copies have neutral names
instead of the names of the test setup. The prefix is removed from qube names, so `office-dvm` is a role name.
The directory of the test scripts and the local container image are renamed. A filter replaces list lines that
name qubes of other test runs by one counted line, and it cuts bookkeeping lines of the test system with a
marker ([publish_filter.py](scripts/publish_filter.py)). Command output is otherwise unchanged.

The test system's dom0 has no logged-in desktop session. The setup script starts the GUI daemon for the restore
disposable itself, so that the terminal window of the restore can open ([common.sh](scripts/common.sh)).

This record replaces the one for the first version of the PR, which had two commits. The second commit stopped
disposables from copying `created-by-*` tags. It is no longer part of the PR. The first commit already had the
same guard in both handlers. No record says which model wrote that first version on 12 Dec.

Models used: patch by Claude Fable 5.2, verification by Claude Fable 5.2, review by GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Fable 5.2, status note of 18 Dec by Claude Opus 5.5 with a cut-only review by GPT 6.3 Astra.

Written with AI assistance.
