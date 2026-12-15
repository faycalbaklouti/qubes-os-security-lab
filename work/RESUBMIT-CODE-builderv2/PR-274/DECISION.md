# QubesOS/qubes-builderv2#274: decision

Decision: **rewrite, smaller**. The fix stays where it is, in `QubesExecutor.copy_out()`, and shrinks. Everything the PR changes in the container executor goes out of the PR.

Written by Claude Fable 5.2 (lane RESUBMIT-CODE-builderv2) on 14 Dec 2026.

## State of the PR

- Title `executors: unpack copy-out into a temporary directory [sec:mid]`, open, one commit `dc43204f47f6e94535057a897007963252c76d66` on `main` `12fc331b832e7384ceeba902a2af6978464857cc`. `main` has not moved since.
- No review and no comment by a person. The only comment is the Codecov bot's (patch coverage 87.93%, 7 lines not covered: 6 in `container.py`, 1 in `qubes.py`). So nobody asked for a change and no reply goes with the revision.
- Read from the snapshot of 14 Dec 21:26 UTC and from one anonymous list of the open PRs at 21:55 UTC (`live/pulls-open.json`). No other open PR touches `QubesExecutor.copy_out()`. #218 (Podman support) touches the container executor, which the revision no longer changes.
- Diff against `main`: `3 files changed, 152 insertions(+), 32 deletions(-)`. Non-test code: 98 added and 32 removed lines in two files. Tests: 54 added lines.

## What the PR is about

The fetch stage copies a component's source out of its disposable into `artifacts/sources`, a directory all components share. `QubesExecutor.copy_out()` passes that directory to `qfile-unpacker`, and the unpacker writes every top-level entry the disposable sends, not only the requested one. A disposable that was compromised while it fetched one component can so add files to another component's sources. The PR's proof showed it on Qubes OS 4.3.2: a git hook planted in a second component ran on that component's next fetch and changed a file after its tag was verified.

That problem is real and demonstrated, and the PR's idea for it is right: unpack into an empty directory and take only the requested entry.

## Why the code can't stay as it is

Checker on the PR head (`style-check --kind shape`, tree `ca40a51a`): 130 changed non-test lines and four `prod-copy` warnings.

1. It solves more than one problem (code skill C1.6). Besides the Qubes executor it changes `ContainerExecutor.copy_out()` in three ways: the same staging, replacing an existing destination where `podman cp` and `docker cp` merged into it, and a new refusal of absolute and escaping symlinks. The PR text needs "also" twice to say so.
2. The container changes don't fix the demonstrated problem. `podman cp` and `docker cp` name the destination entry themselves, from the path the builder asks for, so a container can't add other top-level entries. And the container executor is no security boundary to begin with: it creates its containers with `privileged=True` (`qubesbuilder/executors/container.py:230`). The symlink case was only shown in a harness, not as a break of a boundary.
3. One idea sits in two places (C3.7). The block "list the staging directory, compare with the requested name, remove the old destination, rename" is written once in `qubes.py` and once in `container.py`; the checker reports it both ways.
4. New machinery (C3.2): `_validate_copied_symlinks()`, 30 lines with one caller, is a second symlink validator next to the one `qfile-unpacker` already has. The repository's guide lists "new verification or sanitizing code next to the existing helpers" under what to avoid.
5. Behaviour changes beyond the bug (C3.3): the container executor replaces instead of merging and refuses some symlinks; the Qubes executor removes the old destination after the copy where `main` removes it before.
6. Tests (C4.3): one test calls the private `_validate_copied_symlinks()` four times, the other replaces `qrexec_call` with a fake. The module's own Qubes tests (`test_qubes_clean_on_error`, `test_qubes_on_error_noclean`, the `executor` fixture) run a real disposable, and the CI job that runs this module has the `qubes` tag.

## Owner note (C1.2)

