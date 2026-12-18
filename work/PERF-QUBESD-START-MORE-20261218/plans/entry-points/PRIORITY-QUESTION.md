# PRIORITY-QUESTION: Read each entry point group once

Question for the priority judge: which [kind:priority] tag should the PR carry? Proposal: perf:low.

- What it saves: 16 of the 20 reads of all installed packages' metadata per qubesd start (one read per group instead of
  one per Admin API method list and per new class, pool driver or device bus name). About 0.1 s per start at any
  number of qubes on R4.4 (numbers in the proof); on R4.3, which lacks the per-name cache of b02b513c, the same
  reads happen 331 times for 316 qubes.
- Behaviour change: entry points are read once per qubesd process. Every package that adds one today (core-admin
  itself, usb-proxy, gui-daemon, bridge-device) also needs a qubesd restart for its extension or API methods.

Common facts:
- Kind: perf. No functional bug, no security claim; qubesd behaviour is the same apart from the point stated above.
- Requested by a maintainer: ben-grande on QubesOS/qubes-core-admin#1046 (18 Dec 10:14 UTC, "Find other such cases that
  could speed up qubesd start and add them to separate PRs") and on #855 (18 Dec 10:19 UTC, separate PRs for the sort
  key and the one-time entry point scan; "If it saves 0,1s, that is good").
- Who gains: every qubesd start (boot, package updates of qubes-core-dom0, manual restarts) and, for the sort key,
  every Admin API call that lists qubes. The gain grows with the number of qubes except for the entry point scans.
- Precedent: #1046 (our lookups-by-name change) went out as perf:low.
