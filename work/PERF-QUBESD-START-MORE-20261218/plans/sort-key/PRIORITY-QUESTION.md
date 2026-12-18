# PRIORITY-QUESTION: Sort qubes by a key instead of comparisons

Question for the priority judge: which [kind:priority] tag should the PR carry? Proposal: perf:low.

- What it saves: each loop over app.domains sorted all qubes through __lt__ (two name reads per comparison); a key
  sort reads each name once. On main this halves the cost of every loop and of the name lookups #1046 removes; once
  #1046 is merged, the rest is smaller (numbers on both bases in the proof). admin.vm.List no longer sorts twice.
- Behaviour change: a RemoteVM named before "dom0" used to compare as both smaller and larger than dom0, so its
  place depended on insertion order; it now sorts after dom0 like every other qube.

Common facts:
- Kind: perf. No functional bug, no security claim; qubesd behaviour is the same apart from the point stated above.
- Requested by a maintainer: ben-grande on QubesOS/qubes-core-admin#1046 (18 Dec 10:14 UTC, "Find other such cases that
  could speed up qubesd start and add them to separate PRs") and on #855 (18 Dec 10:19 UTC, separate PRs for the sort
  key and the one-time entry point scan; "If it saves 0,1s, that is good").
- Who gains: every qubesd start (boot, package updates of qubes-core-dom0, manual restarts) and, for the sort key,
  every Admin API call that lists qubes. The gain grows with the number of qubes except for the entry point scans.
- Precedent: #1046 (our lookups-by-name change) went out as perf:low.
