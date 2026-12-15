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


---

# How round 2 was answered


Item RESUBMIT-CODE-builderv2-274. Answers by the code author, Claude Opus 5.5 (writer gate's choice on 15 Dec while Fable 5.2 access is constrained). Round 2 judged commit `a4ebd2ca`, tree `592d7800`. Two valid critiques (GPT 6.3 Astra, Gemini 4 Neon); Gemini 4 Carbon timed out after 900 s and counts as not done.

`git diff --shortstat 12fc331`: before this round (`a4ebd2ca`) `2 files changed, 43 insertions(+), 11 deletions(-)`; after it (`c6ac5c3d`, tree `edddf8b4df676c4dbd860e77dda0b9a22f1616aa`) `2 files changed, 47 insertions(+), 11 deletions(-)`. The growth is the new error branch below (outcome b, reproduced first); `git diff -w` on `qubes.py` is 12 added and 1 removed line, the rest is the existing `qrexec_call()` block re-indented.

Live runs cited below: private Qubes OS 4.3.2 lab, dom0 boot_id `0a7be1b7-25d2-4704-ae34-8c58e491aa57`, builder qube `work-qubesos` with disposable template `qubes-builder-dvm`, harness `regress.py` (logs `run-regress-stock.log`, `run-regress-a4ebd2ca.log`, `run-regress-fixed2.log` in the lane dir).

## openai/gpt-6.3-astra

BLOCKING 1, filesystem errors of the staging steps skip the disposable's cleanup. Accepted, outcome (b): fixed in `QubesExecutor.copy_out()` with one new branch, after reproducing it. On `a4ebd2ca` an unwritable destination with no older copy raised `PermissionError` and left the disposable running (`run-regress-a4ebd2ca.log`: "unwritable destination: PermissionError: [Errno 13] Permission denied: '/home/user/art/ro/.copy-out-jaatcti4'; disposable still running afterwards: True"); on `main` the same case ends in `ExecutorError` and the disposable is removed (`run-regress-stock.log`: "unwritable destination: ExecutorError ... disposable still running afterwards: False"). The new code wraps the staging block in `try`/`except OSError` and raises `ExecutorError(msg, name=self.dispvm)` from it, so `LinuxQubesExecutor.run()` cleans up as before. The message is `Failed to copy-out into <dst>: <strerror>`: the builder's own path and the error text, no name received from the disposable. The older-copy removal and `dst.mkdir()` stay outside the `try`, unchanged from `main`; their missing cleanup is tracker note 2.

BLOCKING 2, verification pending. Answered with the runs. The three arms of the new test ran on `a4ebd2ca` (12:12 to 12:16 UTC: `main` plus the test `DID NOT RAISE`, the commit passed, `qubes.py` reverted `DID NOT RAISE`) and run again on the final commit with the fetch scenario, the normal copy-outs, a component build and CI's `pytest` targets; round 3 gets the results. Windows stays untested and the PR says so: no Windows disposable with the build tools exists in these labs, and the Windows sender sends every directory with mode 0755 and names the top-level entry after the requested path (qubes-core-agent-windows `src/qubes-rpc-services/file-sender/file-sender.c:172` and `PathStripPath()`).

Non-blocking:
- Scope and ownership, staging and publication, removal of the older copy before the transfer, `dig_holes` after the move: kept as they are.
- Optional outputs: kept. FACTS.md tells the prose step that a rejected transfer of an optional file is skipped like a missing one (the existing handler logs it at debug level), while a rejected required file fails the stage.
- Symlinked source: kept the exact-name check; FACTS.md lists it as a limit for the PR text. Live: on `main` `/builder/link-c -> real-c` arrives as `real-c`, which the caller doesn't look for; no plugin copies out such a path.
- Content assertion on `other/file`: rejected. `qfile-unpacker` creates files with `O_CREAT | O_EXCL` (qubes-linux-utils `qrexec-lib/unpack.c:218`), so no transfer can change an existing file, and an assertion on its content can't fail (code skill C4.5). The file is now created empty with `touch()`, Neon's alternative, so the test doesn't suggest that its content matters.
- Production comment: accepted, it now says why: `# the disposable may send more than the requested entry`. Not fetch-specific, because `copy_out()` serves every stage.
- Commit prefix: changed to `qubes:`, the prefix this file's own history uses most (`git log -- qubesbuilder/executors/qubes.py`: `qubes:` 8 commits, `executors:` 7, `executors/qubes:` 1).
- Opening sentence: accepted, the body now starts "A compromised fetch disposable can add files to the source of another component."
- Example: kept "A git hook planted this way runs when the builder fetches that component again"; the fetch scenario's stock arm shows it (12 Dec proof, and the rerun on the final commit).
- Closing sentence: accepted: "Otherwise the copy-out fails without moving anything into place." plus one sentence on the error branch.

## ai-gateway/gemini/gemini-4-neon

BLOCKING, a read-only top-level directory can't be moved out of the staging directory. The mechanism is right (moving a directory to a new parent needs write permission on it, for `..`; the builder runs as a normal user) and it is reproduced: on `main` the first copy-out of a directory with mode 0555 works (`run-regress-stock.log`: "read-only directory, copy-out 1: no error; arrived with mode 0o555"), on `a4ebd2ca` it raised `PermissionError` at the rename and left the disposable running (`run-regress-a4ebd2ca.log`: "read-only directory, copy-out 1: PermissionError: [Errno 13] Permission denied: '/home/user/art/rodir/.copy-out-vbal0tl4/ro-c' -> ...; disposable still running afterwards: True"). Outcome:
- The leak: accepted, outcome (b), fixed by the same `except OSError` branch as GPT's point. Such a copy-out now fails with `ExecutorError`, nothing is moved into place, the staging directory is removed and the disposable is cleaned up (`run-regress-fixed2.log`).
- Supporting read-only top-level directories with a chmod before the move and a restore after it: rejected, outcome (d). No caller copies out one: every `copy_out` list under `qubesbuilder/plugins/` names a file or a directory that the stage creates with normal modes, and the Windows sender sends every directory with mode 0755 (`file-sender.c:172`). On `main` such a directory can be copied out once but never replaced: the next copy-out of the same name fails in `shutil.rmtree()` with `PermissionError` and leaves the disposable running (`run-regress-stock.log`: "read-only directory, copy-out 2: PermissionError ... disposable still running afterwards: True"). So the case doesn't work on `main` either, and a chmod-and-restore branch with its own test would be machinery for no caller (code skill C3.2). With this change the attacker-chosen mode makes the copy-out fail cleanly, which is the right result for a transfer the builder didn't expect.

Non-blocking:
- Sibling file content: as for GPT, the file is created empty instead, your alternative.
- Prefix: `qubes:` taken, with the history count above.

## Not done

- ai-gateway/gemini/gemini-4-carbon: timed out after 900 s, no critique. Round 3 runs with all three critics again.
