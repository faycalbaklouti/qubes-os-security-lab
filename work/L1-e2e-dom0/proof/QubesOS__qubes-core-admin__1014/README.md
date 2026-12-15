# QubesOS/qubes-core-admin#1014: end-to-end test

PR: https://github.com/QubesOS/qubes-core-admin/pull/1014 ("ext: sync guivm/audiovm tags when cloning properties"),
head `2e89e6fd39d43f5c2b0946dc061078a65109c60f`, base `main`. Tested 2026-12-12 10:54 UTC.

Evidence tier: live, bare metal. The whole `main` qubes-core-dom0 package was installed on a Qubes OS 4.3.2 dom0:
before = `main` `d6f47cb4` (the PR's merge base), after = PR head, both built as RPMs (`qubes.xml` round trip
`main` -> 4.3.53 checked offline first). KSM: off in dom0 (`/sys/kernel/mm/ksm/run` = 0); Xen does no page sharing.

Environment: Bare-metal Qubes OS 4.3.2 test machine (Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, 32 GiB), dom0 stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin/qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15; test qubes based on fedora-44-xfce.

## What was run

Disposable template `e2e-l1-dvm` gets `guivm=e2e-l1-a` and `audiovm=e2e-l1-a` (system defaults: `dom0`). Then:

1. an unnamed disposable is created through `admin.vm.CreateDisposable` (what `qvm-run --dispvm` uses) and its
   `guivm-*`/`audiovm-*` tags are listed;
2. a named disposable is created with `qvm-create --class DispVM --template e2e-l1-dvm`;
3. regression: the template back on default guivm/audiovm, one more unnamed disposable;
4. regression: `qvm-run -p --dispvm=e2e-l1-dvm` starts a disposable and runs a command.

| disposable from a template with guivm/audiovm `e2e-l1-a` | main `d6f47cb4` | PR head `2e89e6fd` |
|---|---|---|
| unnamed (`admin.vm.CreateDisposable`) | `audiovm-dom0 audiovm-e2e-l1-a guivm-dom0 guivm-e2e-l1-a` | `audiovm-e2e-l1-a guivm-e2e-l1-a` |
| named (`qvm-create --class DispVM`) | `audiovm-dom0 audiovm-e2e-l1-a guivm-dom0 guivm-e2e-l1-a` | `audiovm-e2e-l1-a guivm-e2e-l1-a` |
| template on default guivm/audiovm (regression) | `audiovm-dom0 guivm-dom0` | `audiovm-dom0 guivm-dom0` |
| `qvm-run --dispvm` (regression) | runs | runs |

Before the PR the disposable carries the protected tags of both the system default (`dom0`) and its real
guivm/audiovm; qrexec policy rules that use `@tag:guivm-dom0` or `@tag:audiovm-dom0` therefore also match it.

Restore: signed `qubes-core-dom0-4.3.53-1.fc41` reinstalled, `rpm -V` clean apart from the pre-existing
`/var/run/qubes` note, all test disposables removed, `e2e-l1-dvm` back on default guivm/audiovm.

## Not covered

Audio and GUI routing were not exercised (e2e-l1-a is not a real GuiVM/AudioVM); the test checks the tags that
qubesd sets and that policy uses. An earlier run of the same script (run-1014.log) failed in its own helper
(`DispVM.from_appvm` in client 4.3.36 creates the disposable lazily); the named-disposable rows there match this run.

Files: `raw/run-1014b.log` (this run), `raw/run-1014.log` (first attempt), `traces.md`.
