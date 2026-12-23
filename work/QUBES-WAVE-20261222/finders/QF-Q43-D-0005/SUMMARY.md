# Audit Summary — Chunk `Q43-D-0005`

- **Chunk:** `Q43-D-0005` (`r43`, class `R43D`)
- **Scope:** `qubes-gui-daemon/gui-daemon/xside.c:1787-2685` (899 lines, 16 functions)
- **Parity with `r44`:** Byte-for-byte identical to `r44` `qubes-gui-daemon/gui-daemon/xside.c:2041-2939`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 16 |
| `clean` | 12 |
| `lead` | 4 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High Confidence (3)

1. **`LEAD Q43-D-0005-01`** (`qubes-gui-daemon/gui-daemon/xside.c:2235`, `process_xevent_crossing`) — Calls `XQueryKeymap()` on every `EnterNotify` without checking `ev->focus` or keyboard focus ownership, allowing an unfocused untrusted GUI qube to map/move a tiny `override_redirect` window under the pointer and poll live physical keycodes typed into dom0 or higher-trust qubes (`MSG_KEYMAP_NOTIFY`). Matches unverified/unsubmitted internal finding `GUID-01`; unfixed in `r43` and `r44`.
2. **`LEAD Q43-D-0005-03`** (`qubes-gui-daemon/gui-daemon/xside.c:1863`, `moveresize_vm_window`) — Reads and subtracts stale WM `_NET_FRAME_EXTENTS` unconditionally when `!vm_window->is_docked`, without checking `!vm_window->override_redirect && vm_window->local_frame_winid != 0`, allowing a reused window to overlap the dom0 top panel, clip its left (and top when `work_y == 0`) colored border off-screen, and shift off-screen `x = -16384` past `-MAX_WINDOW_WIDTH` into a `do_shm_update:2341` `assert()` abort. Matches unsubmitted `ADV:23` (`H03-02`) plus new chained self-DoS assert consequence; unfixed in `r43` and `r44`.
3. **`LEAD Q43-D-0005-04`** (`qubes-gui-daemon/gui-daemon/xside.c:2587`, `process_xevent_mapnotify`) — Sends `struct msg_map_info` over vchan on docked tray-icon `MapNotify` with `map_info.transient_for` uninitialized, disclosing 4 bytes of dom0 stack memory to the untrusted qube (low exploitability). Matches unsubmitted `ADV:23` (`H03-03`); unfixed in `r43` and `r44`.

### Medium Confidence (1)

1. **`LEAD Q43-D-0005-02`** (`qubes-gui-daemon/gui-daemon/xside.c:2297`, `process_xevent_focus`) — Sibling of `Q43-D-0005-01`: calls live `XQueryKeymap()` on `FocusIn` without filtering `ev->detail == NotifyPointer` and executes at delayed `ebuf_release_xevents()` dequeue time when `events_max_delay > 0`, disclosing keys pressed in dom0 or another qube during focus transitions or after focus has returned away from the VM. Matches unverified/unsubmitted internal finding `GUID-01`; unfixed in `r43` and `r44`.

### Low Confidence (0)

- None.

## Notable Non-Security Findings Logged in Ledger & Checklist

- `force_on_screen` (`xside.c:1933`): off-screen check tests `(y < 0 && w + h <= 0)` instead of `(y < 0 && y + h <= 0)` (fail-safe functional bug; previously noted in `input-diversion-2026-12-18.md`).
- `process_xevent_propertynotify` (`xside.c:2638-2641`): `return;` on failed `qubes_get_all_atom_properties()` is placed inside `if (g->log_level > 0)`, causing `log_level == 0` runs to fall through with zeroed `*items = 0, *state_list = NULL` and send empty `MSG_WINDOW_FLAGS` (reliability bug, no memory corruption or security bypass).
- `process_xevent_configure` (`xside.c:2102`): unchecked `XTranslateCoordinates()` return value (mitigated under default `MAKE_X11_ERRORS_FATAL`) and missing `[-MAX_WINDOW_*, MAX_WINDOW_*]` clamping on `vm_window->x/y` (only reachable as self-DoS via `moveresize_vm_window` stale `_NET_FRAME_EXTENTS`).
- Out-of-chunk sibling noted during variant scan: `process_xevent_xembed` (`xside.c:2712`, `r44:2966`) is the third `XQueryKeymap()` call site in `qubes-gui-daemon`.
