# U33-F03: `xenvbd` `BlkifRingPoll` unbounded `rsp_prod` DPC loop and timeout-less `__WaitState`

A Xen block backend that advances `rsp_prod` far past `req_prod_pvt` keeps `BlkifRingDpc` looping at `DISPATCH_LEVEL`, and a backend that stalls state transitions keeps `__WaitState` spinning indefinitely at `DISPATCH_LEVEL` while holding `Frontend->StateLock` without clearing its watch `KEVENT`.

- **Affected versions:** Qubes Windows Tools 4.3.0-1 (`xenvbd` pin `db1af4dede92`) and upstream `xenvbd` `master` (`df4cd2c55715`). Checked against upstream commit `c071bbf` ("Force close the frontend if responses have been faked"): `c071bbf` only adds `XENVBD_POISONED` on disable and does not bound `rsp_prod` in `BlkifRingPoll`.
- **Attacker & boundary:** Compromised storage qube (block backend) -> Windows guest kernel (`xenvbd.sys`).
- **Threat-model classification:** `bug:low` (DoS-only guest kernel hang / `DPC_WATCHDOG_VIOLATION`; `tracker-only`).
- **Root cause:** `src/xenvbd/ring.c:1335-1367` (`BlkifRingPoll`) loops while `rsp_cons != rsp_prod` without checking `rsp_prod - rsp_cons > req_prod_pvt - rsp_cons`, and re-reads `rsp->id` and `rsp->status` directly from shared ring memory. `src/xenvbd/frontend.c:428-450` (`__WaitState`) waits with zero timeout at `DISPATCH_LEVEL`, never calls `KeClearEvent(&Event)`, and has no overall timeout.
- **Evidence tier:** Source verification on pin + upstream `df4cd2c55715`, standalone C model (`h2_xenvbd_numqueues_poll.c`: >1,000,000 iterations pre-fix -> `0` steps post-fix), and clean EWDK release compilation (`xenvbd.sys`).
- **Fix:** Bail out when `rsp_prod - rsp_cons > req_prod_pvt - rsp_cons`, load `rsp->id`/`rsp->status` once with `ReadNoFence64`/`ReadNoFence16`, call `KeClearEvent(&Event)` in `__WaitState`, and fail with `STATUS_IO_TIMEOUT` after 120 seconds (`patches/rfc-xenvbd/0003-xenvbd-Bound-BlkifRingPoll-rsp_prod-and-time-out-__W.patch`, authored by `anthropic/claude-fable-5-2`).
