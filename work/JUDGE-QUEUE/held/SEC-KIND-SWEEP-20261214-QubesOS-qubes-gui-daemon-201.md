# SEC-KIND-SWEEP-20261214-QubesOS-qubes-gui-daemon-201: held

- Reason (2026-12-14T16:01Z, orchestrator): Waits for the cross-family check SEC-KIND-XFAM (Opus). The orchestrator releases each retitle that check confirms; never apply one before that.
- 2026-12-14T17:57Z SEC-KIND-XFAM verdict (Claude Opus 5.5, cross-family check of the sweep; R/SEC-KIND-XFAM/VERDICTS.md): keep [bug:mid]. The user report behind it, QubesOS/qubes-issues#10465, is triaged P: default without a `security` label. There, marmarek explained that VM-drawn windows can appear above the locker because the guard is reactive, and that the default notification proxy avoids it. The proof shows only the qube's own windows above the locker in some frames (19/2841 blank, 150/2473 animated). Keyboard input stays with the locker, notifications through the proxy did not show, and no spoof that captures input was shown. Do not apply this sweep item; nothing public changed (judge JQ-SECKIND-CLOSE).


Resolved 2026-12-15 (orchestrator): SEC-KIND-XFAM finished; SEC-KIND-XFAM verdict: stay bug, no retitle. Nothing left to do for this item.
