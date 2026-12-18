# EXP-INPUT-DIV-WM-02: Fresh / non-interacted qube bypasses Xfce Focus Stealing Prevention (unset `_NET_WM_USER_TIME` on `qubes-guid` stub window)

## Security Grounds (4 points)
- **Attacker & control:** Any untrusted or compromised AppVM, DispVM, or autostarted service qube (`sys-net`, `sys-firewall`, `sys-usb`, `sys-whonix`, or any newly started qube) that the user has not yet clicked or typed into since its `qubes-guid` started.
- **Boundary crossed:** Untrusted qube -> `dom0` (active `xfce4-terminal` or other normal-layer `dom0` window) or higher-trust qube (`vault`) keyboard focus / keystroke and clipboard-paste diversion.
- **Precondition:** User has enabled Xfce's `prevent_focus_stealing=true` (keeping default `focus_new=true`), and is typing in an active `WIN_LAYER_NORMAL` `dom0` or higher-trust qube window while a fresh/non-interacted untrusted qube maps a new window.
- **Demonstrated live (bare-metal Qubes OS 4.3.2, `perf3bm`, `boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `ksm=0`):**
  - `FSP-1` (fresh `e2e-wmdiv-att` with `att_time_win=0x2000187`, `initial_att_stub_user_time=null`, active `DOM0-DIAG-TERM` with `prevent_focus_stealing=true`): **5/5 (100%)** focus steals straight from `dom0` `xfce4-terminal`.
  - Control `FSP-2` (immediately after one click on `e2e-wmdiv-att` populated `0x2000187` with `273583113`, then user returned to `DOM0-DIAG-TERM`): **0/5 (0%)** focus steals (`xfwm4` blocked all 5, set `_NET_WM_STATE_DEMANDS_ATTENTION`, and stacked `att` below `dom0_term`).
  - Layer boundary check `FSP-4` (fresh `e2e-wmdiv-att` after restarting its `qubes-guid`, against `qrexec-policy-agent` `"Operation execution"` which sets `_NET_WM_STATE_ABOVE` / `WIN_LAYER_ABOVE_DOCK`, with `prevent_focus_stealing=true`): **0/3 (0%)** focus steals — `xfwm4` `src/focus.c:175` (`client_focus->win_layer > c->win_layer`) blocked the fresh qube before the `user_time` check.

## Affected Packages and Exact Commits
- `qubes-gui-daemon-4.3.20-1.fc41.x86_64` (`QubesOS/qubes-gui-daemon` `4d8c2519ec7037d4cf7199404505418d343e401d`)
- `xfwm4-4.18.0-4.fc41.x86_64` (`QubesOS/qubes-desktop-linux-xfce4-xfwm4` `4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f`)

## Root Cause Analysis
1. In `qubes-gui-daemon/gui-daemon/xside.c:775-795`, `mkghandles()` creates `g->time_win` (`InputOnly` 1x1 window) without initializing `_NET_WM_USER_TIME` on it.
2. `update_wm_user_time()` (`xside.c:1924-1932`) is called only from `process_xevent_keypress()` (`xside.c:1942`) and `process_xevent_button()` (`xside.c:1984`). Until the user clicks or types in a window of that qube, `_NET_WM_USER_TIME` does not exist on `g->time_win`.
3. When such a qube maps a new window, `xfwm4` calls `clientGetUserTime(c)` (`src/netwm.c:1579`). Because `_NET_WM_USER_TIME` is absent, `getNetWMUserTime()` returns `FALSE` and `CLIENT_FLAG_HAS_USER_TIME` remains **unset** (and `qubes-guid` sets no `_NET_STARTUP_ID`, so `CLIENT_FLAG_HAS_STARTUP_TIME` is also unset).
4. In `xfwm4` `src/focus.c:193-203`:
   ```c
   else if (FLAG_TEST (c->flags, CLIENT_FLAG_HAS_STARTUP_TIME | CLIENT_FLAG_HAS_USER_TIME))
   {
       if (TIMESTAMP_IS_BEFORE (c->user_time, client_focus->user_time))
       {
           give_focus = FALSE;
           prevented = TRUE;
       }
   }
   ```
   Because neither flag is set, the check is skipped completely and `give_focus` remains `TRUE`, so `xfwm4` raises the untrusted qube's window and moves keyboard focus to it immediately.

### Secondary Observation: `1x1` Override-Redirect Click Refreshes `_NET_WM_USER_TIME`
In `raw-logs/live_wm_audit_results.json` (`clickjack_tray_screensaver.transparency_shape_and_1x1`), even on an already-interacted qube (where `FSP-2` blocks focus stealing), if a single mouse click lands on a `1x1` `override_redirect=1` window belonging to the untrusted qube, `process_xevent_button()` (`xside.c:1984`) updates `g->time_win` to the current X server timestamp (`273589934 -> 273700637`) even while `dom0_term` keeps keyboard focus (`0x4200004`). Any managed window the qube maps before the user's next click in `dom0` then carries a newer `user_time` than `dom0_term` and bypasses `prevent_focus_stealing=true`.

## Reproduction and Evidence
- Scripts: `scripts/guest_wm_probe.py`, `scripts/wm_focus_diag.py` (`FSP-1`, `FSP-2`, `1x1`), `scripts/wm_focus_diag_part2.py` (`FSP-4`).
- Raw logs: `raw-logs/live_wm_audit_results.json`, `raw-logs/live_wm_audit_part2.json`.

## Fix Specification (for Claude implementation lane — no code written here)
1. In `QubesOS/qubes-gui-daemon`, initialize `_NET_WM_USER_TIME` on the time window at creation (or at `qubes-guid` start) to a valid non-zero timestamp representing daemon startup time (obtained via a zero-length `XChangeProperty` round-trip `PropertyNotify` timestamp, NOT `0`, because `0` triggers EWMH's "never focus initial map" even when the user launches an app intentionally — though note `#8672` `sdwdate-gui` interaction must be tested carefully!). With a daemon-start timestamp (or `1` as a minimal initial value before user input, provided timestamp wraparound is respected), `CLIENT_FLAG_HAS_USER_TIME` is set from the first window onward, so any subsequent user activity in `dom0` or `vault` has a strictly newer timestamp and `xfwm4` blocks unprompted focus steals from autostarted/background qubes when `prevent_focus_stealing=true`.
2. In `process_xevent_button()` (`xside.c:1984`), consider whether clicks on tiny/unfocused `override_redirect` windows should update the qube's `user_time` for future managed windows.
