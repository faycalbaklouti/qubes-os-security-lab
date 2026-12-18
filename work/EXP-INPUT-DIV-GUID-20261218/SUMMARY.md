# EXP-INPUT-DIV-GUID-20261218 — Defensive Audit of `qubes-gui-daemon` Focus & Input Protocol

## Executive Summary

Audited `qubes-gui-daemon` (`v4.3.21` shipped on `amd1bm`, `origin/main` `cd07ead`), `gui-daemon/trayicon.c`, `shmoverride/shmoverride.c`, `qubes-gui-common` (`f8237f6`), and `MSG_KEYMAP_NOTIFY` consumers across all four Qubes GUI agents (`qubes-gui-agent-linux` `2ff799a`, `qubes-gui-agent-wayland` `f1d8c10`, `qubes-gui-agent-windows` `e32cf3a`, `qubes-gui-agent-xen-hvm-stubdom` `9c7c030`), followed by live raw-vchan protocol conformance checks on bare-metal Qubes OS 4.3.2 (`amd1bm`, `boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`, `KSM=0`, untouched `qubes-gui-daemon-4.3.21-1.fc41.x86_64`).

**Key outcomes:**
1. **`GUID-01` (Confirmed live security finding, proposed `sec:mid`; CONSOLIDATE with sibling `EXP-INPUT-DIV-XORG-X11-01`):** `qubes-guid` calls `XQueryKeymap(g->display, keys)` on the dom0 Xorg display and transmits the unfiltered 32-byte (256-bit) global physical keyboard state bitmap as `MSG_KEYMAP_NOTIFY` on every `EnterNotify` (`origin/main` `xside.c:2489-2495`, `v4.3.21` `xside.c:2235-2241`) without checking `ev->focus` or whether this qube ever received the held key, as well as on `FocusIn` (`2550-2556` / `2296-2302`), `XEMBED_FOCUS_IN` (`2962-2969` / `2710-2716`), and at dequeue time when `events_max_delay > 0` (`3208-3217` / `2954-2963`). Independently reproduced live on `amd1bm` across 6 raw-vchan checks (`G1A`–`G1F`) against both a focused dom0 window and a focused higher-trust qube (`e2e-guid-vic`). Sibling track `EXP-INPUT-DIV-XORG-X11-20261218` (completed 2026-12-18 11:01 UTC) independently found and reproduced this same defect as `EXP-INPUT-DIV-XORG-X11-01`; **both tracks should be merged into a single verification and Claude fix lane — do not file duplicate issues or PRs.**
2. **`GUID-02` (Confirmed live non-security bug, `bug:low`, tracker-only):** `check_window_references()` (`origin/main` `xside.c:3323`, `v4.3.21` `xside.c:3069`) calls `XDeleteProperty(g->display, vm_window->local_winid, XA_WM_TRANSIENT_FOR)` instead of `iter_window->local_winid`, leaving a dangling `WM_TRANSIENT_FOR` XID on the surviving child window after its parent is destroyed. Cannot cross VM boundaries because XIDs are client-partitioned per `qubes-guid`.
3. **`GUID-03` (Confirmed live non-security bug, `bug:low`, tracker-only):** `handle_wmflags()` (`origin/main` `xside.c:3730`, `v4.3.21` `xside.c:3476`) gates the `_NET_WM_STATE_DEMANDS_ATTENTION` ClientMessage on `if (msg.flags_set & WINDOW_FLAG_DEMANDS_ATTENTION)` instead of `if (flags_all & WINDOW_FLAG_DEMANDS_ATTENTION)`, so `flags_unset` never clears `WINDOW_FLAG_DEMANDS_ATTENTION` on a mapped window.
4. **All other audited `qubes-gui-daemon` focus, stacking, hint, flag, cursor, dock, clipboard, and SHM surfaces verified clean** (or mapped to already-open upstream issues `#6347`, `#6768`, `#4705`, `#7085`, `#10206`, `#10465`, `#9767`, `#2311`, `#3267` and sibling tracks `EXP-INPUT-DIV-WM-20261218-ver` / `EXP-INPUT-DIV-DOM0-TOOLS-20261218-ver`). See `covered-clean.md`.

