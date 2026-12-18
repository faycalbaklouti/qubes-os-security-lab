# EXP-INPUT-DIV-WM-04: Clicking a qube XEmbed tray icon in default Xfce traps X11 keyboard focus on the docked tray window (Xfce counterpart to i3 #10206)

## Threat-Model Placement and Severity (Honest Framing)
- **Classification:** **LOW / Functional & UX input-confusion hardening bug (`bug:low`, non-QSB).**
- **Why not high-severity security:** Exploitation requires the user to deliberately click on the untrusted qube's own tray icon (`ButtonPress` on `vm_window->local_winid`); an untrusted qube cannot trigger `XSetInputFocus()` unprompted. In addition, the previously focused `dom0` terminal loses `_NET_WM_STATE_FOCUSED` (`dom0_term_still_has_state_focused: false`), so its titlebar visually unfocuses.
- **Why it still matters:** After clicking (and dismissing/not using) a qube's tray icon (`nm-applet`, `sdwdate-gui`, `blueman-applet`, etc.), X11 input focus remains permanently trapped on the qube's 22x22 docked tray window in `xfce4-panel` while `_NET_ACTIVE_WINDOW` points to `xfce4-panel` (`0xc00003`) — giving no window-level indication which qube is receiving keystrokes. Unlike `QubesOS/qubes-issues#10206` (which reported this on `i3`), our bare-metal run confirms this happens on **default Qubes OS 4.3.2 Xfce (`xfwm4`)** and **persists even with `prevent_focus_stealing=true` and `focus_new=false`**.

## Affected Packages and Exact Commits
- `qubes-gui-daemon-4.3.20-1.fc41.x86_64` (`gui-daemon/xside.c:2000-2005`, commit `bd07e2c`)
- `xfwm4-4.18.0-4.fc41.x86_64` (`src/events.c:1546-1586`)
- `xfce4-panel-4.18.6-2.fc41.x86_64` (`libsystray.so`)

## Root Cause Analysis
In `qubes-gui-daemon/gui-daemon/xside.c:2000-2005`:
```c
if (vm_window->is_docked && ev->type == ButtonPress) {
    /* Take focus to that icon, to make possible keyboard nagivation
     * through the menu */
    XSetInputFocus(g->display, vm_window->local_winid, RevertToParent,
            CurrentTime);
}
```
When the user clicks a docked `Gtk.StatusIcon` / XEmbed tray icon belonging to a qube, `qubes-guid` directly calls `XSetInputFocus()` onto the embedded `22x22` tray window (`0x44001b6` inside `xfce4-panel`'s `GtkSocket`). Because `xfce4-panel` (`0xc00003`) is a `WINDOW_DOCK` client and `0x44001b6` is not a managed `xfwm4` client, `xfwm4` sets `_NET_ACTIVE_WINDOW = 0xc00003` (`xfce4-panel`) and does not restore focus to the previous window when no tray popup is open (nor when a tray popup closes). Every subsequent `KeyPress` sent while `XGetInputFocus() == 0x44001b6` is forwarded by `qubes-guid` as `MSG_KEYPRESS` straight into the qube.

## Reproduction and Evidence (Live Bare-Metal `perf3bm`, `ksm=0`)
- Scripts: `scripts/guest_tray_probe.py` (real `Gtk.StatusIcon` in `e2e-wmdiv-att`), `scripts/wm_focus_diag_part3.py`.
- Raw log: `raw-logs/live_wm_audit_part3.json` (`tray_focus_trap`).
- Observed on `perf3bm`:
  - Docked `Gtk.StatusIcon` local window `0x44001b6` at `root_x=923, root_y=4, 22x22` on `xfce4-panel`.
  - Clicking `(934, 15)` trapped `XGetInputFocus()` on `0x44001b6` with `_NET_ACTIVE_WINDOW = 0xc00003` (`xfce4-panel`) in **4/5 trials**:
    - Stock `FSP=false, focus_new=true`: **2/2** trapped.
    - Hardened `FSP=true, focus_new=true`: **1/2** trapped (trial 4 raced with `xfwm4` restoring `dom0_term`).
    - Hardened `FSP=true, focus_new=false`: **1/1** trapped.
  - Diagnostic `F12` key (`keyval=65481, hw_keycode=96`) delivered to `guest_tray_probe.py` in `e2e-wmdiv-att` in **3/5** immediate drains (queued after trapped clicks in trials 1–3).

## Fix Specification (for Claude implementation lane — words only)
In `qubes-gui-daemon`, avoid leaving `XSetInputFocus()` indefinitely parked on a docked `is_docked` tray icon window after menu interaction ends (for example, revert focus when the qube's tray popup unmaps or when `LeaveNotify`/no mapped popup exists, or use XEmbed focus protocol negotiation instead of unconditional `XSetInputFocus(..., CurrentTime)` on `ButtonPress`). Because this is a non-security UX/hardening issue overlapping `#10206`, keep as tracker note / potential note on `#10206` per current non-security submission policy.
