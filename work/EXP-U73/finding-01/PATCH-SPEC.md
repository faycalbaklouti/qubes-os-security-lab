# PATCH-SPEC: EXP-U73-01 (for Claude writer after EXP-U73-ver verification)

Note: Authored by Gemini 4 Neon (analysis only; no fix code written per 16 Dec rule).

## Problem
In `Kicksecure/sdwdate` (`HEAD` `8bc75a5fcfb5`, shipped `3:28.5-1`), `set_time_using_date()` (`usr/lib/python3/dist-packages/sdwdate/sdwdate.py:538-575`) jumps the system clock forward via `/bin/date --set` and then sleeps 60-180 minutes. On a Whonix-Gateway (`sys-whonix`), a forward jump > 1 hour causes Tor's `circuit_note_clock_jumped` to reset `status/circuit-established` to `0` and expire predicted ports (`GETINFO dormant = 1` despite `DormantTimeoutEnabled 0`). Workstations (`anon-whonix`) then loop on `status/circuit-established = 0` in `onion-time-pre-script` and cannot wake Tor through `onion-grater`.

## Recommended Fix Design (Primary: `Kicksecure/sdwdate` + `Kicksecure/systemcheck` / `helper-scripts`)
1. Owner of the state: `sdwdate` is the component that just jumped the clock on the gateway and already coordinates with Tor via `privleap` (`tor-dormant-check`, `tor-signal-newnym`, `tor-circuit-built-check`).
2. After `set_time_using_date()` steps the clock forward on a gateway (e.g. when `self.new_diff_in_seconds > 100` or unconditionally when `/usr/share/anon-gw-base-files/gateway` exists), trigger Tor to re-establish a circuit before sleeping:
   - Option A (minimal, reuses existing privleap action): invoke `leaprun tor-circuit-built-check` (already authorized for `sdwdate` in `systemcheck`'s `/usr/lib/privleap/conf.d/systemcheck.conf:59-64` and AppArmor-confined!), or a new `tor-signal-active` privleap action sending `SIGNAL ACTIVE` followed by `tor-circuit-built-check`, best-effort (non-fatal if Tor is not installed/running, e.g., on Kicksecure non-Whonix or Workstation).
   - Verify whether `EXTENDCIRCUIT 0` (used by `tor-circuit-built-check`) alone transitions Tor from `dormant=1, circuit-established=0` back to `dormant=0, circuit-established=1` on Tor <version>, OR whether `SIGNAL ACTIVE` is needed first! (Must test live in 3 arms: stock, fixed, reverted.)
3. Alternative / defense-in-depth (design question for maintainers): also consider whether `whonix-gateway` `torrc` or `onion-grater` should change, though keeping `onion-grater` strict (not exposing `SIGNAL ACTIVE` to workstations) and fixing the gateway side in `sdwdate` is cleaner and avoids expanding the workstation-to-gateway control-port attack surface.
4. Tests: separate commit from the fix commit; unit test verifying the post-forward-jump hook runs on gateway after `set_time_using_date` with positive jump and does not fail on non-gateway / Kicksecure hosts. Live 3-arm bare-metal verification (stock / fixed / reverted) on `-12h` and `-2h` with `TestingTorNetwork 0` plus normal-boot regression check.
