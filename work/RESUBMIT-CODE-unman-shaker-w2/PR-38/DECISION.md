# unman/shaker#38: rewrite, a removal instead of a redirect

Decision: rewrite the one changed line. Instead of giving the logging pipeline `</dev/null`, remove the subshell and `exec cat` from it, so the line only logs the request line:

```diff
-( echo $GIT_EXT_SERVICE $2 $3; exec cat)| tee -a  /home/user/log > /home/user/log2 &
+echo $GIT_EXT_SERVICE $2 $3 | tee -a  /home/user/log > /home/user/log2 &
```

The commit message is rewritten in the repository's subject style. Hold: non-security, no maintainer request, no queue item.

Written by Claude Opus 5.5 on 15 Dec 2026 (this lane; the writer gate replaced Claude Fable 5.2 while its access is constrained).

## State of the PR (15 Dec 2026, 15:25 UTC)

- https://github.com/unman/shaker/pull/38, open, head `abb38d44d9a1b9a87e1a93890d5b4be7c01e3681` on our fork's `git-qrexec-stdin`, base `main` `963a992539822518245dfb40533f909e33cac51e` (`git ls-remote` at 15:25 UTC).
- One commit, signed, author faycalbaklouti noreply, no trailer. No review, no comment (snapshot of 13:08 UTC).
- Our records: `docs/submissions.md` row 254; proof `proofs/unman__shaker__git-qrexec-stdin` (12 Dec); `RESUBMIT-ATTRIB` names no patch author.

## Owner and duplication (C1.2, C3.7)

- Owner: `git/git-qrexec`, the client end of `qubes.Git`. Line 6 forwards the request line and git's stdin to `qrexec-client-vm`. Line 5 starts a background pipeline that writes the request line to `~/log` and `~/log2`.
- Cause: line 5 copies line 6's `( echo ...; exec cat)`. Under dash the background `cat` gets `/dev/null` and reads nothing. Under bash it reads from git's stdin and takes bytes that line 6 should forward, so clone, pull and push hang or fail.
- Places the change touches: line 5 only. `git grep -E 'exec cat|/home/user/log'` on main finds only lines 5 and 6. "Subshell with `exec cat`": 2 places on main, 1 with the change (line 6, which needs it).

## Why rewrite

- The PR's version (`... exec cat) </dev/null | tee ...`) keeps a `cat` whose only input is end of file: a line a maintainer would have to ask about (C0.1, C2.4). Both valid critics of round 1 chose the removal (GPT 6.3 Astra, Gemini 4 Neon).
- The removal leaves exactly what Debian clients log today: one request line per call in `~/log`, the last request line in `~/log2`. Nothing else changes; the trailing `&` stays (making the write synchronous is beyond the bug, C3.3).
- Rejected: deleting the logging line (removes the maintainer's debug log, which he keeps in this formula; `git/qubes.Git` starts with `exec 2>/tmp/log2`).

New subject: "Sys-git - fix git hanging on clients where /bin/sh is bash" (58 characters; unman's subjects for this formula start "Sys-git - ", e.g. https://github.com/unman/shaker/commit/f67aea1). The PR title becomes that subject plus `[bug:mid]`.

Commit message revised on 15 Dec 16:59 UTC (commit `7f0499438a511a6a5c321ee18df539be7c1357c7`, same tree `3ba53389`). The body no longer calls the client qubes "Fedora templates", and its second paragraph grounds the change in what dash clients already do. Both points came from Gemini 4 Neon in the stopped round 2 (`round-2-stopped/RESPONSES.md`).

## Size (C3.1, C6.4)

`git diff --shortstat 963a992`: before (abb38d44) `1 file changed, 1 insertion(+), 1 deletion(-)`, after (7f049943, the tree of 2020c198) the same; the new line has 72 characters (84 on main, 96 on the PR head). No tests in the repository.

## Scope note (C0.2)

Non-security: the impact is failed git transfers, no boundary is crossed. Found by running the formula, not reported by a user (issues checked 15 Dec). The PR was opened on 12 Dec; this lane brings it in line with the 14 Dec rules. unman/shaker#36 (ours, another lane) changes only `git/qubes.Git`; the two PRs don't touch the same file.
