# Covered Clean Surfaces — EXP-INPUT-DIV-WM-20261218

Every attack surface, EWMH/ICCCM property path, stacking/clickjacking vector, and desktop component audited during `EXP-INPUT-DIV-WM-20261218` that held up safely against cross-domain input diversion is listed below with exact package versions, commit hashes, source guards, and live bare-metal verification results (`perf3bm`, `boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `ksm=0`).

## Audited Versions and Commits
- `qubes-gui-daemon-4.3.20-1.fc41.x86_64` (`QubesOS/qubes-gui-daemon` `4d8c2519ec7037d4cf7199404505418d343e401d`)
- `qubes-gui-agent-4.3.21-1.fc44.x86_64` (`QubesOS/qubes-gui-agent-linux` `2ff799ab85421dcbb34a2983c8c4e23dd611fc28`)
- `qubes-gui-common` (`f8237f662f1b8dd66388bad6616b5764be705a14`)
- `xfwm4-4.18.0-4.fc41.x86_64` (`QubesOS/qubes-desktop-linux-xfce4-xfwm4` `4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f`, upstream xfwm4 `4.18.0`)
- `xfce4-settings-qubes-4.2.5-1.fc41.noarch` (`QubesOS/qubes-desktop-linux-xfce4` `ca3b66e8c793c9b0e51f04227128d3a7a83f38fd`)
- `xfce4-screensaver-4.18.4-5.fc41.x86_64` (`QubesOS/qubes-xfce4-screensaver` `adabecf721d96b12d54eaf424821494f25c1ea6f`)
- `qubes-xfdesktop` (`4f22c589b49c2c522c26e8a491c5e2e207997b5b`)
- `qubes-desktop-linux-menu-1.2.11-1.fc41.noarch` (`7d605dea51e9a886a2d2eb10bdb0c91ff8729fad`)
- `qubes-desktop-linux-manager-4.3.26-1.fc41.noarch` (`5c645d07f79f9ec9066492085612fa9ce7ca7a82`)
- `qubes-manager-4.3.25-1.fc41.noarch` (`a12e503d527ddbf4d9214bf6b39f5b1d9ec801d9`)
- `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64` (`af105736920a03d5ad1baa4c0406c67578404d20`)
- `qubes-desktop-linux-i3` (`40bb085eec2b17b49bd18e3fb9315b575a9c53cc`, upstream i3 `4.25.1`) + `qubes-desktop-linux-i3-settings-qubes` (`7eb0a20abfa89356c1dba05ca9576e9ac64811cf`)
- `qubes-desktop-linux-awesome` (`8a1a7933c8448dea953606c31230966f5afa99ae`, upstream AwesomeWM `4.3`)
- `qubes-desktop-linux-kde` (`1d5bd00adbcfd71939a8867058ada39debe83904`, upstream KWin `6.4.4`)

---

## 1. EWMH / ICCCM Focus-Acquisition & Stacking Paths Blocked by `qubes-gui-daemon` Protocol Filtering

All paths below were verified both in source (`qubes-gui-common/include/qubes-gui-protocol.h`, `qubes-gui-agent-linux/gui-agent/vmside.c`, `qubes-gui-daemon/gui-daemon/xside.c`) and **live on bare-metal `perf3bm`** (`raw-logs/live_wm_audit_results.json`):

| Attack path tested | Live result on `perf3bm` | Guard / file:line explanation |
|---|---|---|
| `_NET_ACTIVE_WINDOW` ClientMessage (`source=1 ts=0`, `source=1 ts=0x100000`, `source=2 ts=0x7fffffff`) | **0/3** focus steals | Qubes GUI protocol has **no** `_NET_ACTIVE_WINDOW` message (`qubes-gui-protocol.h:150-185`). `vmside.c:process_xevent_message()` (`1645-1812`) handles only `_NET_SYSTEM_TRAY_OPCODE` and `_NET_WM_STATE`, silently dropping `_NET_ACTIVE_WINDOW`. Even a compromised root agent cannot emit it because `xside.c` never sends `_NET_ACTIVE_WINDOW`. |
| Forged `_NET_WM_USER_TIME` (`0` or future `0x7fffffff`) | **Blocked** (`stub_before == stub_after == 273589934`, `dom0_prop == null`) | `qubes-gui-protocol.h` has no user-time message. `qubes-guid` writes `_NET_WM_USER_TIME` exclusively from dom0 `XKeyEvent`/`XButtonEvent` timestamps (`xside.c:1924-1942, 1984`). Guest writes to `_NET_WM_USER_TIME` inside the VM never cross vchan. |
| `WM_TAKE_FOCUS` / `WM_HINTS.input=0` / `UrgencyHint` | **0/1** background focus steal; `WM_HINTS=null`, `WM_PROTOCOLS=[WM_DELETE_WINDOW, _NET_WM_PING]` | `xside.c:mkwindow()` (`401-404`) hardcodes `WM_PROTOCOLS` to `{WM_DELETE_WINDOW, _NET_WM_PING}` only and never forwards guest `WM_HINTS` (only `WM_NORMAL_HINTS` size hints via `MSG_WINDOW_HINTS`, `xside.c:3530-3604`). |
| `_NET_WM_STATE_DEMANDS_ATTENTION` | **0/1** focus steal, `bg_above_dom0_term=false` | Forwarded via `WINDOW_FLAG_DEMANDS_ATTENTION` (`xside.c:3617-3623, 3712-3719`), which only sets taskbar attention flag in `xfwm4` (`src/netwm.c:594-605`); never transfers focus or raises the window. |
| `_NET_WM_STATE_MODAL` | **0/1** focus steal, `bg_above_dom0_term=false` | Stripped by `vmside.c:flags_from_atom()` (`989-1000`) and `xside.c:handle_wmflags()` (`3617-3623`). Only `FULLSCREEN`, `DEMANDS_ATTENTION`, `MINIMIZE` exist in `MSG_WINDOW_FLAGS`. Thus `xfwm4`'s unconditional modal focus bypass (`src/focus.c:205-208`) is **unreachable** from a qube. |
| `_NET_WM_STATE_ABOVE` | **0/1** focus steal, `bg_above_dom0_term=false` | Stripped by `flags_from_atom()` / `handle_wmflags()`; `dom0_net_wm_state` never receives `_NET_WM_STATE_ABOVE`, so a managed qube window cannot enter `WIN_LAYER_ABOVE_DOCK`. |
| `_NET_WM_STATE_FULLSCREEN` (default `allow_fullscreen=false`) | **0/1** focus steal, `bg_above_dom0_term=false`; converted to `MAXIMIZED_HORZ + MAXIMIZED_VERT` | `xside.c:3634-3646, 3689-3707` converts fullscreen requests to maximize when `g->allow_fullscreen` is false (default), keeping colored borders/titlebar and not stealing focus or raising above `dom0_term`. |
| `ConfigureRequest` with `CWStackMode=Above` (`XRaiseWindow` / move+raise) | **0/2** focus steals, `bg_above_dom0=false` | `MSG_CONFIGURE` (`qubes-gui-protocol.h:221-227`) carries only `(x, y, width, height, override_redirect)` — no `stack_mode` or `sibling`. `xside.c:moveresize_vm_window()` (`2137-2138`) calls `XMoveResizeWindow()` only (no `CWStackMode`), so `xfwm4` `src/client.c:970-989` (`clientActivate` on `CWStackMode=Above`) is **unreachable** from a qube. |
| Cross-domain `WM_TRANSIENT_FOR` (targeting `dom0` window XID) | **Blocked** (`cross_domain_transient_in_dom0=0x0`) | `xside.c:handle_map()` (`3837-3850`) looks up `untrusted_txt.transient_for` in `g->remote2local` (strictly this qube's own windows) and deletes `XA_WM_TRANSIENT_FOR` if absent. Intra-VM `transient_for` works normally (`0x2000217`). |
| `WM_CLIENT_LEADER` group spoofing | **Blocked** (`wm_client_leader_in_dom0=null`) | Not in Qubes GUI protocol; never forwarded to dom0. |
| `WM_CLASS` spoofing (e.g. `xfce4-screensaver` / `Xfce4-screensaver`) | **Blocked** (`wm_class_in_dom0=['e2e-wmdiv-att:xfce4-screensaver', 'e2e-wmdiv-att:Xfce4-screensaver']`) | `xside.c:handle_wmclass()` (`3517-3518`) unconditionally prefixes both `res_name` and `res_class` with `"%s:"` (`g->vmname`), blocking `should_keep_on_top()` spoofing and WM class-rule spoofing. |

## 2. Clickjacking, Transparency, Shape, and Panel-Overlap Guards Verified Clean

| Surface tested | Live result on `perf3bm` | Guard / file:line explanation |
|---|---|---|
| Override-redirect window overlapping top `xfce4-panel` (`y=0..30`, app launcher, taskbar, `qui-*` tray icons) | **Blocked**: requested `(5, 5, 100x25)` clamped to `root_x=5, root_y=31` | `xside.c:force_on_screen()` (`2198-2236`) clamps every on-screen override-redirect window inside `_NET_WORKAREA` (`[0, 31, 1024, 737]`). Qubes cannot cover the `xfce4-panel` bar (`y=0..30`) or its tray icons. |
| Top-offscreen override-redirect (`req 100, -20, 40x15`) | Clamped onto `root_y=31` (safe; benign typo in `xside.c:2177`) | `xside.c:2177` checks `(y < 0 && w + h <= 0)` instead of `(y < 0 && y + h <= 0)`. Because `w > 0 && h > 0`, `w + h <= 0` is always false, so negative-y windows are always clamped into the visible workarea (`y=31`) rather than staying offscreen. Left-offscreen (`-200, 100, 50x50`) stayed offscreen (`root_x=-200`) as intended. Benign fail-safe bug, zero security impact. |
| Transparent / ARGB 32-bit visual (`depth=32`) | **Blocked**: dom0 window has `depth=24` (`CopyFromParent`) | `xside.c:mkwindow()` (`372-379`) always creates dom0 windows with `CopyFromParent` (24-bit opaque root visual), ignoring guest 32-bit ARGB visuals. |
| `_NET_WM_WINDOW_OPACITY = 0` (invisible click-catcher) | **Blocked**: `dom0_or_shape_opacity = null` | Not in Qubes GUI protocol; never forwarded to dom0. |
| `XShape` (`XShapeCombineRectangles` bounding & input shape) | **Blocked**: `bounding_shaped=0, clip_shaped=0` in dom0 | `qubes-gui-daemon` has no XShape support; guest window shapes are never forwarded to dom0. |
| `1x1` override-redirect window click (`(200, 200)`) | Click received by qube, **but `dom0_term` kept keyboard focus (`0x4200004`)** | Override-redirect windows do not receive keyboard focus on click (`xfwm4` ignores them, `qubes-guid` only calls `XSetInputFocus` on `vm_window->is_docked`, `xside.c:2000`). Note: `ButtonPress` does update `g->time_win` (recorded in `EXP-INPUT-DIV-WM-02`). |
| `StatusNotifierItem` (SNI / D-Bus AppIndicator) from qube | **Not exposed across VM boundary** | Qubes has no D-Bus/SNI proxy between domU and dom0; qube tray icons only use legacy X11 `_NET_SYSTEM_TRAY` / `XEmbed` (`xside.c:2962-2985`, `vmside.c:1650-1780`), and `xside.c:handle_configure_from_vm()` (`2422-2429`) forbids docked tray windows from resizing themselves (`22x22` enforced by `xfce4-panel`). |

## 3. Screen Locker (`xfce4-screensaver`) and `xfwm4` / `qrexec` / `xfdesktop` Clean Checks

| Surface tested | Result | Guard / file:line explanation |
|---|---|---|
| `xfce4-screensaver-4.18.4-5.fc41` keyboard focus & grab while locked | **SAFE (live `perf3bm`)**: `focus_while_locked=0x18000f0` (`xfce4-screensaver`), `focus_stolen_by_normal=false`, `focus_stolen_by_or=false`, `att_focus_in_events=[]` | `gs-grab-x11.c:110-128` (`gs_grab_get` -> `gdk_seat_grab` with `GDK_SEAT_CAPABILITY_ALL` / `KEYBOARD`) + Qubes backported patches `0001`–`0003` (`qubes-xfce4-screensaver` `adabecf7`, permanent `7680x4320` overlay + grab move + `XSetInputFocus` on `window_map_event_cb`). Visual popup race on rapid remapping is already tracked in Advisory 43 / `qubes-gui-daemon#201`; no focus/input reaches a qube while locked. |
| `xfwm4` Qubes patches (`0001`–`0009` in `qubes-desktop-linux-xfce4-xfwm4` `4ff19c6e`) | **Clean (source audit)** | All 9 patches touch only window decoration coloring, `_QUBES_LABEL*`/`_QUBES_VMNAME` reading (`src/client.c`, `frame.c`, `mypixmap.c`, `screen.c`, `settings.c`), and `SaveOnExit` (`src/session.c`). None modify `focus.c`, `stacking.c`, or `netwm.c` focus/activation logic. |
| `qubes-xfdesktop` (`4f22c589`) | **Clean (source audit)** | Pure packaging of upstream `xfdesktop-4.18.1` with only a single `sed` changing the default wallpaper path (`xfdesktop.spec.in:42-46`). No custom focus/stacking logic. |
| `qubes-desktop-linux-manager` `gtk3_xwayland_menu_dismisser.py` | **Clean on X11 (source audit)** | `X11FullscreenWindowHackXWayland` activates only when `WAYLAND_DISPLAY` is in `os.environ` (`line 27`); on stock X11 dom0 it returns a no-op stub (`lines 150-153`). |
| `xfwm4` `prevent_focus_stealing=true` against `qrexec-policy-agent` (`_NET_WM_STATE_ABOVE`) | **SAFE (live `perf3bm`, `FSP-4`: `0/3` focus steals)** | Even a fresh untrusted qube (unset `_NET_WM_USER_TIME`) is blocked by `xfwm4` `src/focus.c:175` (`client_focus->win_layer > c->win_layer`) when `prevent_focus_stealing=true`. |
| `xfwm4` `prevent_focus_stealing=true` control with interacted qube (`FSP-2`) | **SAFE (live `perf3bm`, `FSP-2`: `0/5` focus steals)** | When the untrusted qube has an older `_NET_WM_USER_TIME` and the focused victim window is a single-window `dom0` client with a valid newer `user_time`, `xfwm4` blocks focus theft, sets `_NET_WM_STATE_DEMANDS_ATTENTION`, and lowers the qube window below `dom0_term`. |
| `qubes-guid` `EnterNotify` -> `XQueryKeymap()` -> `MSG_KEYMAP_NOTIFY` | **Live `EnterNotify` trigger confirmed (`4` events on stationary pointer while `dom0_term` kept focus); delegated to sibling lane `EXP-INPUT-DIV-XORG-X11-20261218`** | `xside.c:2474-2480` calls `XQueryKeymap()` on every `EnterNotify` even without focus; `vmside.c:2479-2494` only uses it to release stuck keys (`!bitset(remote_keys, i) && bitset(local_keys, i)`), though a root-compromised custom agent inside the qube can read the raw 32-byte `MSG_KEYMAP_NOTIFY` bitmap from vchan. Explicitly audited in depth by sibling lane `EXP-INPUT-DIV-XORG-X11-20261218`; not duplicated as a finding here. |
