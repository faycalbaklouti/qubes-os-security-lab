# RESUBMIT-CODE-core-agent-linux

| PR | Keep or rewrite | Diff against 573c5c05 | Tests | Proof | Queue item |
|---|---|---|---|---|---|
| QubesOS/qubes-core-agent-linux#704 | Rewrite, option B | Two files: +309/-62 before, +97/-26 candidate | Base 35/35, candidate 37/37. ShellCheck passed on 113 files in each run. Both controls: 2 failures, 2 errors. | Two Fedora 44 RPM builds passed. No live test of the rewrite. | Held, no item created. |

The range test fails on the old tuple shape before it checks a port.
The separate diagnostic reached the intended comparisons and confirmed
the change in both decisions. See PR-704/RECOVERY.md and PR-704/ci-logs/.

Both plan rounds were incomplete. Round 2 has two open blockers. The
writer must correct the range test, then obtain clean review and test
installed packages on Fedora and Debian, including the reverted controls.
The patch and final shape reviews, final FACTS.md and submission bundle
are outstanding. No reply was requested in the reviewed PR snapshot.

Claude Opus 5.5 wrote candidate c3d9c2da. The active recovery model,
openai/gpt-6.3-astra, checked the records, ran the internal diagnostic
and recorded the review dispositions. This lane cannot start another
writer. Resume with Claude Fable 5.1 or Claude Opus 5.5.
