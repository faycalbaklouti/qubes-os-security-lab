# Tracker note: QubesOS/qubes-builderv2#276 and filesystem errors during copy-out

Noticed on 16 Dec 2026 while stopping our #274 as a duplicate of fepitre's https://github.com/QubesOS/qubes-builderv2/pull/276 (head `164abdc9`). It's a minor point about a maintainer's open PR, so it stays here and isn't posted (rule on others' code, 14 Dec).

In #276, `QubesExecutor.copy_out()` creates the staging directory with `TemporaryDirectory(dir=dst)` and moves the entry with `os.rename()`, but doesn't turn an `OSError` from these steps into `ExecutorError`. `LinuxQubesExecutor.run()` cleans up its disposable only after `subprocess.CalledProcessError` or `ExecutorError`. So a copy-out into a destination the builder can't write probably raises a raw `PermissionError` and leaves the disposable running. On `main` the same case fails inside `qfile-unpacker`, the call returns `ExecutorError`, and the disposable is removed.

Evidence tier: inferred, not run on #276. On 15 Dec our rework was run on Qubes OS 4.3.2 without its `except OSError` branch, which gives the same code path as #276 for this case. The test `test_qubes_copy_out_unwritable_destination` then failed with `PermissionError`, and the disposable was left running (lane RESUBMIT-CODE-builderv2, `proof-for-publish/QubesOS__qubes-builderv2__copy-out-isolation-r2/logs/unit-arms.log`, arm "with the change minus its except OSError branch").

Impact: none in normal builds, where the destinations are the builder's own `artifacts` directories. The build fails in both cases. The only extra effect is a disposable that stays running until someone removes it.
