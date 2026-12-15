# QubesOS/qubes-core-admin#1033: skipped

Decision: skipped: maintainers dispute the finding, decision pending. No code work, no council round, no queue item.

Why:
- ben-grande, on the PR, 14 Dec 2026 13:46 UTC (https://github.com/QubesOS/qubes-core-admin/pull/1033#issuecomment-7701030009): "I don't think this analysis is correct. A disposable template private volume shouldn't hold any secrets as it can be the base of multiple disposables, and in case it holds secrets (which it shouldn't), it can also happen even without restoring from paranoid mode." He ends with "These are just some ideas, wait for Marek's input."
- marmarek, on the linked QubesOS/qubes-issues#11414, 14 Dec 2026 10:59 UTC (https://github.com/QubesOS/qubes-issues/issues/11414#issuecomment-7696352602): quotes the issue's expected behaviour, asks "Is it really?" and writes "I'd say currently it works as intended."
- marmarek, on the PR, 14 Dec 2026 15:12 UTC (https://github.com/QubesOS/qubes-core-admin/pull/1033#issuecomment-7703714228): "See my comment in the related issue." So his answer on the PR is the same "works as intended" question, still open to HW42.
- The orchestrator's resume note of 14 Dec 13:46 UTC for this lane says to do no work on #1033.

State read on 14 Dec 2026 13:52 UTC (anonymous GitHub API, saved in live/): open, head 90386348bde9aaaff53fabd5f11452039dc172c1, base main e4f81ba1, 1 commit, +107 -1 in 4 files, no reviews, 2 comments (codecov bot, ben-grande). Read again at 15:33 UTC (live2/): same head, still open, 3 comments (marmarek's added); the issue is open with `needs diagnosis` and no decision. Read a third time at 19:03 UTC (live3/, session 4): nothing new on the PR or the issue.

What this means for the PR: the question the maintainers raised is whether the behaviour is a bug at all, so the code is not revised before they decide (qubes-code-quality C6.3: their design wins; AGENTS.md: never argue). If they decide it works as intended, the PR is closed by a judge with a short note; if they ask for another design (ben mentions a `prohibit-start` feature), that is a new implementation task with its own plan and council.

Not done here on purpose: no shape round, no FACTS.md, no bundle. The pending body edit queued by another lane (JUDGE-QUEUE/items/TIGHTEN-POSTS-20261214-r09-QubesOS-qubes-core-admin-1033.json) is not mine to change; its own note says to skip the edit once a human has replied, which is now the case.

Read a fourth time at 21:08 UTC (`reread-2108/` in the lane dir): the PR is closed, not merged, since 19:28:23 UTC. Our own account closed it with a one-sentence reply (https://github.com/QubesOS/qubes-core-admin/pull/1033#issuecomment-7711245284) that also announces closing QubesOS/qubes-issues#11414. So the pending decision is made, and nothing is left to do for this PR in this lane. The head is still 90386348.

Written by Claude Fable 5.2 (session 3, 15:34 UTC; the 19:03 and 21:08 lines added in session 4).
