# U33-F05: `xenvif` unbounded `DISPATCH_LEVEL` spin loops in controller, frontend state waits, and poll DPCs

A compromised NetVM can wedge a Windows guest vCPU at `DISPATCH_LEVEL` (triggering `DPC_WATCHDOG_VIOLATION` / guest hang) by repeatedly signalling the control ring event channel without a matching response ID, stalling backend XenStore state transitions, or firing continuous zero-progress ring events.

- **Affected versions:** Qubes Windows Tools 4.3.0-1 (`xenvif` pin `94853a036fb3`) and upstream `xenvif` `master` (`c042e3b5beb1`); verified not covered by Tu Dinh v2 `00/26`.
- **Attacker & boundary:** Compromised NetVM (`sys-net` / `sys-firewall`) -> Windows guest kernel (`xenvif.sys`).
- **Threat-model classification:** `bug:low` (DoS-only guest kernel hang / watchdog BSOD; `tracker-only`).
- **Root cause:**
  1. `src/xenvif/controller.c:269-311` (`ControllerGetResponse`) checks `MaxTimeout` only inside `if (status == STATUS_TIMEOUT)`, so repeated `event-channel-ctrl` signals reset the wait without checking elapsed time, while holding `Controller->Lock` at `DISPATCH_LEVEL`; `Response.type` is checked only by `ASSERT3U`.
  2. `src/xenvif/frontend.c:1590-1755,2525` (`FrontendWaitForBackendXenbusStateChange`) logs after 120 seconds without updating `*State`, leaving `FrontendClose`/`FrontendPrepare`/`FrontendConnect` looping; unexpected states hit debug-only `ASSERT(FALSE)`.
  3. `src/xenvif/receiver.c:2376` (`ReceiverRingPollDpc`) and `src/xenvif/transmitter.c:3288` (`TransmitterRingPollDpc`) add `Poll()`'s return count (`0` on a stalled ring) to `Count`, never hitting the `Force` unmask threshold.
- **Evidence tier:** Source verification on upstream `c042e3b5beb1`, standalone C model (`h3_xenvif_rx_tx_ctrl.c`: `10000` spins pre-fix -> timeout at `5010 ms` post-fix), and clean EWDK release compilation (`xenvif.sys`).
- **Fix:** Check `MaxTimeout` on every `ControllerGetResponse` iteration and validate `Response.type` in release builds, set `*State = XenbusStateUnknown` on timeout and offline the frontend on unexpected states, and increment `Count` by at least `1` per poll pass in both DPCs (`patches/rfc-xenvif/0002-xenvif-Bound-DISPATCH_LEVEL-waits-in-controller-fron.patch`, authored by `anthropic/claude-fable-5-2`).
