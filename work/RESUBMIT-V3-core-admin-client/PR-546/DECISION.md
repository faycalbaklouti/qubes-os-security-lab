# QubesOS/qubes-core-admin-client#546: decision

Written by Claude Opus 5.5 (the writer gate's model while Fable is unavailable), lane RESUBMIT-V3-core-admin-client, 16 Dec 2026.

## State read (GitHub snapshot 2026-12-16T03:03:15Z)

Open, one commit 1657a8a on 9bd168a, title `qvm-template: accept only regular files from template packages [sec:low]`. Comments: marmarek's `PipelineRetry` (2026-12-15T03:03:49Z, which only retriggers CI) and Codecov's report. There is no review and no inline comment, and nobody asked for a change, so no reply is owed. Upstream `main` is e0746d6; it includes our #540, merged as 1d5b0d3, which changed the same function without conflicting with this PR.

## Decision: rewrite

The owner stays where the PR put it. `extract_rpm()` creates the files with `tar` and is the first code that uses them by path; its only caller turns `False` into `Failed to extract <name> template`. What changes, and why:

1. The posted check misses the case it exists for. `os.walk()` skips a directory it can't list, and `tar` run by a normal user keeps directory modes from the package. A template directory with mode 0300 hides a `root.img.part.00` symlink from the walk while `truncate` still reaches it by its full path. Reproduced in this lane with GNU tar 1.35 as a non-root user (the walk refused nothing, and a 1984-byte file was cut to 512 bytes; PR-546/repro-0300.md). The unit test confirms it: on the posted code the 0o300 case fails as `gitlab-runner`, the user CI runs as, and passes as root. The revision collects listing errors with `os.walk(..., onerror=...)` and refuses the package when there is one.
2. Tests go in their own commit (rule of 15 Dec). The test now also has a regular-file case, so a change that stops accepting regular files fails it (council round 2).
3. The posted commit carried a tool `Co-authored-by` trailer, which the rules of 14 Dec forbid. Its 62-character subject is over the repository's 61-character limit in `style-check`. New subject: `qvm-template: allow only regular files and directories`.
4. Rebased on `main` e0746d6.

An earlier rework (lane RESUBMIT-CODE-core-admin-client, revision a6720915) chose the same design. Its transcript isn't on this host, so its code counts as unverified, and every line here was written again in this session. Its live logs were read as input only; this lane ran its own live test.

## Size and shape (C3.1, C3.7, C3.8)

| | files | insertions | non-test lines | test lines | commits |
|---|---|---|---|---|---|
| posted 1657a8a against 9bd168a | 2 | 46 | 14 | 32 | 1 (fix and test together) |
| revision b81ae05..539765f against e0746d6 | 2 | 52 | 21 | 31 | 2 (fix, then test) |

The diff grew by 6 lines. All 7 added non-test lines are the refusal of a directory that can't be listed, a new branch for a failure reproduced with real `tar` as a non-root user and in the live run (C3.8 outcome b). No maintainer commented on size or duplication, so C6.4 doesn't apply. Duplication counts: walks over the extracted tree, 0 on base and 1 on head. The refusal idiom (stderr message, `return False`) appears once on base (the `template.rpm` symlink) and 3 times on head, for two new conditions.

## Considered and not taken

A pre-extraction check of the header's file modes: it checks what the header says, not what `tar` created, and about 20 install tests build headers without that tag. An exception on a listing error: it gives two failure styles in one function. Keeping 1657a8a: it misses the non-root case.

## Noticed, not changed

- `test_300_r4_no_space` (two backup-compatibility classes) errors on `main` and on every commit in the CI container, which can't `sudo mount` a tmpfs. That's a container limit, not this change.
- An `lstat()` error in a directory that can be listed but not searched still raises, as on the posted head. `main()` prints it as `ERROR: ...` and the install stops, so it fails closed without another branch.