No `JUDGE-QUEUE` item was created (this is a finder lane running on Google Gemini 4; no fix code, proof README, or public submission text was written).

---

## Verdict Table

| ID | Finding | Security Grounds & Boundary | Precondition | Proposed Tag | Evidence Tier | Disposition |
|---|---|---|---|---|---|---|
| `GUID-01` | Unfiltered `XQueryKeymap()` -> `MSG_KEYMAP_NOTIFY` on unfocused `EnterNotify`, `FocusIn`, `XEMBED_FOCUS_IN`, and delayed `ebuf` release (`gui-daemon/xside.c`) | **Attacker:** untrusted GUI qube (AppVM/DispVM; controls its vchan guest side or unprivileged X11 client per sibling X11 lane). **Boundary:** untrusted qube reads physical keycodes held in **dom0** or a focused higher-trust qube (`vault`). **Shown:** raw `MSG_KEYMAP_NOTIFY` bitmaps carrying exact dom0 and victim-qube keycodes (`a=38`, `b=56`, `c=54`) while target retains X11 input focus (`EnterNotify.focus=0`, zero `FocusIn`, zero `MSG_KEYPRESS`). | **Default Qubes OS 4.3.2** (stock `qubes-gui-daemon-4.3.21`, `xfwm4`, `override_redirect_protection=true`); also works passively on normal managed windows (`G1A`) and is amplified by opt-in `events_max_delay > 0` (`G1E`). | `sec:mid` | Live bare-metal (`amd1bm`, `KSM=0`, 6 checks `G1A`–`G1F`) + source (`v4.3.21`, `origin/main` `cd07ead`, all 4 GUI agents) | **Consolidate with sibling `EXP-INPUT-DIV-XORG-X11-01`** into one verifier + Claude fix lane; nothing queued here |
| `GUID-02` | `check_window_references()` deletes `XA_WM_TRANSIENT_FOR` on `vm_window` instead of `iter_window` (`xside.c:3323` / `3069`) | Non-security: XIDs belong to the same `qubes-guid` X11 client resource base, so a dangling XID cannot alias a dom0 or other-qube window. | Same-VM window destroyed while another window of the same VM has `WM_TRANSIENT_FOR` pointing to it. | `bug:low` | Live bare-metal (`amd1bm`, `C2_transient_for`) + source | Tracker-only (non-security, code analysis; nothing queued) |
| `GUID-03` | `handle_wmflags()` ignores `flags_unset` for `WINDOW_FLAG_DEMANDS_ATTENTION` on mapped windows (`xside.c:3730` / `3476`) | Non-security: UI state flag stays set until focus clears it; does not affect input focus or cross-VM boundaries. | Mapped window clears `WINDOW_FLAG_DEMANDS_ATTENTION` via `MSG_WINDOW_FLAGS`. | `bug:low` | Live bare-metal (`amd1bm`, `C4_window_flags`) + source | Tracker-only (non-security, code analysis; nothing queued) |

---

## Detailed Findings

### `GUID-01` (Consolidate with `EXP-INPUT-DIV-XORG-X11-01`): Unfiltered dom0 `XQueryKeymap()` sent via `MSG_KEYMAP_NOTIFY` on unfocused `EnterNotify`, `FocusIn`, `XEMBED_FOCUS_IN`, and delayed `ebuf` flush

