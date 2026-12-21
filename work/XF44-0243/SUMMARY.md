# Summary for XF44-0243 (Chunk X44-0243)

- **Chunk:** `X44-0243` | tree `r44` | class `G` | `tools/libs/light/libxl_qmp.c:1500-1988` (489 lines)
- **Scope check (`scope.tsv`):** Confirmed accurate. `tools/libs/light/libxl_qmp.c` is class `G` ("QMP client and JSON parser for replies from QEMU in the stub domain"). Under Qubes OS defaults, HVM qubes (`sys-net`, `sys-usb`, and HVM AppVMs/StandaloneVMs) run QEMU in a PV64 Linux stub domain (`linux-stubdom=True`), and dom0 bridges `qmp-vchan` to `/var/run/xen/qmp-libxl-<domid>` via `vchan-socket-proxy` (`libxl_dm.c:2393-2450`). PVH AppVMs have no QEMU device model and do not reach this file.

## Function Counts (`LEDGER.tsv`)
- **Total functions:** 8
- **clean:** 3 (`qmp_ev_callback_writable`, `qmp_ev_parse_error_messages`, `libxl__ev_qmp_init`)
- **lead:** 5 (`qmp_ev_callback_readable`, `qmp_ev_get_next_msg`, `qmp_ev_handle_message`, `libxl__ev_qmp_send`, `libxl__ev_qmp_dispose`)
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence (`FINDINGS.md`)
4 distinct defects documented:

### High defect / High trigger under Qubes defaults (3)
1. **LEAD X44-0243-01** (`tools/libs/light/libxl_qmp.c:1809`) — `qmp_ev_handle_message` accepts pipelined/early replies matching predictable `ev->id` (`0x786c7101`) while `ev->tx_buf` or `ev->msg` is still unsent (and `libxl__ev_qmp_send:1959-1961` leaves stale `ev->id` across `connected -> waiting_reply`), deterministically crashing dom0 `libxl`/`libvirtd` via `assert(!ev->tx_buf)` at line 1514 or delivering spoofed replies before the command is sent. *Duplicate status:* already recorded in an unsubmitted internal tracker kit (`work/XK-e2e2/kits/xen-libxl-qmp-early-reply/`); not yet submitted upstream and unpatched in `dev-qubes` (`119f9b8f47`), `r44`, and `r43`.
2. **LEAD X44-0243-02** (`tools/libs/light/libxl_qmp.c:1590`) — **New:** `qmp_ev_callback_readable` loops unboundedly in `while (1)` under `CTX_LOCK` with no iteration/message budget and O(N^2) `memmove` (`qmp_ev_get_next_msg:1686`) per buffered message; streaming ignored `LIBXL__QMP_MESSAGE_TYPE_EVENT` frames starves the dom0 `libxl` event loop indefinitely, bypasses `LIBXL_QMP_CMD_TIMEOUT`, and freezes all `libxl` VM management on the shared `libxl_ctx`. Unpatched in `dev-qubes`, `r44`, and `r43`.
3. **LEAD X44-0243-03** (`tools/libs/light/libxl_qmp.c:1678`) — **New:** `qmp_ev_get_next_msg` parses every incoming QMP JSON message onto the long-lived `ev->ao->gc` (`STATE_AO_GC(ev->ao)`) without freeing ignored events; `libxl__ptr_add` (`libxl_internal.c:56-61`) scans `alloc_ptrs` linearly from index 0 on every allocation, causing O(M^2) CPU lockup under `CTX_LOCK` from a single `< 1 MiB` event message (~348k `[]` -> ~1.04M GC pointers -> ~5.45e11 loop iterations) and unbounded dom0 memory growth ending in `libxl__alloc_failed()` (`abort()`) or OOM even with low-rate paused event streams. Unpatched in `dev-qubes`, `r44`, and `r43`.

### Medium defect / Low trigger under Qubes defaults (1)
4. **LEAD X44-0243-04** (`tools/libs/light/libxl_qmp.c:1970`) — **New:** `libxl__ev_qmp_dispose` does not cancel an `ev->ei` (`lock_error_callback`) already queued on `egc->ev_immediates` by a synchronous `qmp_ev_lock_aquired` failure and resets `ev->rc = 0` via `libxl__ev_qmp_init`, causing a subsequent `ev->callback(egc, ev, NULL, 0)` invocation on an already-disposed `ev` if a secondary same-`egc` failure occurs (`libxl__ev_qmp_send:1953` or local-DM `libxl_dm.c:2766/3016`). Unpatched in `dev-qubes`, `r44`, and `r43`.

## Model Record
- **Source audit, ledger, bug-class checklist, upstream/tracker duplicate check, variant analysis, and summary:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal fallbacks occurred; no subagents were spawned; internal review notes only (no submitted code or public prose written).
