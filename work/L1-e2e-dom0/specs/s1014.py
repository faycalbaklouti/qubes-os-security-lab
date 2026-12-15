from common import *
R = "/srv/qubes-lab/runs/completion-20261212/L1-e2e-dom0/raw/logs/"
readme = f"""# QubesOS/qubes-core-admin#1014: end-to-end test

PR: https://github.com/QubesOS/qubes-core-admin/pull/1014 ("ext: sync guivm/audiovm tags when cloning properties"),
head `2e89e6fd39d43f5c2b0946dc061078a65109c60f`, base `main`. Tested 2026-12-12 10:54 UTC.

Evidence tier: live, bare metal. The whole `main` qubes-core-dom0 package was installed on a Qubes OS 4.3.2 dom0:
before = `main` `d6f47cb4` (the PR's merge base), after = PR head, both built as RPMs (`qubes.xml` round trip
`main` -> 4.3.53 checked offline first). KSM: off in dom0 (`/sys/kernel/mm/ksm/run` = 0); Xen does no page sharing.

Environment: {ENV}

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
"""
tested = """Tested end to end on a bare-metal Qubes OS 4.3.2 machine (Xen 4.19.6) with the whole `main` qubes-core-dom0 built as an RPM: `d6f47cb4` (merge base) before, this PR's head `2e89e6fd` after. For a disposable template with `guivm` and `audiovm` set to another qube, both an unnamed disposable (`admin.vm.CreateDisposable`) and a named one (`qvm-create --class DispVM`) had `guivm-dom0` and `audiovm-dom0` next to the correct tags before; with this PR they carry only the correct `guivm-*`/`audiovm-*` tags. Disposables of a template on default guivm/audiovm keep `guivm-dom0 audiovm-dom0`, and `qvm-run --dispvm` works in both runs. Raw log and traces: <PROOF_URL>"""
write("s1014", dict(dir="QubesOS__qubes-core-admin__1014", logs=[R + "run-1014b.log"], readme=readme, tested=tested,
      build=core_build("main d6f47cb426bfe65aff8cc444d37cde7e147d5c3d (PR merge base)", "qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm",
                       "5259699fa245face3a98fab56293ab6a3e8e12e87cc2e8d0c3bc5dcc01c3ee5e",
                       "PR head 2e89e6fd39d43f5c2b0946dc061078a65109c60f", "qubes-core-dom0-4.4.1-1.l1pr1014.fc41.noarch.rpm",
                       "bda436967a16d5ac7db1d7bc62e9b43dd637384bfacf1e50f2efa3da0e15c775",
                       "# main-branch package on a 4.3.2 dom0: qubes.xml round trip main -> 4.3.53 checked offline first (identical saves).")))
