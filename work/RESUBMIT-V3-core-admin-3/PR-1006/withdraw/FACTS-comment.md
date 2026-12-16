# Facts for the comment that withdraws QubesOS/qubes-core-admin#1006

Who reads it: Ben Grande (@ben-grande), Qubes OS developer, reviewing this PR. Mention him once, because he is reviewing.

What he asked on this PR (10 Dec 2026, https://github.com/QubesOS/qubes-core-admin/pull/1006#issuecomment-7596718178), verbatim: "I didn't check the code. Please split the commit into separate ones. - one for the tests before your change - one for the changes you made, including relevant tests. Could you please write the PR description and commit messages instead of making AI do it? It is pretty hard to read those things as it is." His inline question "When does this happen?" about the new-domain check was answered in that thread on 10 Dec; don't answer it again.

What the PR set out to fix: when memory is plentiful, qmemman rewrites nearly every memory target on each meminfo update, and each balance holds qmemman's global lock (QubesOS/qubes-issues#11121). The PR postpones balances that only move surplus memory.

What is already on the PR: the split he asked for was pushed on 10 Dec and announced to him in a comment the same day. The PR has two commits now, 6873d571 (tests that pass on main) and 8b194aea (the change with its tests). Don't say the split is pending or unpushed, and don't tell him again that we split the commits: he has seen it.

What happened since: after the split we kept reworking the change on top of those two commits, and none of that rework was pushed. Each review of the rework found another case where the change leaves a memory target wrong that main's code corrects on the next update, for example a small maxmem change that was never applied, and a qube left above its maxmem after a balance timed out waiting for another qube to give memory back. The reason: main corrects such targets because it counts Xen's free memory when it decides whether to balance, and that is exactly the count the PR removes when memory is plentiful.

Decision: we close the PR without merging so he isn't reviewing a moving target. Changing when qmemman balances needs a design discussion first (for example whether a rate limit should sit in front of the existing check instead of changing what the check counts). Nothing new is pushed; the branch stays as it is.

Where the cases are: one page lists the cases the reviews found, which ones the unpushed rework handles, the one still open with its reproduction, and the rework's diff. Link: PROOF_URL (keep this placeholder exactly; the publisher replaces it).

Don't: apologize at length, recap the PR, explain our process or tools, promise a follow-up PR, or add a model disclosure (it is added afterwards).
