# EXP-INPUT-DIV-XORG-X11-01: Cross-Domain Live Physical Key-State Leakage via `XQueryKeymap()` and `MSG_KEYMAP_NOTIFY`

## Security Grounds (Qubes OS Threat Model)
- **Attacker:** Any untrusted AppVM or DispVM. Exploitation requires **only an unprivileged X11 client** inside a stock `fedora-44-xfce` AppVM (using standard `XQueryKeymap` + `XTestFakeKeyEvent` against the guest's own `:0` Xorg server), or direct vchan inspection if the attacker has root in the qube.
- **What the attacker controls:** Creating, mapping, configuring, and unmapping normal or small (`<= 90%` workarea, e.g. `30x30`) `override_redirect` X11 windows inside their own qube, plus querying local guest X11 key state.
- **Boundary crossed:** Cross-domain keyboard confidentiality (`dom0` -> untrusted qube, and focused higher-trust qube such as `vault` -> unfocused untrusted qube). The Qubes OS GUI virtualization architecture states that *"keyboard and mouse events are passed to AppVM only if a window belonging to this AppVM has focus. AppVM has no way to get information on keystrokes fed to other AppVMs."* Calling `XQueryKeymap(g->display, keys)` in `dom0` and forwarding the full 256-bit physical key bitmap (`MSG_KEYMAP_NOTIFY`) violates this invariant.
- **Precondition & live demonstration:** **Default Qubes OS 4.3.2** (`qubes-gui-daemon-4.3.21-1.fc41`, `qubes-gui-agent-4.3.21-1.fc44`, `xfwm4-4.18.0-4.fc41` with stock `click_to_focus=true`, `override_redirect="allow"`, KSM off on bare-metal `amd1bm`, `boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`). Demonstrated deterministically across six live sub-scenarios without stealing keyboard focus from `dom0` or `e2e-x11-vic`.

## Root Cause in Source (`QubesOS/qubes-gui-daemon` & `QubesOS/qubes-gui-agent-linux`)

### 1. Host side (`qubes-gui-daemon` `v4.3.21` `89e98a401e7d`, `gui-daemon/xside.c`; also `main` `4d8c2519ec70`)
`qubes-guid` queries the global `dom0` Xorg physical keymap via `XQueryKeymap(g->display, keys)` (which in Xorg `ProcQueryKeymap` reads `inputInfo.keyboard->key->down`, independent of window focus and independent of active `XGrabKeyboard` grabs) and writes the raw 32-byte (256-keycode) bitmap to the qube as `MSG_KEYMAP_NOTIFY` at three call sites:
1. **`process_xevent_crossing()` (`xside.c:2229-2241` in `v4.3.21`; `L2483-2495` in `main`):**
   - Fires on **every** `EnterNotify` delivered to any window of the qube.
   - Has **no `ev->focus` check**: fires even when keyboard focus belongs to `dom0` or another qube (`vault`).
   - Has **no `ev->mode == NotifyNormal` check**: fires on `NotifyGrab` and `NotifyUngrab` (such as when `xfce4-screensaver` unlocks while the pointer sits over a normal background window of the qube).
   - Fires when an untrusted qube maps/moves/unmaps a small `override_redirect` window underneath a **completely stationary** `dom0` mouse pointer while the user is typing into another focused window, including while a `dom0` client holds an active `XGrabKeyboard` (unless `dom0` also holds `XGrabPointer` with `owner_events=False` or covers the screen above `override_redirect` windows).
2. **`process_xevent_focus()` (`xside.c:2281-2302` in `v4.3.21`; `L2535-2556` in `main`):**
   - Fires on `FocusIn` (`NotifyNormal` or `NotifyWhileGrabbed`), sending all keys still physically depressed at the instant focus enters the qube.
3. **`process_xevent_xembed()` (`xside.c:2708-2715` in `v4.3.21`; `L2962-2969` in `main`):**
   - Fires on `XEMBED_FOCUS_IN` for docked tray icons.
4. **Interaction with `events_max_delay` (`process_xevent()`, `xside.c:2950-2967` & `ebuf_queue_xevent()`, `L2800-2835`):**
   - When `events_max_delay > 0` (up to `5000` ms, added in PR #149 to cloak keystroke biometrics), `EnterNotify` and `FocusIn` are queued in `ebuf` and `process_xevent_crossing()` / `process_xevent_focus()` runs only when the delayed event is **flushed**. Because `XQueryKeymap(g->display, keys)` is called at flush time rather than never exposing `dom0`'s raw keymap, a brief pointer crossing that already left the qube window samples `dom0` keystrokes typed up to `events_max_delay` ms **after** the pointer returned to `dom0`.
5. **Modifier bitmask on unfocused crossing/motion (`xside.c:2254`, `2271`):**
   - `process_xevent_crossing()` and `process_xevent_motion()` also copy raw `ev->state` (modifier + button mask) into `MSG_CROSSING` and `MSG_MOTION` even when the qube window is unfocused.

### 2. Guest side (`qubes-gui-agent-linux` `v4.3.21` `a7528d157abe`, `gui-agent/vmside.c:2231-2246`)
In a stock Linux AppVM, `handle_keymap_notify()` reads the 32-byte `remote_keys` bitmap from vchan, reads `local_keys` from the guest Xorg via `XQueryKeymap`, and for each keycode `0..255` executes:
`if (!bitset(remote_keys, i) && bitset(local_keys, i)) feed_xdriver(g, 'K', i, 0);`
Because `remote_keys` contains `1` bits for every key physically held in `dom0` (even keys typed into `dom0` or `vault`), `handle_keymap_notify()` selectively **skips** releasing any keycode currently held in `dom0` while releasing all other locally armed keycodes. An unprivileged X11 client inside the AppVM that locally marks candidate keycodes down via `XTestFakeKeyEvent(KeyPress)` (affecting only the guest's virtual Xorg) and then inspects `XQueryKeymap` after `EnterNotify` observes the exact set of keycodes physically depressed in `dom0` or another focused qube.
(If the attacker has root in the AppVM, reading `MSG_KEYMAP_NOTIFY` from vchan yields the 32-byte `dom0` bitmap directly without `XTest`.)

Other guest agents also receive the raw 32-byte `MSG_KEYMAP_NOTIFY` payload over vchan:
- `qubes-gui-agent-wayland` (`cbits/qubes_input.c:630-657`) copies the full 32-byte bitmap into `backend->keymap`.
- `qubes-gui-agent-xen-hvm-stubdom` (`gui-agent-qemu/qubes-gui.c:391-408`) reads `remote_keys[32]` in the stubdomain and injects PS/2 key-down events into the HVM guest for `is_simple_modifier_key(i)` whenever `remote != local`.
- `qubes-gui-agent-windows` (`gui-agent/vchan-handlers.c:111-159`) receives `remoteKeys[32]` in user-space `qubes-gui.exe`.

## Live Bare-Metal Verification Summary (`amd1bm`, KSM=0)
Host: `amd1bm`, `boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`, `Qubes release 4.3.2 (R4.3)`, Xen `4.19.6`, `dom0` kernel `6.18.66-2.qubes.fc41.x86_64`, `/sys/kernel/mm/ksm/run = 0`, `qubes-gui-daemon-4.3.21-1.fc41.x86_64`, `xfwm4-4.18.0-4.fc41.x86_64`, `xfce4-screensaver-4.18.4-5.fc41.x86_64`, `xorg-x11-server-Xorg-21.1.23-3.fc41.x86_64`. Guest throwaway qubes (`fedora-44-xfce`, `netvm=""`): `e2e-x11-obs` (untrusted observer, unprivileged UID 1000 Python Xlib probe) and `e2e-x11-vic` (focused target qube), `qubes-gui-agent-4.3.21-1.fc44.x86_64`.

| Test ID | Scenario (Unprivileged X11 Client in `e2e-x11-obs`, Armed `[38,56,45,50,37,36]`) | Active Focus Owner | Key Held in `dom0` | `e2e-x11-obs` Observed `remaining_down` | Focus Stolen? |
|---|---|---|---|---|---|
| `1A0_control` | Pointer crosses unfocused `obs-normal` (negative control) | `vic-target` (`e2e-x11-vic`) | `[]` (none) | `[]` | No (`vic-target`) |
| `1A1_vic_hold_a38` | Pointer crosses unfocused `obs-normal` | `vic-target` (`e2e-x11-vic`) | `[38]` (`a`) | **`[38]`** | No (`vic-target`) |
| `1A2_dom0_hold_shift_k` | Pointer crosses unfocused `obs-normal` (Run 1, non-mod armed) | `dom0-secret-target` (`dom0`) | `[50, 45]` (`Shift_L+k`) | **`[45]`** | No (`dom0-secret-target`) |
| `1B_control_none` | Stationary pointer in `vic-target`; `obs` maps/unmaps `30x30` OR popup | `vic-target` (`e2e-x11-vic`) | `[]` (none) | `[]` | No (`vic-target`) |
| `1B_hold_a38` | Stationary pointer in `vic-target`; `obs` maps/unmaps `30x30` OR popup | `vic-target` (`e2e-x11-vic`) | `[38]` (`a`) | **`[38]`** | No (`vic-target`) |
| `1B_hold_b56` | Stationary pointer in `vic-target`; `obs` maps/unmaps `30x30` OR popup | `vic-target` (`e2e-x11-vic`) | `[56]` (`b`) | **`[56]`** | No (`vic-target`) |
| `1B_hold_k45` | Stationary pointer in `vic-target`; `obs` maps/unmaps `30x30` OR popup | `vic-target` (`e2e-x11-vic`) | `[45]` (`k`) | **`[45]`** | No (`vic-target`) |
| `1B_dom0_control` | Stationary pointer in `dom0`; `obs` maps/unmaps `30x30` OR popup | `dom0-secret-target` (`dom0`) | `[]` (none) | `[]` | No (`dom0-secret-target`) |
| `1B_dom0_hold_a38` | Stationary pointer in `dom0`; `obs` maps/unmaps `30x30` OR popup | `dom0-secret-target` (`dom0`) | `[38]` (`a`) | **`[38]`** | No (`dom0-secret-target`) |
| `1D_shift50` | Stationary pointer in `dom0`; `obs` maps/unmaps `30x30` OR popup | `dom0-focus-anchor` (`dom0`) | `[50]` (`Shift_L`) | **`[50]`** (+ `MSG_CROSSING` `state=1`) | No (`dom0-focus-anchor`) |
| `1D_ctrl37` | Stationary pointer in `dom0`; `obs` maps/unmaps `30x30` OR popup | `dom0-focus-anchor` (`dom0`) | `[37]` (`Control_L`) | **`[37]`** (+ `MSG_CROSSING` `state=5`) | No (`dom0-focus-anchor`) |
| `1D_shift50_ctrl37_a38` | Stationary pointer in `dom0`; `obs` maps/unmaps `30x30` OR popup | `dom0-focus-anchor` (`dom0`) | `[50, 37, 38]` (`Ctrl+Shift+a`) | **`[38, 50, 37]`** | No (`dom0-focus-anchor`) |
| `3B_XGrabKeyboard_only` | `dom0` holds active `XGrabKeyboard(owner_events=False)`; `obs` maps `30x30` OR popup | `dom0-focus-anchor` (grabbed) | `[45]` (`k`) | **`[45]`** (bypasses `XGrabKeyboard`) | No (grab stayed on `dom0`) |
| `3B_XGrabKbd_AND_Ptr` | `dom0` holds `XGrabKeyboard` + `XGrabPointer(owner_events=False)` (control) | `dom0-focus-anchor` (grabbed) | `[45]` (`k`) | `[38,56,45,50,37,36]` (no `MSG_KEYMAP_NOTIFY` sent) | No |
| `1C_locked_normal_win` | `xfce4-screensaver` locked; pointer moved across normal `obs-w1` below lock | `xfce4-screensaver` (`0x260001c`) | `[45]` (`k`) | `[38,56,45,50,37,36]` (no `MSG_KEYMAP_NOTIFY` sent) | No |
| `1C2_while_locked_or` | `xfce4-screensaver` locked (stock `4.3.21` without open PR #201); `obs` maps `30x30` OR popup | `xfce4-screensaver` (`0x260001c`) | `[45]` (`k`) | **`[45]`** (mitigated once PR #201 stacks OR below lock) | No |
| `1C2_unlock_ungrab` | `xfce4-screensaver` deactivated while pointer over normal `obs-normal` (`NotifyUngrab`) | Unlock transition | `[36]` (`Return`) | **`[36]`** (`vmside` drops `NotifyUngrab` crossing *after* keymap sync) | No |
| `1E_ebuf_400ms` | `gui-events-max-delay=400`: pointer enters & leaves unfocused `obs` *before* keypress; key `38` pressed in `dom0` 40 ms after leave | `dom0-ebuf` (`dom0`) | `[38]` pressed *after* pointer left `obs` | **`[38]`** (sampled at 400 ms `ebuf` flush time) | No (`dom0-ebuf`) |
| `1C1_focusin` | Focus switched from `vic-target` to `obs-normal` while key `56` held | `obs-normal` (newly focused) | `[56]` (`b`) | **`[56]`** | Intentional focus switch |

## Recommended Remediation Direction (In Words Only — For Future Claude Code-Writer Lane)
*(Note: Per Gemini lane rules, no patch diff or submitted prose is written in this finder lane.)*

1. **Track per-qube forwarded key state in `qubes-guid` (`Ghandles` in `xside.h` / `xside.c`) instead of exposing raw `dom0` `XQueryKeymap`:**
   - All Linux and Wayland GUI agents use `MSG_KEYMAP_NOTIFY` solely to **release** keys that were previously depressed inside that VM and released while focus was elsewhere (`!bitset(remote_keys, i) && bitset(local_keys, i)`). HVM stubdom and Windows additionally check only standard modifier keycodes (`Shift`, `Ctrl`, `Alt`, `Super`, `AltGr`).
   - Maintain a 32-byte bitmap in `Ghandles` (e.g., `vm_keys[32]`) recording which keycodes `qubes-guid` actually forwarded to this VM via `MSG_KEYPRESS` (`KeyPress` sets bit, `KeyRelease` clears bit).
   - Never send `MSG_KEYMAP_NOTIFY` from `process_xevent_crossing()` when the qube does not hold keyboard focus (or drop `XQueryKeymap` from `process_xevent_crossing()` entirely if `FocusOut` / `FocusIn` already handles stuck-key release; if kept for focused pointer re-entry, guard with `ev->mode == NotifyNormal && ev->focus` and mask `keys[i] &= g->vm_keys[i]`).
   - On `FocusOut` (`process_xevent_focus`), optionally send an all-zero `MSG_KEYMAP_NOTIFY` (and zero `g->vm_keys`) so the VM immediately releases any held keys when it loses focus, eliminating stuck keys without ever reading `dom0`'s live keyboard later.
   - On `FocusIn` / `XEMBED_FOCUS_IN`, intersect `XQueryKeymap` with `g->vm_keys` (or at most the standard non-secret modifier keycodes if intentional modifier carry-over into HVM stubdom on `FocusIn` is desired — maintainers' preference check for council: masking to `g->vm_keys` leaks zero prior `dom0` state, while `handle_keypress` in `vmside.c` already syncs modifiers on the first actual `KeyPress` inside the focused VM).
   - When `events_max_delay > 0` (`ebuf_queue_xevent`), never sample `XQueryKeymap(g->display, ...)` at delayed flush time; capture any permitted state at event arrival time (or send all-zero on `FocusOut`).
   - In `process_xevent_crossing()` and `process_xevent_motion()`, clear keyboard modifier bits from `k.state` when the qube does not currently hold focus so unfocused crossings/motions do not leak `Shift`/`Ctrl`/`Alt`/`Super` timing either.