#### Root Cause & Upstream History
- Upstream commit `f6f4595b637f` (`"dom0: send keyboard state before giving focus or sending cursor motion (#366)"`, 2011-10-04) added `XQueryKeymap(g->display, keys)` + `MSG_KEYMAP_NOTIFY` to `process_xevent_crossing()` on `EnterNotify`, in addition to `process_xevent_focus()` on `FocusIn` (and later `process_xevent_xembed()` on `XEMBED_FOCUS_IN`).
- In both shipped `qubes-gui-daemon-4.3.21` and `origin/main` (`cd07ead`):
  - `process_xevent_crossing()` (`origin/main` `xside.c:2489-2495`, `v4.3.21` `xside.c:2235-2241`) unconditionally queries the global dom0 X11 physical keyboard bitmap on every `EnterNotify` and writes all 32 bytes to `g->vchan` without checking `ev->focus`, without checking whether the qube holds input focus, and without masking out keys never delivered to that qube.
  - `process_xevent_focus()` (`origin/main` `2550-2556`, `v4.3.21` `2296-2302`) and `process_xevent_xembed()` (`origin/main` `2962-2969`, `v4.3.21` `2710-2716`) likewise send the unfiltered global bitmap on focus entry.
  - When opt-in keystroke-timing obfuscation (`events_max_delay > 0`) is enabled, `process_xevent()` (`origin/main` `3208-3217`, `v4.3.21` `2954-2963`) queues `EnterNotify`, `FocusIn`, and `ClientMessage` into `ebuf_head` and executes `XQueryKeymap()` at dequeue time (`ebuf_release_xevents()` -> `process_xevent_core()`), sampling live dom0 key state *after* pointer and focus have already left the qube.
- **None of the four Qubes GUI agents require arbitrary non-local key-down bits:**
  - `qubes-gui-agent-linux` (`gui-agent/vmside.c:2479-2494`): only synthesizes key releases for keys already down locally (`!bitset(remote_keys, i) && bitset(local_keys, i)`).
  - `qubes-gui-agent-wayland` (`cbits/qubes_input.c:636-651`): only releases keys already pressed in `backend->keymap.keys` (`if (!old_pressed || is_pressed) continue;`).
  - `qubes-gui-agent-windows` (`gui-agent/vchan-handlers.c:111-155`): only sends `KEYEVENTF_KEYUP` for locally held modifier keys.
  - `qubes-gui-agent-xen-hvm-stubdom` (`gui-agent-qemu/qubes-gui.c:391-408`): releases any locally stuck key (`!remote && local`) and presses only `is_simple_modifier_key(i)` when `remote && !local`; never uses non-modifier key-down bits.

#### Live Bare-Metal Verification on `amd1bm` (Raw Vchan Protocol Captures)
All checks ran on `amd1bm` (`boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`, `KSM=0`, untouched `qubes-gui-daemon-4.3.21-1.fc41`, `xfwm4-4.18.0-4.fc41`, `xorg-x11-server-Xorg-21.1.23-3.fc41`) under `/root/e2e/LOCK.display` using stock `qubes-guid` connected to our raw protocol probe (`vchan_daemon.py`) inside throwaway red qube `e2e-guid-obs`, against a focused dom0 GTK3 window (`DOM0_CHECK_WIN`/`P2`/`P3`) and a focused black qube (`e2e-guid-vic`, `VIC_CHECK_WIN`).

