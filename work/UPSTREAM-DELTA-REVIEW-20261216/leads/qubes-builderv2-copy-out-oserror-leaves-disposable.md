# qubes-builderv2: a copy-out that fails before qrexec leaves the disposable running (regression from #276)

Kind: reliability regression in code we didn't write (QubesOS/qubes-builderv2#276, merged 16 Dec 2026 14:54 UTC, commit 9716b59, tip a2cc57b). Not a security issue. Stays in the tracker unless the orchestrator decides that the rule on confirmed regressions with user impact (14 Dec) applies; this lane posts nothing.

## What breaks

With the `qubes` executor, `QubesExecutor.copy_out()` now creates its staging directory with `tempfile.TemporaryDirectory(dir=dst, prefix=".copy-out-")` before the qrexec call (`qubesbuilder/executors/qubes.py:139-157` at a2cc57b). When that `mkdir` fails, the exception is a raw `OSError` (`PermissionError`, or `OSError(ENOSPC)` on a full disk, or `OSError(EROFS)`), not an `ExecutorError`. `LinuxQubesExecutor.run()` removes the disposable only on `subprocess.CalledProcessError` or `ExecutorError` (`qubes.py:365-368`), so the build fails and the disposable keeps running.

Before #276 (12fc331) the same failure happened inside `qfile-unpacker`, the qrexec call returned non-zero, `qrexec_call()` raised `ExecutorError`, and `run()` killed and removed the disposable.

The same applies to `os.rename(Path(tmp) / src.name, dst_path)` (`qubes.py:157`) if it raises, and to `WindowsQubesExecutor`, which inherits `copy_out()`.

## Who is affected

Anyone building with the `qubes` executor whose `artifacts` volume fills up or whose copy-out destination is not writable. The build fails either way (it must). The regression is the disposable (`disp<N>`, from the builder's `dispvm` template) that stays running until someone kills it; repeated failing builds leave several.

No boundary is crossed: the trigger is local disk state on the build qube, not disposable output.

## Reproduction against merged main

Harness tier: one Fedora 41 container plays the builder qube and its disposable; the qrexec transport is a stand-in (`raw/qrexec-emu/qrexec-client-vm`, `qvm-run-vm`), everything on the data path is real (the repository's `rpc/qubesbuilder.FileCopyOut` and `FileCopyIn`, `qfile-agent` and setuid `qfile-unpacker` from `qubes-core-agent-4.3.45-1.fc41`, `qubes-utils-4.3.17-1.fc41`). The admin calls the executor makes (`admin.vm.CreateDisposable`, `Start`, `CurrentState`, `Kill`, `Remove`) are logged. Not run on a live Qubes system in this lane (lab hosts unreachable).

Test: `raw/scratch-tests/scratch_test_qubes_extra.py::test_qubes_copy_out_unwritable_destination` (the destination is a read-only bind mount; the assertions encode the pre-#276 behaviour).

| Tree | Result | Decisive lines |
|---|---|---|
| base 12fc331 (merged test file copied in) | PASSED | `raised=ExecutorError: Failed to copy-out: qfile-agent: Fatal error: File copy: "Read-only file system; Last file: titi"`; `admin calls after the failure: ['admin.vm.CreateDisposable', 'admin.vm.Start', 'admin.vm.CurrentState', 'admin.vm.Kill']` |
| merged main a2cc57b | FAILED | `raised=OSError: [Errno 30] Read-only file system: '/root/qb-test-tmp/tmpreyj37fh/dst/.copy-out-2kymsabo'`; `admin calls after the failure: ['admin.vm.CreateDisposable', 'admin.vm.Start']` |

Logs: `raw/logs/emu-base.log`, `raw/logs/emu-main.log`. Our 15 Dec rework of #274 covered this case with an `except OSError` branch and a live three-arm run on Qubes OS 4.3.2 (lane RESUBMIT-CODE-builderv2, `proof-for-publish/QubesOS__qubes-builderv2__copy-out-isolation-r2/logs/unit-arms.log`, arm "with the change minus its except OSError branch"); the tracker note `RESUBMIT-V3-builderv2/PR-274/TRACKER-NOTES.md` predicted it for #276 from the code.

## What a fix has to do

Turn an `OSError` from the staging `mkdir` and from the final `rename` into `ExecutorError` (two or three lines in `copy_out()`), or make `run()` clean up on `OSError` as well. The container executor's `copy_out()` has the same shape (`container.py:164-206`), but it only loses the container's removal on the same errors.

## For a verification lane

Run the test above on a live Qubes OS 4.3.2 builder qube with a real `builder-dvm` (a 0555 destination as a non-root user is enough), on merged main and on the base, and record `qvm-ls` after each failure. Then the three arms with the fix.
