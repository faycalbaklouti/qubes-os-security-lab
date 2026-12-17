skills loaded: qubes-description-quality clear-human-communication qubes-code-quality qubes-submission-council qubes-maintainer-review 2026-12-17T14:15:16Z
2026-12-17T14:42:45Z FINDINGS.md and texts/matrix-reply-ben-2.md written (reply ready to post; fix in progress)
2026-12-17T14:55:47Z reply now asks ben/marmarek: release4.3 PR or revert of #1005
2026-12-17T16:15:47Z reply revised: cherry-picks dropped (qvm-start hangs), cleanup() startup-lock fix proposed, PR or revert question; FINDINGS updated; bare-metal integration rerun in progress
2026-12-17T16:21:04Z texts/matrix-reply-ben-2.md READY TO POST NOW: council OPENQA-UPDATE-20261217-matrix-reply round 2 clean (sha256 3620da67e5734462454aaef567648f16b28ef52cb789698088708ad06aa5690b); it says the dispvm tests are running, results follow in the PR item
2026-12-17T18:44:01Z SUMMARY.md written; PR item OPENQA-UPDATE-20261217-dispvm-pr queued held; texts/matrix-followup-ben.md ready after the reply
skills loaded: qubes-description-quality clear-human-communication qubes-code-quality qubes-submission-council qubes-maintainer-review 2026-12-17T20:49:53Z
guide read: qubes-core-admin 2026-12-17T20:49:53Z
2026-12-17T21:29:56Z INCIDENT on perf2bm: our integration run (qubesd stopped) served Admin API calls of lane ENTRY-XEN-20261217-ver, which created e2e-xenver-watch/victim; our cleanup then destroyed both domains as untracked (21:25:34Z). Logged in perf2bm /root/e2e/SWAP.log with the leftovers (8 LVs, 2 dirs, 2 libvirt definitions, not touched). Session 6 stopped; perf2bm back on signed 4.3.53, rpm -V clean. No more qubesd-stopped runs from this lane on shared hosts.
2026-12-17T21:35:24Z texts/matrix-reply-ben-3.final.md READY (council matrix-reply-3 round 1 clean; READY-ben-3 written)
2026-12-17T21:56:38Z decision council dispvm-v2: r1 blocking (4, answered), r2 clean, choice C (cleanup-lock patch, tree 23f57aaf unchanged; shape review dispvm r3 ship stands)
2026-12-17T21:56:38Z proof page updated (version 4.3.55, respond() cause, in-process check, CPU-limited test_016 runs, corrected rows); PR text council dispvm-prtext-2 r1 clean; queue item updated in place, hold file kept for the orchestrator