| Check | Precondition & Action | Focus State | Observed Raw Vchan Output in `e2e-guid-obs` | Log File |
|---|---|---|---|---|
| `G1A` (unfocused managed window, no `override_redirect`) | `DOM0_CHECK_P3` focused; key `a` (`38`) held in dom0; pointer moves into unfocused normal window `wid=2049` (`override_redirect=0`) | `dom0_focused_before=true`, `dom0_focused_during=true` (`focus_xid=67108868`) | `seq 89`: `MSG_KEYMAP_NOTIFY` `keys_down=[38]` (`hex=000000004000...`); `seq 90`: `MSG_CROSSING` `EnterNotify` `focus=0`; zero `FocusIn`/`MSG_KEYPRESS` | `raw-logs/protocol_checks_part3.json` |
| `G1B` (stationary pointer + `override_redirect=1` map vs dom0) | `DOM0_CHECK_WIN` focused; pointer stationary at `(700,500)`; key `a` (`38`) held in dom0; `e2e-guid-obs` maps `24x24` OR window `wid=258` at `(690,490)` | `dom0_focused_before=true`, `dom0_focused_during=true` (`focus_xid=60817412`, `dom0_target.jsonl` shows `KeyPress a` with zero `FocusOut`) | `seq 4`: `MSG_KEYMAP_NOTIFY` `keys_down=[38]`; `seq 5`: `EnterNotify` `focus=0`; zero `FocusIn`/`MSG_KEYPRESS` | `raw-logs/protocol_checks_results.json`, `raw-logs/dom0_target.jsonl` |
| `G1C` (cross-qube vs focused `e2e-guid-vic`) | `VIC_CHECK_WIN` (`e2e-guid-vic`) focused; pointer stationary at `(700,500)`; key `b` (`56`) held in `e2e-guid-vic`; `e2e-guid-obs` maps `24x24` OR window `wid=258` | `vic_focused_before=true`, `vic_focused_during=true` (`focus_xid=69206418`, `vic_target.jsonl` shows `KeyPress b` with zero `FocusOut`) | `seq 7`: `MSG_KEYMAP_NOTIFY` `keys_down=[56]` (`hex=0000000000000001...`); `seq 8`: `EnterNotify` `focus=0`; zero `FocusIn`/`MSG_KEYPRESS` | `raw-logs/protocol_checks_results.json`, `raw-logs/vic_target.jsonl` |
| `G1F` (two-key `MSG_CONFIGURE` re-entry, zero pointer movement) | `DOM0_CHECK_P2` focused; pointer stationary at `(700,500)`; `16x16` OR window `wid=1794` shifted onto/off pointer via `MSG_CONFIGURE` while dom0 presses `a` (`38`) then `b` (`56`) | `dom0_focused_key1=true`, `dom0_focused_key2=true` (`dom0_target_p2.jsonl` shows both `KeyPress`/`KeyRelease` with zero `FocusOut`) | `seq 73-74`: `MSG_KEYMAP_NOTIFY` `[38]` + `EnterNotify(focus=0)`; `seq 75`: `LeaveNotify`; `seq 76-77`: `MSG_KEYMAP_NOTIFY` `[56]` + `EnterNotify(focus=0)`; zero `FocusIn`/`MSG_KEYPRESS` | `raw-logs/protocol_checks_part2.json`, `raw-logs/dom0_target_p2.jsonl` |
| `G1D` (`FocusIn` carryover) | Key `a` (`38`) pressed in `DOM0_CHECK_P2` (`t=1797591946.428`), then focus transferred to `e2e-guid-obs` `wid=1793` (`t=1797591946.589`) | Focus moved from dom0 to `e2e-guid-obs` while `a` remained down | `seq 69`: `MSG_KEYMAP_NOTIFY` `keys_down=[38]` delivered immediately before `seq 70` `FocusIn`, though `KeyPress` went only to dom0 | `raw-logs/protocol_checks_part2.json` |
| `G1E` (`events_max_delay=400` deferred `XQueryKeymap`) | Pointer enters `e2e-guid-obs` `wid=2050` with **no keys pressed**, leaves back to `DOM0_CHECK_P3`, and *then* dom0 presses `c` (`54`) while queued `EnterNotify` awaits `ebuf` release | `DOM0_CHECK_P3` focused; pointer already left `wid=2050` before `c` pressed | Trial 0 (`saw_keycode_c=true`): `seq 100` `MSG_KEYMAP_NOTIFY` `keys_down=[54]` (`hex=0000000000004000...`) released ~200-400 ms later with `seq 101` `EnterNotify(focus=0)` | `raw-logs/protocol_checks_part3.json` |

#### Recommended Fix Design (In Words Only, for a Claude Fix Lane)
1. Maintain a per-daemon 32-byte `keys_sent[32]` bitmask in `Ghandles`, setting bit `ev->keycode` when `process_xevent_keypress()` forwards a `KeyPress` to the VM and clearing it when `process_xevent_keypress()` forwards a `KeyRelease`.
2. In a single helper `send_keymap_notify(Ghandles *g, bool include_modifiers)` used by `process_xevent_focus()` (`FocusIn`), `process_xevent_xembed()` (`XEMBED_FOCUS_IN`), and `process_xevent_crossing()` (`EnterNotify`):
   - Call `XQueryKeymap(g->display, keys)` only if at least one bit in `g->keys_sent` is set (or for `FocusIn`/`XEMBED_FOCUS_IN` when syncing standard modifiers for HVM stubdoms, mask to `keys_sent` plus only the modifier keycodes from the X11 modifier map, never arbitrary non-modifier keycodes).
   - For any key not in `g->keys_sent` (and not an allowed modifier on `FocusIn`), force its bit to `0` before sending `MSG_KEYMAP_NOTIFY`. Update `g->keys_sent[i] &= keys[i]` so cleared stuck keys are no longer tracked as held.
   - On unfocused `EnterNotify` (`!ev->focus`), either skip `XQueryKeymap()` when `g->keys_sent` is all zero, or send only `keys[i] & g->keys_sent[i]` (which is all zeros whenever the VM has no stuck key it previously received), completely preventing any key state readout from dom0 or other qubes while preserving stuck-key release for `#366`.
