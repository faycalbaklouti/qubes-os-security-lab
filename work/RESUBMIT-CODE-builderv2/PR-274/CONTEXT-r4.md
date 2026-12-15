# Context for round 4: QubesOS/qubes-builderv2#274, revision

Item `RESUBMIT-CODE-builderv2-274`, our own open PR; no review or comment by a person. This round judges commit `96b935628feacd8eafaea53c746802760a5e46ba`, tree `e3435757cf79e68340a39cc7dfcee6dab0c663b4`, on `main` `12fc331` (still upstream `main`). Code, tests and commit message by Claude Opus 5.5. Rounds 1 to 3 and their answers: `round-1/` to `round-3/RESPONSES.md`.

## Changes since round 3

- Second test `test_qubes_copy_out_unwritable_destination` for the `except OSError` branch (GPT's round-3 point).
- Last sentence of the commit body: "Report filesystem errors in this step as copy-out errors, so that the executor can clean up the disposable."
- `qubes.py` is unchanged since round 3 (same blob `cc7c4fd3`).

Size against `main`: `2 files changed, 58 insertions(+), 11 deletions(-)` (PR head `dc43204` had `3 files changed, 152 insertions(+), 32 deletions(-)`). `git diff -w` on `qubes.py`: 12 added, 1 removed; the rest re-indents the existing `qrexec_call()` block. Shape checker: 0 failures; WARN size 33 (that re-indent), prod-copy (the re-indented call), same-stmt (`raise ExecutorError(msg, name=self.dispvm)`, the file's idiom). Commit checker: 0 failures, WARN prefix (`qubes:` is this file's most used prefix: 8 commits, against 7 `executors:` and 1 `executors/qubes:`).

## Live results on a private Qubes OS 4.3.2 lab (qubes-core-dom0 4.3.53, Xen 4.19.6; Fedora 44 builder qube and disposable template, qubes-utils 4.3.19)

Both tests, `./run-tests.sh tests/test_executors.py -k 'test_qubes_copy_out_extra_entry or test_qubes_copy_out_unwritable_destination'`:

| Tree | extra entry | unwritable destination |
|---|---|---|
| `main` plus the tests (`qubes.py` reverted), tree `8fdd64cf` | FAILED `DID NOT RAISE` | PASSED |
| `96b93562`, tree `e3435757` | PASSED | PASSED |
| `96b93562` without the `except` branch, tree `f2f08a94` | PASSED | FAILED `PermissionError`, disposable left running |

The PR's scenario, on the tree with the same `qubes.py` blob (real verified `qb package fetch`, compromised fetch disposable of another component, second verified fetch): stock `main` and the reverted tree end with `qvm-convert-img` modified by the planted hook; with the change the copy-out fails with `Failed to copy-out: expected only 'evil-comp'` and the source stays clean.

Normal copy-outs through `LinuxQubesExecutor.run()` (file over an older copy, missing `-debuginfo` skipped, directory with an internal symlink, sibling untouched, `dig_holes`, failed copy-out over an older copy): same on `main` and with the change. Differences, all intended: a symlinked source with another name is rejected; an unwritable destination reports `Failed to copy-out into <dst>: Permission denied` (disposable removed on both trees); a top-level directory sent with mode 0555 fails cleanly with the change, where `main` accepts it once and then leaves the disposable running on the next copy-out of that name. No staging directory was left behind in any case.

CI's lint jobs (Fedora 40 container): black and shellcheck clean and mypy's single existing error (`component.py:64`) identical on `main` and on `96b93562`.

Running now on this exact tree, results go into `round-4/RESPONSES.md`: a component build through the Qubes executor (`qb package fetch init-cache prep build` of `app-linux-img-converter` for `vm-fc44`), then CI's `pytest` job targets on `main` plus the tests and on `96b93562`. An earlier build attempt on the same `qubes.py` copied out the chroot cache (253 MB, no staging directory left) and then failed in the executor's cleanup query with a qrexec vchan timeout, while the lab was short of memory.

## Not tested

A Windows disposable: none with the build tools exists in these labs. The Windows sender sends each directory with mode 0755 and names the top-level entry after the requested path.
