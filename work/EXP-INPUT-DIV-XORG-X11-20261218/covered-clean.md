# Covered-Clean Inventory — `EXP-INPUT-DIV-XORG-X11-20261218`

Host & exact versions audited and live-tested:
- **Bare-metal host:** `amd1bm` (`boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`, `Qubes release 4.3.2 (R4.3)`, Xen `4.19.6`, `dom0` kernel `6.18.66-2.qubes.fc41.x86_64`, KSM `/sys/kernel/mm/ksm/run = 0`).
- **`dom0` packages:** `qubes-gui-daemon-4.3.21-1.fc41.x86_64` (`release4.3` `89e98a401e7d`, also cross-checked against `main` `4d8c2519ec70`), `qubes-gui-dom0-4.3.21-1.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `xfwm4-4.18.0-4.fc41.x86_64` (`4ff19c6e6061`), `xfce4-screensaver-4.18.4-5.fc41.x86_64` (`adabecf721d9`), `xfce4-panel-4.18.6-2.fc41.x86_64`, `xorg-x11-server-Xorg-21.1.23-3.fc41.x86_64` (`4578e5786206`).
- **Guest packages (`fedora-44-xfce`):** `qubes-gui-agent-4.3.21-1.fc44.x86_64` (`release4.3` `a7528d157abe`, `main` `2ff799ab8542`), `xorg-x11-server-Xorg-21.1.26-1.fc44.x86_64`, `xfwm4-4.20.0-3.fc44.x86_64`.

---

## Area 2: Focus-Revert (`RevertToParent`, `RevertToPointerRoot`, `RevertToNone`) & Window Destruction / Unmap / Reparent Races

1. **Focused qube window `MSG_UNMAP` (`XWithdrawWindow`) and `MSG_DESTROY` (`XDestroyWindow`) focus fallback (`xside.c:3644-3660`, `3078-3107` + `xfwm4` MRU stack):**
   - **Checked:** Whether an untrusted qube with two windows (`obs-w1` opened earlier in background, `dom0` window focused after `obs-w1`, then `obs-w2`/`obs-w3` focused) can unmap or destroy its focused window to divert focus to `obs-w1` instead of returning focus to `dom0`.
   - **Result (CLEAN — live `run2_areas23.json` `2A_focus_revert`):** `v4.3.21` commit `a8c4ee7` withdraws unmapped windows cleanly via `XWithdrawWindow`, and `xfwm4` restores focus strictly along its global MRU focus history back to `dom0-focus-anchor` (`0x4000000`, `RevertToParent`), never falling back to the qube's older `obs-w1` window or `RevertToNone`.
2. **`override_redirect` window creation / unmap / destruction while `dom0` holds focus (`xside.c:3582-3640`, `2006-2071`):**
   - **Checked:** Creating, mapping, and destroying an `override_redirect` window while `dom0-focus-anchor` is focused; also checked `v4.3.21` commit `3d72995` (`map_request_pending` + `local_frame_winid` guard in `validate_override_redirect`, `xside.c:2040-2042`).
   - **Result (CLEAN — live `run2_areas23.json` `2A_focus_revert`):** `XGetInputFocus` remained on `0x4000000` (`dom0-focus-anchor`) before, during, and after the `override_redirect` lifecycle. `v4.3.21` blocks toggling `override_redirect` on any mapped, pending-map, or WM-framed window.
3. **Dangling `WM_TRANSIENT_FOR` after parent `MSG_DESTROY` (`check_window_references`, `xside.c:3059-3074`):**
   - **Checked:** Live behavior when a qube destroys `trans-parent` while `trans-child` (`WM_TRANSIENT_FOR = trans-parent`) remains mapped, then destroys focused `trans-child`.
   - **Result (CLEAN for security — live `run2_areas23.json` `2B_dangling_transient_for`):** Confirmed the known code bug (`XDeleteProperty` called on dying `vm_window->local_winid` instead of `iter_window->local_winid`, leaving `0x3a001c4` on `0x3a001c6`, already recorded in `tracker/audit/phase1/gui-daemon.md:112` and `FINDINGS-ENTRY-POINTS-20261217`), and confirmed `xfwm4` treats an unknown/destroyed transient parent XID as `None` and cleanly reverts focus to `dom0-focus-anchor` (`0x4000000`) with no crash or focus hijack. Cross-qube `WM_TRANSIENT_FOR` is impossible because `handle_map` (`xside.c:3601-3609`) resolves `untrusted_txt.transient_for` strictly through the per-VM `g->remote2local` list.
4. **Docked XEmbed tray icon `XSetInputFocus(..., RevertToParent)` (`xside.c:1746-1751`, `3665-3691`):**
   - **Checked:** `qubes-guid`'s only `XSetInputFocus` call (`process_xevent_button` on a docked tray icon on `ButtonPress` with `RevertToParent`).
   - **Result (CLEAN beyond known `#10206`):** `qubes-guid` never calls `XSetInputFocus` from any VM-initiated vchan message (`handle_message` has no focus message from VM to dom0). When a docked tray icon is embedded inside `xfce4-panel`, its X11 parent is the `dom0` panel socket, so `RevertToParent` on icon destruction reverts to the `dom0` panel/WM rather than another qube window. (Click-induced focus retention on the docked tray icon itself was separately confirmed by `EXP-INPUT-DIV-WM-20261218-ver` as duplicate of open `QubesOS/qubes-issues#10206`.)