3. Under `events_max_delay > 0`, never query live dom0 key state after a queued `FocusIn`/`EnterNotify` has been delayed past a subsequent `FocusOut`/focus change (or capture the masked keymap snapshot at enqueue time, or mask strictly with `keys_sent` cleared on `FocusOut`).

---

### `GUID-02` (`bug:low`, Non-Security, Tracker-Only): Dangling `WM_TRANSIENT_FOR` in `check_window_references()`
- **Location:** `gui-daemon/xside.c:3323` (`origin/main` `cd07ead`), `xside.c:3069` (`v4.3.21`).
- **Mechanism:** When `vm_window` is destroyed, `check_window_references()` scans `g->wid2windowdata` for any `iter_window` whose `iter_window->transient_for == vm_window`, logs both IDs, and then calls `XDeleteProperty(g->display, vm_window->local_winid, XA_WM_TRANSIENT_FOR)` instead of `iter_window->local_winid` (deleting the property on the window being destroyed rather than the referencing child).
- **Live verification (`C2_transient_for`):** `wid=0x204` mapped with `transient_for=0x203` (`local_winid=0x440018c`). After `MSG_DESTROY` of `0x203`, `xprop -id <0x204> WM_TRANSIENT_FOR` still returned `WM_TRANSIENT_FOR(WINDOW): window id # 0x440018c`.
- **Fix (in words):** Change the second argument of `XDeleteProperty` in `check_window_references()` from `vm_window->local_winid` to `iter_window->local_winid`.

### `GUID-03` (`bug:low`, Non-Security, Tracker-Only): `handle_wmflags()` Cannot Unset `WINDOW_FLAG_DEMANDS_ATTENTION` on Mapped Windows
- **Location:** `gui-daemon/xside.c:3730` (`origin/main` `cd07ead`), `xside.c:3476` (`v4.3.21`).
- **Mechanism:** For mapped windows, `handle_wmflags()` computes `flags_all = msg.flags_set | msg.flags_unset` and checks `if (flags_all & WINDOW_FLAG_FULLSCREEN)` for fullscreen, but checks `if (msg.flags_set & WINDOW_FLAG_DEMANDS_ATTENTION)` for demands-attention (making the ternary `(msg.flags_set & WINDOW_FLAG_DEMANDS_ATTENTION) ? 1 : 0` on line 3731 always `1` and silently dropping `flags_unset`).
- **Live verification (`C4_window_flags`):** Setting `WINDOW_FLAG_DEMANDS_ATTENTION` (`set=2`) added `_NET_WM_STATE_DEMANDS_ATTENTION`; subsequently sending `set=0, unset=2` left `_NET_WM_STATE_DEMANDS_ATTENTION` set in `xprop _NET_WM_STATE`.
- **Fix (in words):** Change `if (msg.flags_set & WINDOW_FLAG_DEMANDS_ATTENTION)` to `if (flags_all & WINDOW_FLAG_DEMANDS_ATTENTION)` at `xside.c:3730`.

---

## Host Hygiene & Cleanup Verification
- **`perf2bm` (`boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`):** Removed earlier throwaway qubes `e2e-guid-obs` and `e2e-guid-vic` and left zero processes/locks; sibling lanes' qubes and locks untouched.
- **`amd1bm` (`boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`, `KSM=0`):** Held `/root/e2e/LOCK.display` only during the three short test runs (26.5 s, 72.1 s, 9.7 s); made zero dom0 package changes (`LOCK` and `SWAP.log` untouched); removed `e2e-guid-obs`, `e2e-guid-vic`, `/tmp/e2e-guid-*`, `/tmp/dom0_target*.jsonl`, and `/root/e2e/EXP-INPUT-DIV-GUID-20261218`; verified `qvm-ls` shows only `default-dvm`, `dom0`, `fedora-44-xfce`, zero leftover `e2e-guid` processes, `rpm -V qubes-gui-daemon xfwm4` clean, and `/root/e2e/LOCK*` free.

