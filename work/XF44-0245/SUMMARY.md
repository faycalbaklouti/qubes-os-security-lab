# Summary — XF44-0245 (`X44-0245`)

- **Chunk**: `X44-0245` | tree `r44` | class `G` (`G11 dom0 tools`) | `tools/libs/light/libxl_xshelp.c:1-334`
- **`r43` parity**: byte-for-byte identical (`0.0%` diff)
- **`ledger_check.py`**: `OK X44-0245 rows=19`

## Counts

| Metric | Count |
|---|---:|
| Functions | 19 |
| clean | 17 |
| lead | 1 (function `libxl__xs_writev_perms`, producing 2 leads) |
| unreachable | 1 (`libxl__xs_writev_atonce`, `_hidden` with zero callers) |
| not-built | 0 |

## Leads by confidence

1. **`LEAD X44-0245-01`** (`tools/libs/light/libxl_xshelp.c:68`) — `defect: high` | `trigger under Qubes defaults: low`
   - `libxl__xs_writev_perms()` sets `perms` only on the leaf node (`path`), leaving intermediate directories implicitly created by `xs_write()` for `'/'`-containing `ro_fents` keys (concretely `libxl_vdispl.c:75-79` `"%d/resolution"` and `"%d/unique-id"`) owned by the guest (`frontend_perms`). Under both C `xenstored` and OCaml `oxenstored`, `XS_RM` on that guest-owned intermediate node deletes the read-only leaves beneath it, and the guest can recreate them with attacker-controlled values (read by dom0's `libxl_device_vdispl_getinfo` and PV display backends). Mitigated under Qubes defaults because Qubes does not attach Xen `vdispl` devices.
2. **`LEAD X44-0245-02`** (`tools/libs/light/libxl_xshelp.c:62`) — `defect: high` | `trigger under Qubes defaults: low` *(cross-chunk overlap with `LEAD X44-0214-01`)*
   - `libxl__xs_writev_perms()` silently skips entries where `kvs[i + 1] == NULL` (`if (path && kvs[i + 1])`) even when `perms != NULL` (`ro_fents`). Any `ro_front` key passed with a `NULL` value (concretely `STUBDOM_CONSOLE_RESTORE` `console[2].output == NULL` via `libxl_dm.c:2342-2346` -> `libxl_console.c:335-336`, already filed on the caller side as `LEAD X44-0214-01`) is never created, letting the guest/stubdomain create it inside its guest-owned `frontend_path`. Mitigated under Qubes defaults by no HVM `<serial>` in `xen.xml`, Qubes patch `1003` (`num_console = 1`), and Qubes patch `0616` (no dom0 PV QEMU).

## Non-security note
- `libxl__xs_kvs_of_flexarray` (`tools/libs/light/libxl_xshelp.c:20-46`) has a latent dom0-only defect: if `array->count` were odd, line 43 (`kvs[i + 1] = NULL`) writes one pointer past the `length + 2` allocation and line 39 ignores `flexarray_get`'s return value. All 11 callers and all 8 `set_xenstore_config` callbacks append pairs strictly from dom0 configuration (`autogrow=1`), so this is unreachable from current callers and not attacker-controlled (`clean` under the security threat model).

## Model record (from session transcript)
- **Model**: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant messages in session transcript, zero refusal fallbacks).
- **Steps performed**:
  - Source audit & per-function ledger (`LEDGER.tsv`, `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon`
  - Bug-class checklist (`CHECKLIST.md`) & findings analysis (`FINDINGS.md`, variant search via `xenidx.py`, duplicate check against upstream `xen` and tracker): `ai-gateway/gemini/gemini-4-neon`
  - Ledger gate verification (`ledger_check.py`): `ai-gateway/gemini/gemini-4-neon`
  - Patch / lab tests / public text: none (source-review-only lane).
