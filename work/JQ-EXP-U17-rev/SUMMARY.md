# JQ-EXP-U17-rev: judge summary

Independent maintainer-view, clarity and priority judge for the three EXP-U17-rev queue items, running on Claude Opus 5.5. I wrote none of the lane's texts or code. Finished 2026-12-13T03:56Z. All three items were claimed with mkdir at 03:42Z (aws boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725) and all three are held. No PR, issue, comment, push or fork was made, so log_action.sh had nothing to log and no temporary clone was created. I posted nothing on Matrix and started no subagents.

| Item | Decision | Reason |
|---|---|---|
| EXP-U17-rev-01-qubes-mgmt-salt | held | The finding is confirmed [sec:mid]. The patch still needs one revision: Fable's code review says "needs changes, small" (the commit message must be rewritten). The retry loop is about half the added lines and not needed for a safe fix. The body claims unit tests that aren't in the PR, and doesn't mention that the cleanup change also covers the open user report qubes-issues#10243, which no run exercised. |
| EXP-U17-rev-02-qubes-core-qrexec | held | Fable says "needs changes": two requests still get a file outside the policy directory parsed, and a dom0 admin can no longer re-save a file that has an outside include. As [bug:low] hardening found by code analysis with no user report, rule 7g keeps it in the tracker. We also have 5 open PRs in that repo. |
| EXP-U17-rev-03-sys-gui-gpu | held | Fable says the code is correct, but the [sec:low] claim fails. The proof is policy evaluation only. The prompt is answered by the GUI domain, which Qubes trusts with ask prompts; our own qubes-issues#11367 made this kind of claim and was closed as not applicable. The dom0 choice the patch removes has a legitimate recovery use. As [bug:low] it has no user report (rule 7g). |

## Review provenance

The Fable code review (EXP-U17-fablecr) ran on anthropic/claude-fable-5-2 with no fallback. It reviewed the mechanism, the patch and regressions for all three diffs, and judged neither priority nor security rating. Both earlier security reviews (EXP-U17-ver, EXP-U17-sec2) ran on google/gemini-4-neon. I did the security-rating review that no other model family had done, on Claude Opus 5.5: it confirms 01 at [sec:mid] and does not confirm 03's [sec:low]. None of my records claims that Fable reviewed security impact.

## Gate 4: Matrix inbox

I read /tmp/opencode/completion-20261212/matrix/matrix-inbox.jsonl at about 03:47Z and again at 03:55:45Z. Both times it had 10 rows, the newest from 2026-12-13 00:25:23 UTC. The only rows from invisiblethingslab.com accounts are 4 from @ben on 2026-12-12 (15:29Z and 17:58Z, each logged twice), all before the 00:25 UTC cutoff. No maintainer asked us to stop, pause or slow down. No hold is based on the inbox.

## Records

- /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/held/EXP-U17-rev-01-qubes-mgmt-salt.md
- /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/held/EXP-U17-rev-02-qubes-core-qrexec.md
- /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/held/EXP-U17-rev-03-sys-gui-gpu.md

Each record lists the failed gates, the evidence paths and what would unblock the item. The 01 record has a seven-step revision brief.

## Follow-ups for the orchestrator

- 01 is a [sec:mid] fix waiting on one short revision; schedule a revision lane from the brief in its held record. If that lane reproduces qubes-issues#10243 on 4.3.2, the PR can fix a user report too, and a one-line "Affects 4.3" comment on #10243 may be worth queuing.
- The tracker's proofs/README.md row for 03 still says "PR planned, [sec:low]". Per this review it should say [bug:low], held, no security impact demonstrated. I didn't edit the tracker.
- qubes-ansible's proxy strategy reuses disp-mgmt-<name> qubes the same way (Fable's follow-up note); nobody has analysed it.