---

## Artifacts in `/srv/qubes-lab/runs/completion-20261212/EXP-INPUT-DIV-GUID-20261218/`
- `SUMMARY.md`, `covered-clean.md`, `STATUS`
- `raw-logs/`: `protocol_checks_results.json`, `protocol_checks_part2.json`, `protocol_checks_part3.json`, `dom0_target.jsonl`, `dom0_target_p2.jsonl`, `dom0_target_p3.jsonl`, `vic_target.jsonl`, `obs_vchan_events_all.jsonl`
- `scripts/`: `vchan_daemon.py`, `vchan_ctl.py`, `x11_target_win.py`, `start_guid.py`, `setup_env.sh`, `dom0_protocol_checks.py`, `dom0_protocol_checks_part2.py`, `dom0_protocol_checks_part3.py`

---

## Model Record (From Session Transcripts)

| Step | Model | Notes |
|---|---|---|
| Attempt 1 (initial `v4.3.20` reading up to `xside.c:2266`, stopped by provider filter with no lane deliverables written) | `anthropic/claude-opus-5-5` (13 tool-use turns, 2 errors) | No files submitted or written to `aws` |
| Attempt 2 (source audit, duplicate search, initial `perf2bm` harness prep) | `ai-gateway/gemini/gemini-4-neon` (30 turns) + `ai-gateway/gemini/gemini-4-carbon` (10 turns, gateway retry fallback) | `anthropic/claude-opus-5-5` had 0 completed turns (2 errors) |
| Run 3 (full `v4.3.21`/`origin/main` source audit, all 4 GUI agents, `perf2bm` cleanup, `amd1bm` provisioning and all live bare-metal checks `G1A`–`G1F` & `C2`–`C6`, `amd1bm` cleanup, `SUMMARY.md`, `covered-clean.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` (primary, 51+ turns) + `ai-gateway/gemini/gemini-4-carbon` (9+ turns on gateway/refusal fallback) | `ai-gateway-anthropic/claude-opus-5-5` had 0 completed turns (1 refusal error). All completed audit, live verification, and report work in Attempt 2 and Run 3 was performed by Google Gemini 4; a Claude Opus 5.5 verifier provides a clean independent cross-family verification. |

## References Consulted
- `QubesOS/qubes-gui-daemon` `gui-daemon/xside.c` (`https://github.com/QubesOS/qubes-gui-daemon/blob/main/gui-daemon/xside.c`) and `gui-daemon/xside.h` (`https://github.com/QubesOS/qubes-gui-daemon/blob/main/gui-daemon/xside.h`)
- `QubesOS/qubes-gui-agent-linux` `gui-agent/vmside.c` (`https://github.com/QubesOS/qubes-gui-agent-linux/blob/master/gui-agent/vmside.c`)
- `QubesOS/qubes-gui-common` `include/qubes-gui-protocol.h` (`https://github.com/QubesOS/qubes-gui-common/blob/master/include/qubes-gui-protocol.h`)
- Qubes OS GUI virtualization documentation (`https://doc.qubes-os.org/en/latest/developer/system/gui.html`)
- Upstream issues checked for deduplication: `https://github.com/QubesOS/qubes-issues/issues/2311`, `https://github.com/QubesOS/qubes-issues/issues/3267`, `https://github.com/QubesOS/qubes-issues/issues/4705`, `https://github.com/QubesOS/qubes-issues/issues/5908`, `https://github.com/QubesOS/qubes-issues/issues/6347`, `https://github.com/QubesOS/qubes-issues/issues/7085`, `https://github.com/QubesOS/qubes-issues/issues/7345`, `https://github.com/QubesOS/qubes-issues/issues/9767`, `https://github.com/QubesOS/qubes-issues/issues/10124`, `https://github.com/QubesOS/qubes-issues/issues/10465`, and `https://github.com/QubesOS/qubes-gui-agent-linux/pull/154`
