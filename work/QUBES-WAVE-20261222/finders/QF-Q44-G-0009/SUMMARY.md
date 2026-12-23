# Audit Summary: Q44-G-0009

- **Chunk**: `Q44-G-0009` | tree `r44` | class `G` | `qubes-gui-daemon/gui-daemon/xside.c:1766-2566` (801 lines)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0009 LEDGER.tsv` -> `OK Q44-G-0009 rows=19` (exit 0)

## Function Verdict Counts

- **Total functions**: 19
- **`clean`**: 14
- **`lead`**: 4 (`is_special_keypress`, `moveresize_vm_window`, `process_xevent_crossing`, `process_xevent_focus`) -> 5 distinct leads in `FINDINGS.md`
- **`unreachable`**: 0
- **`not-built`**: 1 (`dump_mapped`, compiled out under `#ifdef DEBUG`)

## Leads Grouped by Confidence

### High Confidence (5)

1. **`LEAD Q44-G-0009-01`** (`qubes-gui-daemon/gui-daemon/xside.c:2489`, `process_xevent_crossing`): Unfiltered `XQueryKeymap()` sent via `MSG_KEYMAP_NOTIFY` on unfocused `EnterNotify` leaks dom0 and cross-qube physical keystrokes (`r44` & `r43`; previously noted as unverified `GUID-01` in `input-diversion-2026-12-18.md`, unfixed upstream).
2. **`LEAD Q44-G-0009-02`** (`qubes-gui-daemon/gui-daemon/xside.c:2550`, `process_xevent_focus`): Unfiltered `XQueryKeymap()` sent via `MSG_KEYMAP_NOTIFY` on `FocusIn` leaks held cross-qube keys on focus entry and live post-`FocusOut` keys when `events_max_delay > 0` (`ebuf`) (`r44` & `r43`; part of unverified `GUID-01`, unfixed upstream).
3. **`LEAD Q44-G-0009-03`** (`qubes-gui-daemon/gui-daemon/xside.c:2114`, `moveresize_vm_window`): Stale `_NET_FRAME_EXTENTS` subtracted for unframed `override_redirect=1` windows after withdraw-and-remap, bypassing `force_on_screen()` bounds to clip left/top colored borders off-screen and overlap the dom0 top panel, plus `do_shm_update()` `assert()` abort on extreme coordinates (`r44` & `r43`; tracked in `ADV:23` / `H03-02`, unfixed upstream even after PR `#193`).
4. **`LEAD Q44-G-0009-04`** (`qubes-gui-daemon/gui-daemon/xside.c:1842`, `is_special_keypress`): Global `/run/qubes/appviewer.lock` (`inter_appviewer_lock`, shared with `qubes_xcb_send_xen_fd` for all qubes' SHM window attachment) held across untimed `qrexec_clipboard` RPC `waitpid()`, GuiVM `policy.EvalGUI`, and `write_data()`/`double_buffer_append()` blocking `xmessage`, enabling cross-qube GUI SHM and clipboard freeze (`r44` & `r43`; tracked in `entry-points-2026-12-17.md`, unfixed upstream).
5. **`LEAD Q44-G-0009-05`** (`qubes-gui-daemon/gui-daemon/xside.c:1891`, `is_special_keypress`): Protocol 1.9 clipboard image paste (`>10,000,000` bytes, within default 32 MiB limit) exceeds `gui-common/double-buffer.c` `BUFFER_SIZE_MAX` (`10,000,000`), blocking on `xmessage` under global lock and calling `exit(1)` to terminate the target qube's `qubes-guid` (`r44` only; open upstream PR `QubesOS/qubes-gui-daemon#190`).

### Medium Confidence (0)

None.

### Low Confidence (0)

None.

## Notable Non-Security / Functional Observations

- `force_on_screen` (`xside.c:2190`): off-screen check reads `(y < 0 && w + h <= 0)` instead of `(y < 0 && y + h <= 0)`; fail-safe functional bug that clamps top-offscreen popups onto the screen.
- `moveresize_vm_window` (`xside.c:2121-2129`): misses `act_type == XA_CARDINAL && act_fmt == 32` check and misses `XFree(frame_extents)` when `ret == Success && nitems != 4`; docked branch (`2130-2134`) is dead code.
- `process_xevent_configure` (`xside.c:2353`): ignores `XTranslateCoordinates()` boolean return value.
