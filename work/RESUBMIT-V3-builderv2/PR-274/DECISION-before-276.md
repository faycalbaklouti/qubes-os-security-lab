# QubesOS/qubes-builderv2#274: decision

Decision: **rewrite**, compared with the PR as it is on GitHub. The code is the rework of 15 Dec (lane RESUBMIT-CODE-builderv2: commit `96b93562`, tree `e3435757`), which was never pushed. It now goes out as three commits, with the tests apart from the fix. The final tree is unchanged.

Written by Claude Opus 5.5 (lane RESUBMIT-V3-builderv2, 16 Dec 2026). Fable 5.2 access is constrained, so Opus 5.5 writes (user, 15 Dec).

## State of the PR

Read from the GitHub snapshot taken 00:55 UTC, then `git ls-remote` at 02:00 UTC on 16 Dec:
- Open, title `executors: unpack copy-out into a temporary directory [sec:mid]`.
- Head `fix/copy-out-staging` = `dc43204f47f6e94535057a897007963252c76d66`, one commit on `12fc331`, mergeable.
- No review and no comment by a person, only Codecov (patch coverage 87.93%). Nobody asked for a change, so no reply goes with the revision.
- Upstream `main` is now `da52b9d`. Compared with `12fc331`, its only change is 2 lines in `example-configs/qubes-os-main.yml`: `git diff --stat 12fc331 da52b9d -- . ':(exclude)example-configs'` is empty. So the branch stays on `12fc331`, and the live proof on `12fc331` covers current upstream code.
- No other submission of ours covers this; `docs/submissions.md` lists #274 only once. No issue exists, so the body gets no `Fixes` line.

## Why the PR head can't stay

The reasons the 15 Dec decision gave still hold. On the head, `style-check --kind shape` counts 130 changed non-test lines and four `prod-copy` warnings.
1. It fixes more than one thing (C1.6). It also changes `ContainerExecutor.copy_out()` in three ways: staging, replacing instead of merging, and refusing symlinks. Containers run with `privileged=True`, so no boundary is involved there.
2. One block sits in two places (C3.7): "list the staging directory, compare with the name, remove the old copy, rename" is written once in `qubes.py` and once in `container.py`.
3. New machinery (C3.2): `_validate_copied_symlinks()`, 30 lines with one caller, next to `qfile-unpacker`'s own symlink check.
4. Behaviour beyond the bug (C3.3): the container executor's merge and symlink handling, and the order in which the Qubes executor removes the old copy.
5. Tests (C4.3): one calls the private validator, the other replaces `qrexec_call` with a fake. The module's own Qubes tests run real disposables.

## Owner note (C1.2)

1. Owner: `QubesExecutor.copy_out()` (`qubesbuilder/executors/qubes.py`). It hands a directory to `qfile-unpacker`, so it decides what a disposable can create there. `LinuxQubesExecutor` and `WindowsQubesExecutor` inherit it.
2. Existing pieces: `qfile-unpacker` already refuses unsafe symlinks. It has no option to restrict the top-level names it receives (options table in `qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c`). `qrexec_call()` already turns a failed transfer into `ExecutorError`. The copy-in service stages into `/builder/incoming` in the other direction.
3. Siblings: the container, local and SSH-Windows executors name the copied entry on the builder's side. Only the `qfile-unpacker` path lets the sender choose names.
4. Places this patch changes: `QubesExecutor.copy_out()`, plus two tests in `tests/test_executors.py`.

Duplication count (C3.7):
- The staging check (`os.listdir(tmp) != [src.name]`): 0 places on base, 1 on head.
- `raise ExecutorError(msg, name=self.dispvm)` in `copy_out()`: 1 on base, 3 on head. These are three different failures (dig holes, extra entry, filesystem error), written in the file's existing idiom.

## What changes against the 15 Dec rework

Only the commit split:
1. `tests: check copy-out into an unwritable directory` adds `test_qubes_copy_out_unwritable_destination`, which passes on `main`.
2. `qubes: copy out only the requested path` is the fix (`qubes.py` blob `cc7c4fd3`, the same as in `96b93562`).
3. `tests: check copy-out when the disposable sends more` adds `test_qubes_copy_out_extra_entry`, which fails on `main`.

Final tree `e3435757cf79e68340a39cc7dfcee6dab0c663b4`, the same tree that was tested live.

`git diff --shortstat 12fc331`:
- PR head: `3 files changed, 152 insertions(+), 32 deletions(-)`.
- Revision: `2 files changed, 58 insertions(+), 11 deletions(-)`. Of these, `qubes.py` is +22 -11 (10 lines are the existing `qrexec_call()` block indented) and the tests +36.

The round-5 shape critic of 15 Dec (Gemini 4 Neon) asked to delete the unwritable-destination test, because it passes on `main`. It stays, and the shape round on this tree answers that point (`RESPONSES` in the council record). The test covers the commit's second claim, and it fails when the `except OSError` branch is removed (recorded live: `PermissionError`, disposable left running). Placing it before the fix shows that `main` already reports this case as a copy-out error and that the fix keeps it so.

## What must keep working (C1.5), all checked live before and after

- A file copied over an older copy.
- A missing optional `-debuginfo` file skipped by its pattern.
- A directory with an internal symlink copied over an older one.
- Siblings left alone.
- `dig_holes` on a file.
- No staging directory left after a success or a failure.
- A real verified `qb package fetch`, first and update.
- A component build through the Qubes executor.
- CI's pytest targets with real disposables.

Not testable here: a Windows disposable. `WindowsQubesExecutor` inherits the same code, and its sender names the top-level entry after the requested path.

## Title and tag

`qubes: copy out only the requested path [sec:mid]`: the fix commit's subject plus the tag. `qubes:` is this file's usual prefix. The tag stays `sec:mid`, the kind and priority set when the PR was filed; the demonstrated impact is unchanged.
