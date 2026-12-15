# Context for the patch rounds: QubesOS/qubes-builderv2#274, revision

Item `RESUBMIT-CODE-builderv2-274`. Our own open PR; nobody has reviewed it or commented except the Codecov bot, so the revision answers the 14 Dec rules, not a reviewer. The plan round is `round-1/` (option A with test T1, every point answered in `round-1/RESPONSES.md`). The artifact is the revision's one commit on `main` `12fc331b832e7384ceeba902a2af6978464857cc`. Code and commit message by Claude Opus 5.5 (Fable 5.2 access constrained on 15 Dec; the writer gate chose Opus 5.5).

## Size

| | `git diff --shortstat 12fc331` |
|---|---|
| PR head `dc43204` (container executor, symlink validator, two mock-based tests) | 3 files changed, 152 insertions(+), 32 deletions(-) |
| This revision | 2 files changed, 43 insertions(+), 11 deletions(-) |

Non-test lines: 18 added and 11 removed in `qubes.py`; most of them are the existing `qrexec_call()` block re-indented under the new `with`.

Shape checker on tree `592d7800871a1e44ce7742fb94f10b5a22ec8b7a`: 0 failures. WARN `prod-copy` for the re-indented `qrexec_call()` block (the similar calls at `qubes.py:102`, copy-in, and `:173`, rpc services, are unchanged). WARN `same-stmt` for `raise ExecutorError(msg, name=self.dispvm)`: 2 places on `main`, 3 on the branch; it is the file's idiom for executor errors.

## Facts checked in the code on `main`

- `qfile-unpacker` in its legacy form `<uid> <dir>` needs the directory to exist: it calls `realpath()` and `chdir()` on it and doesn't create it (qubes-core-agent-linux `qubes-rpc/qfile-unpacker.c:224-230`). So the builder has to create the staging directory.
- The unpacker accepts an existing directory (`EEXIST`, then opens it) and creates files with `O_CREAT | O_EXCL` (qubes-linux-utils `qrexec-lib/unpack.c:218,276-284`). On `main` a second entry that names an existing sibling directory therefore lands inside it without an error.
- `LinuxQubesExecutor.run()` cleans up the disposable on `CalledProcessError` and `ExecutorError` only (`qubes.py:361-367`), and the CLI runs its cleanup callbacks only on interrupts (`cli/cli_base.py:123-130`). An `OSError` from `copy_out()` therefore leaves the disposable running; on `main` this already happens when the older copy can't be removed from an unwritable destination.
- No plugin copies out a path whose last component is a symlink: every `copy_out` list under `qubesbuilder/plugins/` names a file or directory the stage itself creates.
- `rpc/qubesbuilder.FileCopyOut` passes `Path(arg).resolve()` to `qfile-agent`, so on `main` a symlinked source arrives under its target's name.

## Verification in progress on a private Qubes OS 4.3.2 lab

The new test on `main` plus the test, on the commit, and on the commit with the `qubes.py` change reverted; the PR's end-to-end scenario (compromised fetch disposable, then a real verified `qb package fetch`) on stock, fixed and reverted; normal-use copy-outs on stock and fixed (file over an older copy, missing `-debuginfo` file skipped, directory with an internal symlink, sibling untouched, `dig_holes`, failed copy-out over an older copy, symlinked source, unwritable destination); CI's `pytest` targets on `main` plus the test and on the commit; a component `fetch prep build` through the Qubes executor. CI's black (26.12.0), mypy (Fedora 40, 1.15.0) and shellcheck (0.10.0) jobs give the same result on `main` and on the commit.