1. Owner: `QubesExecutor.copy_out()` (`qubesbuilder/executors/qubes.py:109`). It is the code in the builder qube that hands a destination directory to `qfile-unpacker`, so it decides what a disposable may create there. `LinuxQubesExecutor` and `WindowsQubesExecutor` inherit it.
2. Existing code that does part of the job: the copy-in service in the disposable, `rpc/qubesbuilder.FileCopyIn:58-71`, already unpacks into an empty directory (`/builder/incoming`) and moves the one expected name from there. `qfile-unpacker` itself refuses a top-level symlink and any symlink that points out of its top-level directory (`qubes_pure_validate_symbolic_link_v2()` in qubes-linux-utils `qrexec-lib/unicode.c`), so copy-out needs no symlink check of its own. Errors use `ExecutorError(msg, name=self.dispvm)` as in the same function.
3. Sibling entry points: `ContainerExecutor.copy_out()` (`podman cp`/`docker cp` of the named path), `LocalExecutor.copy_out()` (`shutil` copy by name) and `SSHWindowsExecutor.copy_out()` (`scp -r` of the named path) name the destination entry on the builder's side. Only the `qfile-unpacker` path lets the sender choose names.
4. Places this patch will change: `QubesExecutor.copy_out()` and one test in `tests/test_executors.py`. Nothing else.

## What the rewrite keeps and what it drops

Kept: the staging idea, in the owner only. Unpack into an empty directory inside the destination, fail if it holds anything but the requested name, move that entry into place.

Dropped from the PR:
- every change to `qubesbuilder/executors/container.py`;
- the changed order of removing the old destination (it stays before the copy, as on `main`);
- the list of received names in the error message (names from the disposable, which the message doesn't need);
- both tests, replaced by one test that runs a real disposable in the module's existing style.

The container executor's merge behaviour and its symlinks are recorded as a tracker note (`TRACKER-NOTES.md`), not as a PR: no boundary is crossed there, nobody reported it, and non-security submissions are stopped.

## What must keep working (C1.5)

Checked on a live Qubes OS 4.3.2 system before and after, in the proof:

1. A file copied out over an older copy.
2. A missing optional file skipped through `no_fail_copy_out_allowed_patterns`.
3. A directory copied out over an older one: stale files gone, a relative symlink inside kept.
4. Other entries in the destination left alone.
5. `dig_holes=True` on a copied file.
6. No staging directory left behind, after a success and after a failed copy-out.
7. `qb package fetch` of a component, first fetch and update, with its signed tag verified.
8. A component built through the Qubes executor (`fetch`, `prep`, `build`).
9. The module's own tests with a real disposable.

Not testable here: `WindowsQubesExecutor` with a Windows disposable. It inherits the same `copy_out()`, and its sender names the top-level entry after the requested path too (qubes-core-agent-windows `file-sender.c`, `PathStripPath()` of the argument), so the name check holds for it by reading. The PR already listed this as untested.

## Title and tag

The tag stays `[sec:mid]`; it was set by the judge who posted the PR and the demonstrated problem is unchanged. The title follows the new commit subject. The PR text is written again by the prose step from `FACTS.md`.

Design details and the options considered are in `PLAN.md`.

## State on 15 Dec

- The PR is unchanged: snapshot of 15 Dec 11:00 UTC, `updatedAt` 2026-12-12T21:34:50Z, no review, no label, only the Codecov comment. `main` is still `12fc331`. The decision above stands.
- The revision's code and commit message were written by Claude Opus 5.5 (11:28 and 11:51 UTC): Fable 5.2 access is constrained since 15 Dec and the writer gate chose Opus 5.5 (user, 15 Dec: Fable 5.1 or Opus 5.5 write instead). This file and `PLAN.md` up to its "Choice" section are Fable 5.2's (14 Dec).
- Commit `a4ebd2ca56a777f3b9e3dcfa6c8e26124260bd43`, tree `592d7800871a1e44ce7742fb94f10b5a22ec8b7a`. `git diff --shortstat 12fc331`: PR head `3 files changed, 152 insertions(+), 32 deletions(-)`; revision `2 files changed, 43 insertions(+), 11 deletions(-)` (29 changed non-test lines, most of them the existing `qrexec_call()` block re-indented).
- Checked while writing it: `qfile-unpacker` in its legacy form needs the target directory to exist, so the builder creates the staging directory; no plugin copies out a path whose last component is a symlink; an `OSError` from `copy_out()` leaves the disposable running on `main` too (neither `run()` nor the CLI clean up on it), which stays a tracker note.
