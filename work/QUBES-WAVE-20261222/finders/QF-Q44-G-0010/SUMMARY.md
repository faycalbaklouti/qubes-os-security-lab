# Audit Summary: Q44-G-0010

- **Chunk**: `Q44-G-0010` | tree `r44` | class `G` | `qubes-gui-daemon/gui-daemon/xside.c:2567-3446` (880 lines)
- **Comparison tree (`r43`)**: byte-for-byte identical at `qubes-gui-daemon/gui-daemon/xside.c:2313-3192`
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)

## Function Counts (`LEDGER.tsv`)

- **Total functions**: 19
- **clean**: 13
- **lead**: 6 (`do_shm_update`, `handle_shmimage`, `process_xevent_mapnotify`, `handle_create`, `check_window_references`, `validate_utf8_char` — corresponding to 5 distinct leads in `FINDINGS.md`, as `do_shm_update` and `handle_shmimage` form one chain in `LEAD Q44-G-0010-01`)
- **unreachable**: 0
- **not-built**: 0

## Leads Grouped by Confidence (`FINDINGS.md`)

### High Confidence (2)
1. **`LEAD Q44-G-0010-01`** (`xside.c:2771`, `xside.c:3232` -> `trayicon.c:232-280`, `45-129`) — Docked tray-icon SHM amplification causes dom0/GuiVM shared Xorg DoS under default `TRAY_TINT` mode (new; also in `r43`).
2. **`LEAD Q44-G-0010-02`** (`xside.c:2841`) — Uninitialized 4-byte dom0/GuiVM stack leak in `process_xevent_mapnotify` (`map_info.transient_for` sent over vchan on docked/unmapped `MapNotify`), plus non-docked `IsViewable` `else`-branch state desync (already reported in tracker `23-MEDIUM` H03-03, unfixed in `r44` and `r43`).

### Medium Confidence (1)
3. **`LEAD Q44-G-0010-03`** (`xside.c:3249`) — Unbounded `MSG_CREATE` window creation (missing `windows_count_limit` documented in `guid.conf:67`) exhausts shared dom0/GuiVM Xorg memory (new; also in `r43`).

### Low Confidence (2)
4. **`LEAD Q44-G-0010-04`** (`xside.c:3323`) — `check_window_references` calls `XDeleteProperty(..., XA_WM_TRANSIENT_FOR)` on the destroyed parent window instead of `iter_window`, leaving a permanently stale `XA_WM_TRANSIENT_FOR` X11 property in dom0 Xorg/WM (new; also in `r43`; no UAF in `qubes-guid` and X11 client XID spaces cannot alias other qubes).
5. **`LEAD Q44-G-0010-05`** (`xside.c:3365`) — `validate_utf8_char` allows C1 control characters (`U+0080..U+009F`) and Unicode Bidi overrides/isolates (`U+202A..U+202E`, `U+2066..U+2069`) when opt-in `allow_utf8_titles` is enabled, and omits `total_size = 4` in `case 0xF4:` (new; also in `r43`; verbatim default-on sibling found in `qubes-app-linux-split-gpg/src/gpg-common.c:145-226`, whereas `qubes-linux-utils/qrexec-lib/unicode.c` already fixes both).

## Minor Non-Security Defects Noted in Clean Functions

- `process_xevent_propertynotify` (`xside.c:2894`): `return;` on `qubes_get_all_atom_properties` failure is misplaced inside `if (g->log_level > 0)` (safe against memory corruption because `qubes_get_all_atom_properties` zeros `*items` and `*state_list`, but erroneously unsets `vm_window->flags_set` when `log_level == 0`).
- `ebuf_random_delay` (`xside.c:3045`): `if (randsize != sizeof(uint32_t)) continue;` in `do..while` evaluates uninitialized `ebuf_rand_data.val` on failed/short `getrandom` (practically unreachable on Linux for 4-byte urandom reads, and `ebuf_max_delay` defaults to 0).
- `handle_create` (`xside.c:3268`): `VERIFY((int)untrusted_crt.width >= 0 && (int)untrusted_crt.height >= 0)` permits `0` (triggering fatal X11 `BadValue` on that qube's own `qubes-guid`) and leaks `vm_window` if the user chooses "Ignore".
