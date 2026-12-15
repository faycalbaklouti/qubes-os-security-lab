# Context for round 3: QubesOS/qubes-builderv2#274, revision

Item `RESUBMIT-CODE-builderv2-274`, our own open PR, no review or comment by a person (only Codecov). Plan round `round-1/`, patch round `round-2/` (both answered in their `RESPONSES.md`). This round judges commit `c6ac5c3d6cb63db44fb82b8700998d86212c7afa`, tree `edddf8b4df676c4dbd860e77dda0b9a22f1616aa`, on `main` `12fc331b832e7384ceeba902a2af6978464857cc` (still upstream `main`, checked live at 13:3x UTC). Code and commit message by Claude Opus 5.5 (Fable 5.2 access constrained on 15 Dec; the writer gate chose Opus 5.5).

## What changed since round 2

- The staging block is wrapped in `try`/`except OSError`, which raises `ExecutorError(f"Failed to copy-out into {dst}: {e.strerror}", name=self.dispvm) from e`, so `LinuxQubesExecutor.run()` still cleans up the disposable. Both failures behind it were reproduced live on the round-2 commit first (below).
- `import tempfile` became `from tempfile import TemporaryDirectory` (the file already imports `quote` and `sleep` that way), which keeps the `with` line within 80 columns.
- Comment: `# the disposable may send more than the requested entry`.
- Test: the sibling file is created empty with `touch()`.
- Commit subject prefix `qubes:` (this file's history: `qubes:` 8, `executors:` 7, `executors/qubes:` 1); the body was rewritten as the critics asked.

## Size

| | `git diff --shortstat 12fc331` |
|---|---|
| PR head `dc43204` | 3 files changed, 152 insertions(+), 32 deletions(-) |
| Round 2 (`a4ebd2ca`) | 2 files changed, 43 insertions(+), 11 deletions(-) |
| This round (`c6ac5c3d`) | 2 files changed, 47 insertions(+), 11 deletions(-) |

`git diff -w --numstat` on `qubes.py`: 12 added, 1 removed; the rest is the existing `qrexec_call()` block re-indented. Shape checker on `edddf8b4`: 0 failures; WARN size (33 changed non-test lines, above 30, reason as just said), WARN prod-copy (the re-indented `qrexec_call()`; the copy-in and rpc-service calls at `qubes.py:102` and `:177` are unchanged), WARN same-stmt (`raise ExecutorError(msg, name=self.dispvm)`, the file's idiom: 2 on `main`, 3 on the branch). Commit-message checker: 0 failures, 1 WARN (the prefix list doesn't have `qubes:`).

## Live results (private Qubes OS 4.3.2 lab: qubes-core-dom0 4.3.53, Xen 4.19.6, dom0 boot_id 0a7be1b7; Fedora 44 builder qube and disposable template, qubes-utils 4.3.19)

New test `test_qubes_copy_out_extra_entry` via `./run-tests.sh tests/test_executors.py -k test_qubes_copy_out_extra_entry`:

| Tree | Result |
|---|---|
| `main` plus the test (tree `269e0300`) | FAILED, `DID NOT RAISE <class 'qubesbuilder.executors.ExecutorError'>` |
| `c6ac5c3d` (tree `edddf8b4`) | PASSED |
| `c6ac5c3d` with `qubes.py` from `main` (tree `269e0300`) | FAILED, `DID NOT RAISE` |

Round-2 reproduction on `a4ebd2ca` (before the error branch): unwritable destination without an older copy, `PermissionError` creating the staging directory, disposable still running; top-level directory sent with mode 0555, `PermissionError` at the rename, disposable still running. Stock `main`: the first behaves like an `ExecutorError` with cleanup, the second works once and the next copy-out of that name fails in `shutil.rmtree()` with `PermissionError`, disposable still running.

The PR's scenario (`run-e2e-final.log`, 13:32 to 13:44 UTC): a real `qb package fetch` of `app-linux-img-converter` (signed tag verified in a disposable); then the fetch disposable of another component, `evil-comp`, is compromised (emulated: code there replaces its copy-out service so it also sends `app-linux-img-converter/.git/hooks/reference-transaction`), and its copy-out runs exactly as the fetch plugin does it; then a second real `qb package fetch` of `app-linux-img-converter`.

| Tree | Copy-out of `evil-comp` | After the second verified fetch |
|---|---|---|
| stock `main` | completed without error; the hook is in the other component | `git status: M qvm-convert-img`, last line `echo POISONED-BY-evil-comp-FETCH-DISPOSABLE >&2` |
| `c6ac5c3d` | `ExecutorError: Failed to copy-out: expected only 'evil-comp'`; `artifacts/sources` holds only `app-linux-img-converter`, no hook | source clean |
| `c6ac5c3d` with `qubes.py` from `main` | completed without error | POISONED, as on stock |

Copy-outs through `LinuxQubesExecutor.run()` with a real disposable (`regress.py`; `run-regress-stock.log` 13:16 UTC, `run-regress-fixed2.log` 13:44 UTC):

| Case | stock `main` | `c6ac5c3d` |
|---|---|---|
| file over an older copy; missing `-debuginfo` file skipped by pattern; directory with an internal symlink over an older one; sibling untouched | all as expected | same |
| `dig_holes=True` on an 8 MiB file of zeroes | 4096 bytes allocated | same |
| failed copy-out over an older copy | `ExecutorError`, older copy removed | same |
| source path is a symlink (`link-c -> real-c`) | no error, arrives as `real-c` | `ExecutorError: ... expected only 'link-c'`, nothing moved |
| unwritable destination, no older copy | `ExecutorError` (unpacker), disposable removed | `ExecutorError: Failed to copy-out into ...: Permission denied`, disposable removed |
| directory sent with mode 0555, twice | first works (mode 0555), second `PermissionError` in `shutil.rmtree()`, disposable left running | both `ExecutorError ... Permission denied`, disposable removed, no staging directory left |

No staging directory was left behind in any case on either tree, and no disposable created by the builder qube was left at the end of either run.

A component build through the Qubes executor on this tree (`qb package fetch init-cache prep build` of `app-linux-img-converter` for `vm-fc44`, as CI's component jobs run it) is running now; its result and the CI `pytest` comparison go into this round's `RESPONSES.md`.

CI's lint jobs on `main` and on `c6ac5c3d` (Fedora 40 container as `.gitlab-ci.yml`): black 26.12.0 leaves all files unchanged on both; mypy 1.15.0 prints the same single error on both (`qubesbuilder/component.py:64`, none in `executors/`); shellcheck 0.10.0 prints nothing on both. CI's `pytest` job targets (`tests/test_executors.py tests/test_functions.py tests/test_objects.py tests/test_scripts.py tests/test_log.py tests/test_plugins.py tests/test_self_upgrade.py`) on `main` plus the test and on `c6ac5c3d`: running after the build, on both trees, in the same lab state.

## Not tested

A Windows disposable: none with the build tools exists in these labs. `WindowsQubesExecutor` inherits this `copy_out()`; its sender sends each directory with mode 0755 and names the top-level entry after the requested path (qubes-core-agent-windows `src/qubes-rpc-services/file-sender/file-sender.c:172` and `PathStripPath()`).
