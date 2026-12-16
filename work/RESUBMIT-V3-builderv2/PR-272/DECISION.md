# QubesOS/qubes-builderv2#272: decision

Decision: **rewrite**, compared with the PR as it is on GitHub. The code is the rework of 15 Dec (lane RESUBMIT-CODE-builderv2-w2: commit `76864cc2`, tree `02489d35`), which was never pushed. Its bundle holds an older commit (`28019da4`, tree `9079e175`), so I rebuilt the revision from its `revision.diff` and checked the tree. It now goes out as two commits, the fix and then its test. The final tree is unchanged.

Written by Claude Opus 5.5 (lane RESUBMIT-V3-builderv2, 16 Dec 2026). Fable 5.2 access is constrained, so Opus 5.5 writes (user, 15 Dec).

## State of the PR

Read from the GitHub snapshot taken 00:55 UTC, then `git ls-remote` at 02:00 UTC on 16 Dec:
- Open, title `sign_rpm: validate filenames in update-rpmbuildinfo [bug:low]`.
- Head `fix/rpmbuildinfo-validate-filenames` = `5577325734ef9b618207d218a3224f7bf8f7345b`, one commit on `12fc331`, mergeable.
- No review and no comment by a person, only Codecov. Nobody asked for a change, so no reply goes with the revision.
- It fixes qubes-issues#11390 (ours, filed 11 Dec; labels `C: builder`, `P: minor`, `affects-4.3`, `needs diagnosis`, `pr submitted`; no comments).
- Upstream `main` is now `da52b9d`, which changes only `example-configs/qubes-os-main.yml`. `git diff --stat 12fc331 da52b9d -- . ':(exclude)example-configs'` is empty, so the branch stays on `12fc331`. The new test also runs on `da52b9d` (see the lane's `ci/` logs).
- The non-security stop of 14 Dec covers new submissions. This is a revision of an already open PR, which the user asked to bring to the current standard with no pacing (16 Dec).

## Why the PR head can't stay

1. It breaks signing of real builds (C3.3). Its "not a regular file" check makes a listed but missing package fatal. But a buildinfo lists every RPM mock built, and copy-out takes only the names the source stage predicted. dummy-psu 1.0.1-4 for host-fc41 lists `dummy-psu-debugsource`, which copy-out skipped. `main` signs that buildinfo (rc=0; 2 of its 6 listed packages are signed). The PR head fails the sign stage (rc=1). On yum.qubes-os.org, 25 of 1,740 R4.3 buildinfo files list a package that wasn't signed.
2. It parses the section twice (C3.7): its loop runs its own `sed`.
3. It checks beyond the bug (C3.3): dotfiles and symlinks. A dotfile in the build directory can't point outside it, and escaping symlinks are copy-out's job for the Qubes executor.
4. It has no test.

## Owner note (C1.2)

1. Owner: `update-rpmbuildinfo`, the only code that turns names from the buildinfo into paths on the signing host (`"$dir/$name"`).
2. Existing pieces: the script's section extraction (`sed -n '/^Checksums-Sha256:/,/^[^ ]/{ /^ /p}'`), its error idiom (`echo "ERROR: ..."`, then `exit 1`), and the executor's `sanitize_line()` on every output line it logs (`Executor._read_stream`), so printing the rejected name is safe.
3. Siblings: `rpmbuildinfo` writes the section inside the executor. `sign-rpm` signs paths the plugin builds from validated names.
4. Places this patch changes: `update-rpmbuildinfo`, plus one test in `tests/test_scripts.py`.

Duplication count (C3.7):
- The section's `sed` expression: 1 place on base, 1 on head (the PR head had 2).
- `while read` loops over the section: 1 on base, 2 on head. The second is needed because a check inside the hashing loop can't stop the script: that loop runs in a pipe to gpg.

## What changes against the 15 Dec rework

Only the commit split:
1. `sign_rpm: validate filenames in update-rpmbuildinfo` is the script change, +9 -1, ending with `Fixes QubesOS/qubes-issues#11390`.
2. `tests: check file names in update-rpmbuildinfo` is the test, +38. It fails on `main`.

Final tree `02489d356a5b8b83d60e70a7b597a241e9e5987c`, the same tree that was tested.

`git diff --shortstat 12fc331`:
- PR head: `1 file changed, 16 insertions(+)`.
- Revision: `2 files changed, 47 insertions(+), 1 deletion(-)`. The non-test change shrinks from 16 to 10 lines; the test is new. No maintainer asked about size.

## Title and tag

Unchanged: `sign_rpm: validate filenames in update-rpmbuildinfo [bug:low]`. `bug:low` was confirmed by the kind sweep of 14 Dec and its cross-family check: a digest and size of signing-host files only, no secret recovered. Maintainers labelled #11390 `P: minor` with no `security` label.

## Out of scope

`main` silently drops listed packages that are missing from the signed list, because the hashing loop stops at the first missing file. That is a separate non-security bug: tracker note `TRACKER-NOTES.md` of lane RESUBMIT-CODE-builderv2-w2, not this PR.

## Resume, 16 Dec (about 02:55 UTC)

Checked again before going on: the PR head is still `5577325`, upstream `main` is still `da52b9d`, and nobody but Codecov has commented. The highest PR number is #276. fepitre's #275 touches only the installer and its tests, and #276 only the executors, so no other open PR covers #272 (#276 supersedes our #274, which stops as a duplicate).

The decision stays: rewrite against the PR head, using the 15 Dec code unchanged, in two commits. Plan round 1 (GPT 6.3 Astra) chose the same option. Its blocking point asked for checks, not code, and they are recorded in `COUNCIL/RESUBMIT-V3-builderv2-PR-272-plan/round-1/RESPONSES.md`:
- The new test fails on current upstream `da52b9d`.
- The fix-only commit passes `tests/test_scripts.py`.
- The final tree's script and test are byte for byte the files the end-to-end proof ran.

## Per-commit checks (this lane, aws2, 16 Dec 02:14-02:24 UTC)

Lint ran as `.gitlab-ci.yml` runs it, in `fedora:40` (black at `-l80` on `qubesbuilder`, mypy, shellcheck). The `pytest` job targets ran through `./run-tests.sh` in `qubesos-ci:latest` as `gitlab-runner`.

| Tree | `tests/test_scripts.py` | CI `pytest` targets | lint |
|---|---|---|---|
| `12fc331` (base) | 20 passed | 11 failed, 182 passed | black clean, mypy and shellcheck as below |
| `2230c94` fix (tree `8b79ced5`) | 20 passed | the same 11 failed, 182 passed | identical to base |
| `372000e` test (tree `02489d35`) | 21 passed | the same 11 failed, 183 passed | the same findings as base, mypy's two lines in another order |
| `372000e` with the script reverted | 1 failed (the new test), 20 passed | 12 failed | identical to base |
| `da52b9d` (upstream) plus the new test | the new test fails | | |

The 11 failures are executor tests that need Docker or a Qubes disposable. This container has neither. Logs are in this lane's `ci/`.
