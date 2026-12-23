# Summary — Chunk Q44-G-0005

- **Chunk**: `Q44-G-0005` (`r44`, class `G`, 354 lines)
- **Files audited**:
  - `qubes-gui-daemon/gui-common/double-buffer.c:1-119` (5 functions)
  - `qubes-gui-daemon/gui-common/error.c:1-95` (1 function)
  - `qubes-gui-daemon/gui-common/txrx-vchan.c:1-140` (7 functions)
- **Model**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0005 LEDGER.tsv` -> `OK Q44-G-0005 rows=13` (exit `0`)

## Function Verdict Counts

| Category | Count |
| --- | ---: |
| Total functions | 13 |
| `clean` | 11 |
| `lead` | 2 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

### High confidence (2)
1. **LEAD Q44-G-0005-01** (`qubes-gui-daemon/gui-common/txrx-vchan.c:77`, **new**, affects `r44` and `r43`): `write_data()` checks `libvchan_buffer_space()` and then calls blocking `write_data_exact()` -> `libvchan_write()` on a vchan left in blocking mode (`blocking == 1`). A compromised default Linux qube modifying guest-writable `ring->left.{cons,prod}` between the two fetches blocks `qubes-guid` indefinitely while `xside.c:is_special_keypress()` holds global `LOCK_EX` on `/run/qubes/appviewer.lock`, freezing window mapping and clipboard operations for all other qubes.
2. **LEAD Q44-G-0005-02** (`qubes-gui-daemon/gui-common/double-buffer.c:54`, **already reported** in open PR `QubesOS/qubes-gui-daemon#190`, unmerged in `r44`, not applicable to `r43`): `BUFFER_SIZE_MAX` (`10,000,000`) is below R4.4's `DEFAULT_CLIPBOARD_IMAGE_BUFFER_SIZE` (`33,554,432`, 32 MiB) and `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` (`67,108,864`, 64 MiB), causing `double_buffer_append()` to terminate the victim qube's `qubes-guid` when pasting a >10 MB clipboard image copied from another qube.

### Medium confidence (0)
- None.

### Low confidence (0)
- None.

## Notable Non-Lead Hardening / Error-Path Observations
- `double-buffer.c:82` + `txrx-vchan.c:113`: `wait_for_vchan_or_argfd_once()` calls `write_data(vchan, NULL, 0)`, passing `NULL` with size `0` to `memcpy()` (C undefined behavior; mitigated by `-fno-delete-null-pointer-checks` and glibc no-op; previously noted in PR `#197`).
- `double-buffer.c:98`: `double_buffer_substract()` lacks a `count < 0` check (not triggerable under Xen defaults because `libxenvchan_buffer_space()` clamps to `[0, 1<<order]`).
- `txrx-vchan.c:100,127-130`: `wait_for_vchan_or_argfd_once()` frees `vchan` via `libvchan_close()` before calling `vchan_at_eof()` (`restart_guid()`), leaving a UAF if `execv("/usr/bin/qubes-guid", ...)` fails in dom0 (not guest-triggerable under defaults).
- `txrx-vchan.c:94-108`: `read_data()` waits on vchan only (`fd = -1`), so a partial message stalls that VM's own X11 event loop (no global lock or X11 grab held; no cross-boundary security break on stock `r44`).
