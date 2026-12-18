# PRIORITY-QUESTION: Check for netvm loops by walking up the netvm chain

Question for the priority judge: which [kind:priority] tag should the PR carry? Proposal: perf:low.

- What it saves: at load, the netvm loop check of every qube collected all qubes downstream of it, reading netvm on
  every qube for each step (quadratic in the number of qubes). With 316 qubes it was the largest cost left after
  #1046 besides the block extension (#1047's scope); with 16 qubes the gain is negligible (numbers in the proof).
  The netvm and default_netvm setters use the same walk.
- Behaviour change: none; the same loops are found and broken, with the same messages.

Common facts:
- Kind: perf. No functional bug, no security claim; qubesd behaviour is the same apart from the point stated above.
- Requested by a maintainer: ben-grande on QubesOS/qubes-core-admin#1046 (18 Dec 10:14 UTC, "Find other such cases that
  could speed up qubesd start and add them to separate PRs") and on #855 (18 Dec 10:19 UTC, separate PRs for the sort
  key and the one-time entry point scan; "If it saves 0,1s, that is good").
- Who gains: every qubesd start (boot, package updates of qubes-core-dom0, manual restarts) and, for the sort key,
  every Admin API call that lists qubes. The gain grows with the number of qubes except for the entry point scans.
- Precedent: #1046 (our lookups-by-name change) went out as perf:low.
