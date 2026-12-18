# QubesOS/qubes-core-admin#1014: disposables also carried the tags of the default GUI and audio qube (live test)

A disposable whose disposable template uses its own GUI and audio qube also got the tags of the system default, dom0. So qrexec policy rules that use `@tag:guivm-dom0` or `@tag:audiovm-dom0` also matched it. With the PR head of 12 Dec 2026, unnamed and named disposables carried only the tags of their own GUI and audio qube. The test ran on bare-metal Qubes OS 4.3.2, and the log is [raw/run-1014b.log](raw/run-1014b.log).

[A newer record](../QubesOS__qubes-core-admin__1014-r2/README.md) replaces this page, with a live test and per-commit tests of the revised pull request. The PR is still open on 18 Dec 2026, for QubesOS/qubes-issues#11371. This page tested its earlier head `2e89e6fd`.

## Result

The disposable template had `guivm` and `audiovm` set to a test qube instead of dom0. The table shows each disposable's protected `guivm-*` and `audiovm-*` tags.

| Disposable | main d6f47cb4 | PR head 2e89e6fd |
|---|---|---|
| Unnamed | `audiovm-dom0 audiovm-e2e-l1-a guivm-dom0 guivm-e2e-l1-a` | `audiovm-e2e-l1-a guivm-e2e-l1-a` |
| Named | `audiovm-dom0 audiovm-e2e-l1-a guivm-dom0 guivm-e2e-l1-a` | `audiovm-e2e-l1-a guivm-e2e-l1-a` |
| Regression: template back on the defaults | `audiovm-dom0 guivm-dom0` | `audiovm-dom0 guivm-dom0` |
| Regression: `qvm-run --dispvm` | runs | runs |

## What was run

The script used that template:

1. It created an unnamed disposable through `admin.vm.CreateDisposable`, the method behind `qvm-run --dispvm`, and listed its tags.
2. It created a named disposable with `qvm-create --class DispVM --template e2e-l1-dvm`.
3. Regression: it put the template back on the default GUI and audio qube and created one more unnamed disposable.
4. Regression: `qvm-run -p --dispvm=e2e-l1-dvm` started a disposable and ran a command in it.

## What was tested

PR head `2e89e6fd39d43f5c2b0946dc061078a65109c60f`, base `main`, tested on 12 Dec 2026 from 10:54 UTC. The whole `main` package `qubes-core-dom0` ran in dom0, built as RPMs. The "before" build is `main` at `d6f47cb4`, the merge base of the PR, and the "after" build is the PR head. A round trip of `qubes.xml` from `main` back to 4.3.53 was checked offline first.

| | |
|---|---|
| Machine | bare-metal Qubes OS 4.3.2, Xen 4.19.6, 32 GiB |
| dom0 kernel | 6.18.64-1.qubes.fc41 |
| Stock packages | `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0` 4.3.15 |
| Client | `python3-qubesadmin` and `qubes-core-admin-client` 4.3.36 |
| Test qubes | based on `fedora-44-xfce` |
| KSM | off in dom0 (`/sys/kernel/mm/ksm/run` = 0), and Xen does no page sharing. Nothing here depends on timing or memory |

Afterwards the signed `qubes-core-dom0-4.3.53-1.fc41` was installed again. `rpm -V` was clean apart from the `/var/run/qubes` note that was there before. All test disposables were removed, and the disposable template went back to the default GUI and audio qube.

## Not covered

GUI and audio routing weren't exercised, because the test qube is not a real GUI or audio qube. The test checks the tags that qubesd sets and that policy uses.

## Files

- [raw/run-1014b.log](raw/run-1014b.log): this run.
- [raw/run-1014.log](raw/run-1014.log): an earlier run of the same script. It failed in its own helper, because `DispVM.from_appvm` in client 4.3.36 creates the disposable lazily. Its rows for the named disposable match this run.
- [traces/](traces/): the run split into the build, the setup, the run on `main`, the run with the PR and the restore.
- [traces.md](traces.md) and [tested-paragraph.md](tested-paragraph.md): the traces and test summary for the PR.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
