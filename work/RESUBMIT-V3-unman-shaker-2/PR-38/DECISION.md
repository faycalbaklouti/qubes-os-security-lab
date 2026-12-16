# unman/shaker#38: decision

**Revise by removal only (after shape round 2).** The posted commit abb38d4 (tree 2e22e0cf) added `</dev/null` to
the logging line of `git/git-qrexec`. The shape round on that tree (round 2, Gemini 4 Neon, verdict `shrink`) showed
that the redirection leaves `; exec cat` and its subshell as dead code: a `cat` that only reads `/dev/null`. I took
that removal and nothing else. The new commit d516f941fb5a1e09fbf183cc61d4d27ee1374057 (tree
3ba53389a23e0e600bc0a2d3478c5cec0d2cb3c7, on `main` 963a992539822518245dfb40533f909e33cac51e) changes line 5 to

    echo $GIT_EXT_SERVICE $2 $3 | tee -a  /home/user/log > /home/user/log2 &

Queue kind: `pr-revision` (force-push of branch `git-qrexec-stdin`, new body, new title = new subject + tag).

Decided and written by Claude Opus 5.5 as code author on 16 Dec 2026 (the writer gate's model while Fable 5.2 access
is constrained; `writer` marker of this lane: `anthropic/claude-opus-5-5`). Every changed line of d516f94 was written
in this session.

## State read

- `git ls-remote` 2026-12-16T07:00Z: `main` 963a992, `refs/pull/38/head` abb38d4 (branch `git-qrexec-stdin` on our
  fork). GITHUB-SNAPSHOT: open, mergeable, 0 comments, 0 reviews, no linked issue, last update 12 Dec 13:42 UTC (ours).
- No maintainer asked for anything, so there is no reply.
- Duplicate check: `docs/submissions.md` lists #38 once (row 258); the JUDGE-QUEUE has no item, held or done record
  for #38. Anonymous GitHub search on 16 Dec: `repo:unman/shaker is:pr` gives #1 (open, a README typo fix), #21
  (closed, merged 2022-12-21, tlaurion) and our #36, #37, #38 (open); `repo:unman/shaker git-qrexec` gives only #36
  and #38; `repo:unman/shaker sys-git` gives #36, #38 and #21. No issue or other PR reports this bug, and only #38
  changes `git/git-qrexec`.

## The problem

`git/git-qrexec` is the `ext::` helper on the client. Line 6 forwards git's input to `qrexec-client-vm`. Line 5, added
by unman in f67aea1 as a copy of line 6 with `tee`, logs the request line in the background, and its copied
`exec cat` reads input too. Under dash that `cat` reads `/dev/null`; under bash it reads the same input as line 6, so
part of the data never reaches sys-git, and clone, pull and push hang or fail on every client whose `/bin/sh` is
bash (all Fedora templates).

## Why this code

1. Owner (C1.2). The stray reader is the `exec cat` on line 5; nothing else in the formula reads git's input except
   line 6, which must. The fix removes that reader.
2. Reuse. No helper exists; the script is two lines.
3. Siblings. Line 6 and the server's `qubes.Git` (our #36) don't change; the two PRs touch different files.
4. One place per idea (C3.7). Readers of git's input: 2 on base (lines 5 and 6), 1 on head. `exec cat`: 2 on base, 1
   on head.
5. Size (C3.1). `1 file changed, 1 insertion(+), 1 deletion(-)` before and after the revision; the line is shorter
   (72 characters, was 98 in abb38d4 and 87 on main). Diff did not grow.
6. Behaviour beyond the fix (C3.3). None: the line now logs on every shell what it logged under dash, the request
   line. `~/log` still gets one line per call.
7. Why not keep abb38d4. The shape critic was right that `</dev/null` neutralised a reader instead of removing it;
   the deletion leaves no dead code and is a removal from the base line. Rejected alternative: removing the logging
   line (drops unman's log, a change nobody asked for).
8. Commit message. Since the commit is new anyway, the subject now follows unman's `<Component> - <summary>` form
   (209 of 318 subjects on main): `Sys-git - fix clone and push hanging on Fedora clients`. style-check
   `--kind commit-msg`: 0 failures, 0 warnings (`logs/style-commit-msg.txt`). The PR title becomes that subject plus
   `[bug:mid]`.
9. Code origin. abb38d4's line was written by Claude Opus 5.5 (12 Dec, per RESUBMIT-ATTRIB); it is replaced.
   d516f94 was written in this lane by Claude Opus 5.5.

## Tests in their own commits

Nothing to split: one commit, no test, and the repository has no test framework or CI. Checks on main and on the new
tree (`logs/checks.txt` for main and abb38d4, `logs/checks-d516f94.txt`): `sh -n`, `dash -n`, `bash -n` pass;
`shellcheck -s sh` gives the same eight SC2086 notes and nothing new.

## Proof

The tree changed, so the end-to-end proof was run again, with three arms, on Qubes OS 4.3.2 bare metal with the
formula's states (`proof-for-publish/unman__shaker__git-qrexec-stdin/`, logs under `rerun-d516f94/`). The reproducer
with the real file content ran on all three arms too (`logs/stdin-three-arms-aws2.log`). See SUMMARY.md for results.

## Size

`git diff --shortstat 963a992`: `1 file changed, 1 insertion(+), 1 deletion(-)` before (abb38d4) and after (d516f94).
