# Audit Summary — Chunk Q43-D-0006

- **Chunk:** `Q43-D-0006` (`r43`, class `R43D`)
- **Scope:** `qubes-gui-daemon/gui-daemon/xside.c:2686-3577` (892 lines, 21 functions)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger check:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0006 LEDGER.tsv` -> `OK Q43-D-0006 rows=21` (exit `0`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 21 |
| `clean` | 18 |
| `lead` | 3 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High confidence (2)

1. **`LEAD Q43-D-0006-01`** (`qubes-gui-daemon/gui-daemon/xside.c:3549`, `restack_windows` & `should_keep_on_top`) — **Already reported (unmerged in `r43` and `r44`, open PR `QubesOS/qubes-gui-daemon#201` / `ADV:43`, plus `ADV:90`/`ADV:91`/`qubes-issues#6768`).** Early `break` on `vm_window->local_winid` in `restack_windows()` returns `-1` whenever the override-redirect window is already below an active screen locker (e.g., pre-created or second `MSG_MAP` after `MSG_UNMAP`), causing `handle_map:3633` to call `XRaiseWindow()` and raise the untrusted popup above the active lock screen; `should_keep_on_top()` also defaults only to `"xscreensaver"` (omitting `xfce4-screensaver` and non-OR dom0 prompts).
2. **`LEAD Q43-D-0006-02`** (`qubes-gui-daemon/gui-daemon/xside.c:2995`, `handle_create` + `restack_windows`) — **New (present identically in `r44`).** `handle_create()` enforces no per-VM window count limit (`guid.conf:67` documents unimplemented `windows_count_limit = 500;`), letting an untrusted qube flood dom0's shared `g->root_win` with tens of thousands (`>= 65,536`) of unmapped direct child windows. This stalls every other qube's `qubes-guid` in `O(N)` synchronous `XGetWindowAttributes()` scans during `restack_windows()` on every popup, and at `>= 65,536` root children triggers X11's `CARD16` `xQueryTreeReply.nChildren` overflow (`libX11` reads only `(uint16_t)nChildren * 4` bytes, causing fatal X11 wire-stream desync / `qubes-guid` crash, or fatal `BadAlloc` exit, plus lock-screen omission at `65,537`).

### Medium confidence (1)

1. **`LEAD Q43-D-0006-03`** (`qubes-gui-daemon/gui-daemon/xside.c:3500`, `should_keep_on_top` + `x11_error_handler:250-277`) — **New (present identically in `r44`).** `should_keep_on_top()` calls `XGetWindowAttributes()` on every root child including other qubes' windows. Disassembly of `libX11.so.6` confirms `_XGetWindowAttributes()` pipelines `X_GetWindowAttributes` (opcode 3) and `X_GetGeometry` (opcode 14); if another qube destroys its window between the two requests, libX11 delivers `X_GetGeometry` `BadDrawable` to `x11_error_handler()`, which only ignores `X_GetWindowAttributes` `BadWindow` and fatally terminates the victim qube's `qubes-guid` via `MAKE_X11_ERRORS_FATAL`.

### Low confidence (0)

None.

## Functional / Non-Security Notes (Marked `clean`)

- `check_window_references` (`xside.c:3069`): deletes `XA_WM_TRANSIENT_FOR` on `vm_window->local_winid` (being destroyed) instead of `iter_window->local_winid` (already noted in tracker F8 / `entry-points-2026-12-17.md`; no cross-boundary security impact).
- `validate_utf8_char` (`xside.c:3175-3181`): `case 0xF4:` omits `total_size = 4;` (fails closed to `'_'`; already noted in tracker); opt-in `allow_utf8_titles = 1` (off by default) permits BiDi/C1 codepoints (noted as `EXP-U38` `P02u`).
- `handle_wmflags` (`xside.c:3476`): checks `msg.flags_set` instead of `flags_all`, making unsetting `WINDOW_FLAG_DEMANDS_ATTENTION` on mapped windows a no-op.
- `handle_create` (`xside.c:3000-3015`): leaks `calloc`'d `vm_window` if `VERIFY` fails and dom0 user clicks "Ignore" (already noted in tracker F7); `width == 0 || height == 0` causes `XCreateWindow` `BadValue` self-exit of that VM's own `qubes-guid`.
- `ebuf_random_delay` (`xside.c:2790-2793`): `continue` on `getrandom()` error tests uninitialized `ebuf_rand_data.val` in `while` condition (opt-in `events_max_delay > 0`, not guest-triggerable).