---

## Area 3: X11 Passive & Active Grab Interactions with `dom0` Security Boundaries

1. **Guest-side `XGrabKeyboard` / `XGrabPointer` / `XGrabKey` vs `dom0` secure clipboard shortcuts `Ctrl+Shift+C` / `Ctrl+Shift+V` (`xside.c:1581-1668`, `1683-1701`):**
   - **Checked:** Whether an untrusted qube holding an active `XGrabKeyboard` inside its guest Xorg can block, delay, or receive keystrokes from `dom0`'s secure copy/paste shortcut (`Ctrl+Shift+C` / `Ctrl+Shift+V`), or whether `CapsLock` (`LockMask`) / `NumLock` (`Mod2Mask`) breaks `SPECIAL_KEYS_MASK`.
   - **Result (CLEAN — live `run2_areas23.json` `3A_special_keypress_vs_vm_grab`):** `qubes-guid` has zero `XGrabKey` / `XGrabButton` calls in `dom0`; instead it intercepts `KeyPress` and `KeyRelease` directly in `process_xevent_keypress -> is_special_keypress` on the `dom0` window *before* writing `MSG_KEYPRESS` to vchan. With an active `XGrabKeyboard` inside `e2e-x11-obs`, `Ctrl+Shift+C` in `dom0` still updated `/var/run/qubes/qubes-clipboard.bin.source` to `e2e-x11-obs` and delivered **0** `KeyPress`/`KeyRelease` events for keycode `54` (`c`) to the guest. `SPECIAL_KEYS_MASK` (`Mod1|Mod3|Mod4|Shift|Control`, `xside.h:66`) deliberately masks out `LockMask` (`CapsLock`) and `Mod2Mask` (`NumLock`), so neither lock state interferes with `Ctrl+Shift+C`/`V`. Paste (`xside.c:1615-1663`) is serialized under `inter_appviewer_lock` and rejects stale XEvent timestamps (`clipboard_file_xevent_time - ev->time < (1U<<31)`).
2. **`dom0` active `XGrabKeyboard` keystroke routing & `xfce4-screensaver` lock grab (`qubes-xfce4-screensaver` patches `0001`..`0003`):**
   - **Checked:** Whether mapping a managed or `override_redirect` window from a qube can break or preempt a `dom0` active `XGrabKeyboard` or `xfce4-screensaver` lock grab to receive `MSG_KEYPRESS` events, or leak input during monitor hotplug (`recreate_windows`).
   - **Result (CLEAN for `MSG_KEYPRESS` routing; `XQueryKeymap` side-channel reported as `EXP-INPUT-DIV-XORG-X11-01`):** Under both `dom0` `XGrabKeyboard` and `xfce4-screensaver --lock`, `0` `KeyPress`/`KeyRelease` events were delivered to `e2e-x11-obs` or `e2e-x11-vic`; focus while locked stayed on `xfce4-screensaver` (`0x260001c`). Patches `0001`–`0003` in `xfce4-screensaver-4.18.4-5.fc41` keep a permanent `7680x4320` popup overlay, move the device grab onto the overlay during `recreate_windows()`, set `XSetInputFocus(None, RevertToNone)` during window recreation, and restore focus on `window_map_event_cb`.
