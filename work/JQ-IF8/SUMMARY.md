# JQ-IF8: judge for IF8's two qubes-core-admin-client PRs

Judge run 2026-12-13, 01:03-01:35 UTC. Both items passed every quality gate and are held only for spacing. Nothing was posted, pushed or signed, so there is no public action to log.

| Item | Decision | When it can go out |
|---|---|---|
| IF8-qubes-core-admin-client-10960 (qubes-issues#10960, audio after lightdm restart) | held for spacing, re-queued as items/IF8-qubes-core-admin-client-10960-spaced.json | not_before 2026-12-15T00:40Z |
| IF8-qubes-core-admin-client-10313 (qubes-issues#10313, cached xid=-1 in an AudioVM) | held for spacing, re-queued as items/IF8-qubes-core-admin-client-10313-spaced.json | not_before 2026-12-16T00:40Z |

Why spacing: we opened core-admin-client #547/#548 at 00:35 UTC and #546 the day before, and JQ-IF7 scheduled IF7-8188 for 2026-12-14T00:40Z. None of our 9 open PRs in the repo has maintainer activity, and marmarek hasn't answered the user's 00:25 UTC question in the status room. The rule until he does: at most one new PR per QubesOS repo per 24 h.

What the judging found:
- Both issues are user-reported, open, unassigned, with no PR, and IF8 is the only claimant.
- Both fixes are small and sit in the right place. #10960 probes the flock that pacat-simple-vchan already holds on its pidfile. #10313 drops lifecycle-bound cached properties on power events, and the two added events match qubesd's own state.
- Both priorities went down from [bug:mid] to [bug:low]. #10960 needs a lightdm restart, a rare recovery step, and restarting the qube restores audio. #10313 hits only hand-written policies that filter property-reset events; the default sys-audio policy gets them.
- The bodies were rewritten for clarity and accuracy (details in the held records). The main fixes: plain leads; the default-policy statement for #10313; no stock-side claims that were never run; the inconclusive SIGKILL probe cut from the #10960 fold with one sentence explaining why it doesn't count; the #10313 live run described as a release4.3 port (IF8 didn't keep the port or the RPMs); no lab jargon above the folds.
- The independent rerun on aws4 (Python 3.12.3, CI's unittest discover under xvfb) was green. The full suite gives 892 OK on main and 894 OK with each change; each change's new tests fail on main's code; pylint 4.2.0 shows the same messages as on main; the published patches match the lane's.
- Matrix inbox checked at 01:13:58Z and 01:27:22Z: no :invisiblethingslab.com message after 00:25 UTC, and the logger was running.

Files:
- Held records: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/held/IF8-qubes-core-admin-client-10960.md and ...-10313.md
- Judged texts: /srv/qubes-lab/runs/completion-20261212/JQ-IF8/planned/pr-10960-title.judged.txt, pr-10960-body.judged.md, pr-10313-title.judged.txt, pr-10313-body.judged.md
- Evidence: /srv/qubes-lab/runs/completion-20261212/JQ-IF8/evidence/recheck-aws4/ (run.sh, run.log, suite and pylint logs)

Cleanup: the aws4 scratch /var/tmp/jqif8 and the review clones in /srv/qubes-lab/runs/completion-20261212/JQ-IF8/work were removed. No local clone was made.
