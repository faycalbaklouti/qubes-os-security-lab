# Summary — Chunk Q43-D-0003

- **Chunk:** `Q43-D-0003` (`r43`, class `R43D`)
- **Source:** `qubes-gui-daemon/gui-daemon/xside.c:1-892` (892 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0003 LEDGER.tsv` -> `OK Q43-D-0003 rows=18` (exit `0`)

## Function Counts

| Metric | Count |
|---|---:|
| Total functions | 18 |
| `clean` | 16 |
| `lead` | 2 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High Confidence (1)
- **LEAD `Q43-D-0003-01`** (`qubes-gui-daemon/gui-daemon/xside.c:747`, `mkghandles`): `/run/qubes/appviewer.lock` is opened without `O_CLOEXEC` (or `O_NOFOLLOW`), so `fork()`/`exec()` of `qrexec-client`/`qrexec-client-vm` in `run_clipboard_rpc()` while holding `inter_appviewer_lock(g, 1)` leaks the locked open file description to the child. A compromised qube using qrexec clipboard (Windows qubes, stubdom-GUI HVMs, or standalone HVMs that request Windows/`rpc-clipboard` features) can stall the RPC so the cross-qube GUI lock remains held **even after the offending `qubes-guid` is killed** (e.g., via `qvm-xkill`, `SIGTERM`, or `SIGKILL`), persistently blocking SHM window attachment and clipboard operations for all other qubes. Also present identically in `r44`.

### Medium Confidence (0)
- None.

### Low Confidence (1)
- **LEAD `Q43-D-0003-02`** (`qubes-gui-daemon/gui-daemon/xside.c:640`, `qubes_get_all_atom_properties`): Omits `act_type == XA_ATOM` and `act_fmt == 32` validation after `XGetWindowProperty()` and computes retry length as `(10 * 4 + bytesleft + 3) / 4` using remaining `bytesleft` rather than accumulated length. A non-`XA_ATOM` property or a `> 10`-atom property that grows between calls causes an infinite `goto retry` loop; an `XA_ATOM` property with format 8 or 16 causes a heap out-of-bounds read in callers (`mkghandles:776`, `process_xevent_propertynotify:2647`). Rated low confidence for cross-boundary security impact because reaching it under default dom0/xfwm4 requires a buggy window manager or local dom0 X11 client rather than an untrusted guest acting alone. Also present identically in `r44` (with a sibling missing `act_fmt`/`act_type` check in `moveresize_vm_window` at `xside.c:1863-1867`).

## Notable Non-Security / Already-Tracked Items Verified Clean for New Cross-Boundary Impact
- `update_work_area()` (`xside.c:508`): known dom0-local `BadValue` exit when `_NET_CURRENT_DESKTOP` exceeds `_NET_WORKAREA` entries (already tracked as `qubes-issues#11356` / `qubes-gui-daemon#196` / Advisory 47).
- `mkghandles()` (`xside.c:669-798`): runs before privilege drop (`xside.c:5074-5081`, already documented in Advisory 27 / `qubes-issues#11330`), and misses `XFree(state_list)` on `_NET_SUPPORTED` (one-time startup leak).
- `ask_whether_verify_failed()` (`xside.c:154-228`): always returns `1` or terminates/kills VM so `VERIFY(x)` cannot be bypassed; failed `zenity` exec (`_exit(1)`) inverts to Ignore (`return 1`) rather than `exit(1)`, and `handle_create` leaks 88B `vm_window` on Ignore (already tracked in `EXP-U22`).
- `mkwindow()` (`xside.c:358-461`): uninitialized non-`PSize` fields in `my_size_hints` and 4-byte `g->pid` / `g->label_color_rgb` pointers passed to format-32 `XChangeProperty` inside static zero-initialized `ghandles` have no cross-boundary impact on x86_64.
- `save_clipboard_*()` (`xside.c:827-892`): all run under `inter_appviewer_lock` with validated `g->vmname` and strictly bounded integer fields; `umask(0002)` (`0664`) metadata permissions and `%d` on bounded unsigned fields are local/cosmetic only.