3. **`qrexec-policy-agent` (`qrexec_policy_agent.py:304-339`, `532`) and `qubes-app-menu` (`appmenu.py:368`, `403-408`):**
   - **Checked:** Grab/focus mechanisms in `qrexec-policy-agent` and `qubes-app-menu`.
   - **Result (CLEAN / Known):** `qrexec-policy-agent` uses `set_keep_above(True)` and `FocusStealingHelper` (1-second sensitivity lock disabling OK whenever `Gdk.WindowState.FOCUSED` is lost or regained); `qubes-app-menu` hides itself on `focus-out-event` (`appmenu.py:403`, Note: `GtkLayerShell` calls are Wayland-only no-ops on X11). Visual covering by qube `override_redirect` popups is already tracked upstream in `QubesOS/qubes-issues#6768` and Advisories 90/91.

---

## Area 4: Modifier / XKB / Key-Repeat Desync Across `qube <-> dom0` Focus Transitions

1. **Guest XKB layout, `CapsLock`, stuck-modifier, and `XAutoRepeatOn` isolation from `dom0` and other qubes (`xside.c:4023-4122`, `5108-5116`, `qubes-keymap.sh`, `xf86-input-mfndev/src/qubes.c:442-542`):**
   - **Checked:** Whether an untrusted qube changing its XKB layout (`setxkbmap -layout fr`), locking `CapsLock`, holding `Shift_L` down via `XTest`, or calling `XAutoRepeatOn` can alter `dom0` or another qube's XKB layout, lock state, modifier state, or key repeat.
   - **Result (CLEAN — live `run3_areas45.json` `4A_guest_xkb_isolation`):** `qubes-guid`'s vchan parser (`handle_message`, `xside.c:4059-4121`) accepts zero keyboard/XKB/modifier messages from the VM; keyboard layout sync is strictly unidirectional (`dom0` writes `/qubes-keyboard` / `/keyboard-layout` in QubesDB; guest `qubes-keymap.sh` watches `/keyboard-layout`). After mutating guest XKB to `fr` with `CapsLock` + `Shift_L` + `AutoRepeatModeOn`, switching focus back to `dom0` and `e2e-x11-vic` left `dom0` at `layout: us`, `Caps Lock: off`, and delivered clean unshifted `keycode=38, state=0` (`a`). Inside the guest, `QubesCheckRepeat` (`xf86-input-mfndev/src/qubes.c:541-542`) overrides `checkRepeat` on both the `qubes` slave device and master keyboard so guest `XAutoRepeatOn` cannot cause runaway local key-repeat duplication.
2. **Abrupt window destruction while `Shift_L` is physically held in `dom0` (`xside.c:3078` + `dom0` Xorg core keyboard):**
   - **Checked:** Holding `Shift_L` (`50`) while a qube window is focused, having the qube destroy its focused window mid-keypress (reverting focus to `dom0`), releasing `Shift_L`, and typing into `dom0`.
   - **Result (CLEAN — live `run3_areas45.json` `4B_destroy_while_shift_held`):** `dom0` Xorg tracks physical key state on its own core input device; releasing `Shift_L` after focus reverted to `dom0` produced clean `keycode=38, state=0` with zero stuck modifier in `dom0`.
3. **`dom0` `CapsLock` synchronization into guest (`vmside.c:1908-1960`):**
   - **Checked:** Toggling `CapsLock` ON in `dom0` while `dom0` is focused, then typing `a` (`38`) in `e2e-x11-obs`, then toggling `CapsLock` OFF in `dom0`.
   - **Result (CLEAN — live `run3_areas45.json` `4C_dom0_capslock_sync`):** `handle_keypress()` in `vmside.c` checks `XkbGetState` against `key.state & LockMask` on each `MSG_KEYPRESS` and synthesizes a local `CapsLock` press+release (`keycode 66`) inside the guest when out of sync, without affecting `dom0`.

