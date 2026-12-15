Per-connection variant, built during the review and not recommended.

It tracks HSFETCH per control connection and forgets the address at the first RECEIVED or FAILED.
It closes more of the "watch a chosen address" residual than corrected-hsdesc-fix.diff, but:
- it drops HS_DESC_CONTENT for the client own lookups (probes P10b, P10c fail), which works today
  with a profile that allows that event;
- a second connection of the same qube no longer sees the lookup result (lane harness 27/28);
- lookups a client never gets a result for stay recorded until the connection closes.
Logs of the lane harness and the review probes for this variant are next to this file.
