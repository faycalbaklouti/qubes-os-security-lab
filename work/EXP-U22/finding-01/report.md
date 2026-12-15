# EXP-U22-01: `qubes-guid` `do_shm_update()` assertion abort and `process_xevent_configure()` move loop from stale `_NET_FRAME_EXTENTS`

When a qube maps a normal window (`xfwm4` sets `_NET_FRAME_EXTENTS`), unmaps it (`xfwm4` removes the frame without deleting `_NET_FRAME_EXTENTS`), and maps the same window again with `override_redirect=1`, `moveresize_vm_window()` still subtracts the stale `_NET_FRAME_EXTENTS` values. Moving the window to `-MAX_WINDOW_WIDTH` (`-16384`) or `-MAX_WINDOW_HEIGHT` (`-6144`) aborts that qube's `qubes-guid` process (`SIGABRT`) on the coordinate assertions in `do_shm_update()`, and moving it near the top screen or panel edge triggers up to `3,287` synchronous `ConfigureNotify` / `XMoveResizeWindow` round-trips per message (or an unbounded 61s+ loop when combined with unpatched `QubesOS/qubes-gui-daemon#193`).

## Scope and Threat-Model Classification

- Component: `QubesOS/qubes-gui-daemon` (`qubes-gui-daemon-4.3.20-1.fc41.x86_64`, `/usr/bin/qubes-guid` SHA-256 `dbc928611de9af1ab51e73edc26baab748d7fe9e694e9213d744c93c5fdc2d04`, and `main` `4d8c2519ec7037d4cf7199404505418d343e401d`)
- Severity: `LOW` (non-security per-qube GUI DoS)
- Upstream disposition: `tracker-only (code analysis, no user report; extends tracker Advisory 23 H03-02)`
- Boundary and impact: Guest AppVM -> its own `qubes-guid` instance in `dom0` (or `sys-gui*`). Under the Qubes OS threat model and `EXP-RULES.md`, aborting or stalling only the sending qube's own `qubes-guid` does not cross into `dom0` memory corruption or another qube's windows or clipboard.
- Relation to prior audit items:
  - Tracker Advisory 23 (`H03-02`) documented that stale `_NET_FRAME_EXTENTS` shifts an `override_redirect=1` popup 2 pixels left and over the top XFCE panel, and held that patch from upstream submission as low-impact. Advisory 23 did not identify the `do_shm_update()` `SIGABRT` or the `process_xevent_configure()` feedback loop.
  - Open PR `QubesOS/qubes-gui-daemon#193` prevents setting `override_redirect=1` while a window is still reparented inside a WM frame (which eliminates the unbounded loop variant), and calls `XWithdrawWindow()` on `MSG_UNMAP`. Once withdrawn (`parent == root`), `xfwm4` still leaves `_NET_FRAME_EXTENTS` on `local_winid`, so both the `do_shm_update()` `SIGABRT` and the bounded `125`..`3,287`-step configure storm still reproduce after `#193`.

## Root Cause

1. Shipped `/usr/bin/qubes-guid` (`4.3.20-1.fc41`) is built without `-DNDEBUG` and imports `__assert_fail` (`evidence/shipped.txt`). Commit `eab7a7a9f4ac` added:
   - `gui-daemon/xside.c:2579-2582` (`main`; lines `2327-2330` in `4.3.20`):
     `assert(vm_window->x >= -MAX_WINDOW_WIDTH && vm_window->x <= MAX_WINDOW_WIDTH);`
     `assert(vm_window->y >= -MAX_WINDOW_HEIGHT && vm_window->y <= MAX_WINDOW_HEIGHT);`
2. `handle_create()` (`xside.c:3254-3257`) and `handle_configure_from_vm()` (`xside.c:2382-2385`) clamp guest coordinates to `[-16384, 16384]` and `[-6144, 6144]`.
3. When `moveresize_vm_window()` (`xside.c:2099-2114`) runs on a non-docked window, it unconditionally queries `_NET_FRAME_EXTENTS` on `vm_window->local_winid` and subtracts `frame_extents[0]` (`5` under `xfwm4 4.18.0`) and `frame_extents[2]` (`29` under `xfwm4 4.18.0`), passing `(-16389, -6173)` to `XMoveResizeWindow()`.
4. For an unframed `override_redirect=1` window (`local_frame_winid == 0`), `process_xevent_configure()` (`xside.c:2322-2333`) copies `ev->x` (`-16389`) and `ev->y` (`-6173`) directly into `vm_window->x` and `vm_window->y`. `force_on_screen()` (`xside.c:2169`) returns `0` ("entirely off-screen") because `x < 0 && x + w <= 0` (`-16389 + 50 <= 0`). The next `MSG_SHMIMAGE` or `Expose` calls `do_shm_update()` and aborts `qubes-guid`.
5. When the same window is configured to `(1850, 10)` (`w=50, h=40`), `moveresize_vm_window()` moves it to `(1845, -19)`. `process_xevent_configure()` receives `(1845, -19)`, `force_on_screen()` clamps `vm_window->y = work_y` (`0` or `32`) while keeping `vm_window->x = 1845`, and calls `moveresize_vm_window()`, which moves it to `(1840, work_y - 29)` -> `(1835, work_y - 29)` -> ... until `x + w <= 0`.

## Fix and Verification

`patch/qubes-gui-daemon-f01-main.patch` (and `qubes-gui-daemon-f01-r43.patch` for `4.3.20`) restricts `_NET_FRAME_EXTENTS` subtraction in `moveresize_vm_window()` to `!vm_window->override_redirect && vm_window->local_frame_winid != 0`, validates `act_type == XA_CARDINAL && act_fmt == 32`, always frees any buffer returned by `XGetWindowProperty()`, and deletes stale `_NET_FRAME_EXTENTS` when moving an `override_redirect` window.

Verified in `poc/verify_f01.sh` (`poc/before-after.log`) with real `xfwm4-4.18.0-4.fc41`, `Xvfb`, shipped `shmoverride.so`, and Clang `-Wall -Wextra -Werror -fsanitize=address,undefined`:

| Case (`main` `4d8c251` and `4.3.20`) | Stock | Patched |
|---|---|---|
| `caseA` (`x=-16384, y=-6144` + `MSG_SHMIMAGE`) | `SIGABRT` (`rc=77`) in `do_shm_update()` | `rc=0` |
| `caseB` (`x=-16384, y=100` + `MSG_SHMIMAGE`) | `SIGABRT` (`rc=77`) in `do_shm_update()` | `rc=0` |
| `caseC` (`x=1850, y=10` near top edge) | `125` (`main`) / `116` (`4.3.20`) `XMoveResizeWindow` calls | `1` `XMoveResizeWindow` call (`0` loop iterations) |
| Campaign 61s timeout artifacts (`6e84`, `19f6`, `da26` in `evidence/triage.tsv`) | `rc=70` (`libFuzzer: timeout after 61 seconds`) | `rc=0` in `12-42 ms` |
| Protocol seed regression (`23` seeds) | n/a | `23/23` pass (`rc=0`) |