---

## Area 5: Pointer Warp, Cursor & `sys-gui` / `sys-gui-vnc` Input Routing

1. **Guest `XWarpPointer` and synthetic `MotionNotify` / `Crossing` injection (`vmside.c`, `xside.c`):**
   - **Checked:** Calling `XWarpPointer` and `XTestFakeMotionEvent` inside `e2e-x11-obs` both while `dom0` was focused and while `e2e-x11-obs` was focused.
   - **Result (CLEAN — live `run3_areas45.json` `5A_pointer_warp_isolation`):** `dom0` `XQueryPointer` coordinates remained `[634, 534] -> [634, 534]` and `[194, 254] -> [194, 254]` (0-pixel movement). `qubes-guid` has zero `XWarpPointer` calls and accepts neither `MSG_MOTION` nor `MSG_CROSSING` from vchan.
2. **Cursor glyph bounds and per-window scoping (`handle_cursor`, `xside.c:1543-1576`, `756-766`; `qubes-gui-protocol.h:122-124`):**
   - **Checked:** `MSG_CURSOR` integer bounds and `XDefineCursor` target window.
   - **Result (CLEAN):** `handle_cursor()` enforces `VERIFY(untrusted_msg.cursor < CURSOR_X11_MAX)` (`0x19a == 0x100 + XC_num_glyphs`, `XC_num_glyphs = 154`) or `VERIFY(untrusted_msg.cursor == CURSOR_DEFAULT)`, maps odd indices to `None` (`xside.c:765`), and calls `XDefineCursor` strictly on `vm_window->local_winid` (never `root_win`), so the custom cursor applies only while the pointer is physically inside that qube window.
3. **`force_on_screen` multi-monitor / negative-coordinate clamping (`xside.c:1910-2004`):**
   - **Checked:** Mapping an `override_redirect` window at negative coordinates `(-200, -200, 120, 80)` and checking the known `y < 0 && w + h <= 0` condition (`xside.c:1936`).
   - **Result (CLEAN — live `run3_areas45.json` `5B_force_on_screen_negative_or`):** Fully off-screen left/right/bottom windows (`x + w <= 0`, `x >= root_width`, `y >= root_height`) remain completely off-screen (`return 0`), while negative-`y` windows with on-screen `x` fail restrictive due to `w + h <= 0` being false and get clamped onto `border_y` (`y = 31` below `xfce4-panel`) with their full 2px colored border visible.
4. **`sys-gui` / `sys-gui-vnc` (`qubes-run-x11vnc`, `watch-screen-layout-changes.c`):**
   - **Checked:** `qubes-run-x11vnc` (`appvm-scripts/usrbin/qubes-run-x11vnc`), `xorg-qubes-x11vnc.conf.template`, `sys-gui-vnc.sls`, and `watch-screen-layout-changes.c`.
   - **Result (CLEAN / Covered by prior lane `UNBLOCK-VNC`):** `qubes-guid` inside `sys-gui` / `sys-gui-vnc` uses the exact same `xside.c` protocol boundaries toward client AppVMs, and `qubes-guid`'s global inter-qube clipboard lives in `/var/run/qubes/qubes-clipboard.bin` rather than the GuiVM X11 `PRIMARY`/`CLIPBOARD` selection (so `x11vnc`'s default X11 selection sync inside `sys-gui-vnc` only syncs the VNC viewer with `sys-gui-vnc`'s own local X11 selections, which is expected for the remote GuiVM operator, not uncopied client-qube clipboards). The missing `-localhost` flag on `x11vnc` in `qubes-run-x11vnc` was already audited and tested live by `EXP-U10-ver` / `UNBLOCK-VNC` (`[bug:low]`, held under `qubes-devel` steer because `sys-gui-vnc` defaults to `netvm=""` and drops port 5900 in nftables).
