# EXP-INPUT-DIV-WM-01: xfwm4 + qubes-guid shared `_NET_WM_USER_TIME_WINDOW` breaks Xfce Focus Stealing Prevention

## Security Grounds (4 points)
- **Attacker & control:** Any compromised or untrusted AppVM/DispVM with GUI access (`e2e-wmdiv-att`), even after earlier user interaction has populated its `_NET_WM_USER_TIME` with an older timestamp that Xfce's focus-stealing prevention normally blocks.
- **Boundary crossed:** Untrusted qube -> higher-trust qube (`e2e-wmdiv-vault`) keyboard input focus, enabling keystroke diversion and Qubes global-clipboard paste (`Ctrl+Shift+V`) diversion into the untrusted qube.
- **Precondition:** User has enabled Xfce's `prevent_focus_stealing=true` (Window Manager Tweaks -> Focus, keeping default `focus_new=true`), and the victim higher-trust qube either (a) currently has two or more windows open and the user is working in any window other than the first (`v2`, `v3`, ...), or (b) closed any earlier window while keeping another window (`v1`) open. The untrusted qube had any earlier interaction newer than the victim window's frozen cached `user_time`.
- **Demonstrated live (bare-metal Qubes OS 4.3.2, `perf3bm`, `boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `ksm=0`):**
  - Control (`FSP-2`, single dom0 window, older `att` timestamp `273583113`): **0/5** focus steals (`xfwm4` set `_NET_WM_STATE_DEMANDS_ATTENTION` and stacked `att` below `dom0_term`).
  - Trigger A (`FSP-3b`, two open windows `v1` and `v2` in `e2e-wmdiv-vault`, zero windows closed, `att_ut=273932269`, live `vault_ut=273933006..273941447` strictly newer in all 10 trials): `v1` blocked **0/5**, `v2` bypassed **5/5 (100%)**.
  - Trigger B (`FSP-3`, `v2` closed in `e2e-wmdiv-vault`, user actively clicking `v1`, `att_ut=273589934`, live `vault_ut=273590624..273594431` strictly newer in all 5 trials): `v1` bypassed **5/5 (100%)**.

## Affected Packages and Exact Commits
- `qubes-gui-daemon-4.3.20-1.fc41.x86_64` (`QubesOS/qubes-gui-daemon` `4d8c2519ec7037d4cf7199404505418d343e401d`)
- `xfwm4-4.18.0-4.fc41.x86_64` (`QubesOS/qubes-desktop-linux-xfce4-xfwm4` `4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f`, upstream xfwm4 `4.18.0`)

## Root Cause Analysis
Commit `0931476` ("Avoid rogue screen locking", 2021, fixing `#3727`) added `_NET_WM_USER_TIME_WINDOW` support to `qubes-guid`:
1. `mkghandles()` (`gui-daemon/xside.c:775-795`) creates **one** `InputOnly` stub window `g->time_win` per qube (per `qubes-guid` process).
2. `mkwindow()` (`gui-daemon/xside.c:385-389`) sets `_NET_WM_USER_TIME_WINDOW = g->time_win` on **every** managed window created for that qube.
3. `update_wm_user_time()` (`gui-daemon/xside.c:1924-1932`) writes `_NET_WM_USER_TIME` onto that single shared `g->time_win` whenever any `KeyPress` or `ButtonPress` arrives on any window of that qube.

Meanwhile, `xfwm4` 4.18.0 assumes every managed `Client` has its own distinct `user_time_win` (the 1:1 model GTK3 uses, where each toplevel window has its own focus/user-time stub):
- **Bug 1 (Multi-window shadowing, no window close needed):** When `g->time_win` changes `_NET_WM_USER_TIME`, Xorg sends `PropertyNotify` for `g->time_win`. In `xfwm4` `src/events.c:1660`, `handlePropertyNotify()` calls `myDisplayGetClientFromWindow(display_info, ev->window, SEARCH_WINDOW | SEARCH_WIN_USER_TIME)`. In `src/display.c:553-571`, `myDisplayGetClientFromWindow()` iterates `display->clients` and returns on the **first** `Client*` whose `c->user_time_win == ev->window`. `clientGetUserTime(c)` (`src/events.c:1764`) updates only that one `Client`'s cached `c->user_time`. Every other open window (`v2`, `v3`, ...) of the same qube never receives `PropertyNotify` updates, so its `client_focus->user_time` stays frozen at the value read during initial `clientFrame()` (`src/client.c:1822`).
- **Bug 2 (Window-close event unsubscription, freezes even `v1`):** When any window of the victim qube unmaps/closes, `clientUnframe()` (`src/client.c:2086`) calls `clientRemoveUserTimeWin(c)` (`src/netwm.c:1619-1638`), which unconditionally executes `XSelectInput(display_info->dpy, c->user_time_win, NoEventMask)` without checking whether any other managed `Client` still references `c->user_time_win`. `xfwm4` immediately stops receiving `PropertyNotify` events on `g->time_win` for the remaining windows of that qube (including `v1`), permanently freezing `client_focus->user_time` until a brand-new window is framed (which re-runs `clientAddUserTimeWin()`, and even then Bug 1 still leaves the newer window shadowed by `v1`).

When the untrusted qube then maps a new window, `clientFocusNew()` (`src/focus.c:193-203`) compares `TIMESTAMP_IS_BEFORE(c->user_time, client_focus->user_time)`. Because `client_focus->user_time` is frozen at an older timestamp while the untrusted qube's `c->user_time` was read freshly in `clientFrame()` from the untrusted qube's `g->time_win`, `TIMESTAMP_IS_BEFORE` evaluates to `FALSE` and `xfwm4` hands keyboard focus to the untrusted qube.

## Reproduction and Evidence
- Scripts: `scripts/guest_wm_probe.py`, `scripts/wm_focus_diag.py` (`FSP-3`), `scripts/wm_focus_diag_part2.py` (`FSP-3b`).
- Raw logs: `raw-logs/live_wm_audit_results.json` (`fsp_tests.fsp3_shared_time_win_unframe_freeze`), `raw-logs/live_wm_audit_part2.json` (`fsp3b_two_open_windows`).
- Key observed timestamps on `perf3bm` (`ksm=0`):
  - `FSP-3b` (`vault_time_win=0x3e00187`, `att_time_win=0x2000187`, `t_att=273932269`, both `v1` and `v2` open):
    - Focusing `v1` (`vault_live_ut=273933006..273936758`): **0/5** stolen.
    - Focusing `v2` (`vault_live_ut=273937682..273941447`): **5/5** stolen.
  - `FSP-3` (`vault_time_win=0x3e00187`, `t_v1_before_v2_close=273588967`, `v2` destroyed, `t_att_mid=273589934`):
    - Focusing `v1` (`vault_live_ut=273590624..273594431 > 273589934`): **5/5** stolen.

## Fix Specification (for Claude implementation lane — no code written here)
1. **Primary fix in `QubesOS/qubes-gui-daemon` (`gui-daemon/xside.c`, `gui-daemon/xside.h`):** Allocate a dedicated `InputOnly` `time_win` per managed `struct windowdata` (created in `mkwindow()` when `_NET_WM_USER_TIME_WINDOW` is supported and destroyed in `handle_destroy()`), rather than sharing a single `g->time_win` across all windows of a qube. In `update_wm_user_time()`, update `_NET_WM_USER_TIME` on the specific `vm_window->time_win` (and if desired keep a separate per-qube timestamp tracking for newly mapped windows; see `EXP-INPUT-DIV-WM-02`). That matches EWMH's 1:1 `user_time_win` convention used by GTK3 and prevents both Bug 1 and Bug 2 without requiring changes to `xfwm4` or KWin.
2. **Defense-in-depth fix in upstream `xfwm4` (`src/events.c`, `src/netwm.c`):** In `handlePropertyNotify()` for `NET_WM_USER_TIME`, iterate all `Client`s in `display->clients` whose `user_time_win == ev->window` and call `clientGetUserTime(c)` on each; in `clientRemoveUserTimeWin()`, clear `PropertyChangeMask` on `c->user_time_win` only if no other managed `Client` still uses the same `user_time_win`.
