# Summary for XF44-0242 (`X44-0242`, `tools/libs/light/libxl_qmp.c:1-1499`, tree `r44`)

## Function Counts (`LEDGER.tsv`)
- Total functions: 51 (`ledger_check.py`: `OK X44-0242 rows=51`)
- `clean`: 22
- `lead`: 7 (mapped to 5 distinct defects in `FINDINGS.md`)
- `unreachable`: 22 (legacy synchronous `libxl__qmp_handler` functions reachable only via COLO/Remus, which Qubes OS does not use)
- `not-built`: 0

## `scope.tsv` Reachability Check
`scope.tsv` classifies `tools/libs/light/libxl_qmp.c` as class `G` (`"QMP client and JSON parser for replies from QEMU in the stub domain"`). That is accurate for the active event-driven `libxl__ev_qmp` client and shared helpers (lines 171-183, 295-312, 484-576, 674-726, 773-790, 959-1154, 1229-1499), which are reached under Qubes OS defaults by every HVM qube running QEMU in a PV64 Linux stub domain via `qmp-proxy` (PVH AppVMs do not reach this file). However, the legacy synchronous `libxl__qmp_handler` implementation (lines 149-165, 185-287, 318-482, 578-669, 732-771, 792-947) is called only by COLO (`libxl_colo_*.c`) and Remus (`libxl_remus.c`) and is unreachable under Qubes OS defaults.

## Leads by Confidence

### High defect, High trigger under Qubes defaults (new)
- **LEAD X44-0242-01** (`tools/libs/light/libxl_qmp.c:1488`, `qmp_ev_fd_callback`, with `qmp_ev_ensure_reading_writing:1233`): On socket close/error or unexpected JSON while `ev->state == qmp_state_connected` (idle between commands), `qmp_ev_fd_callback` disposes `ev` and invokes `ev->callback` unsolicited a second time. In Qubes OS default HVM Linux stubdom callers, this causes double timer registration with `root->abortables` and `CTX->etimes` self-cycle corruption (`libvirtd` deadlock) plus orphaned `osevent` nexus UAF in `libxl_pci.c:1157-1190` (`pci_add_qmp_device_add_cb`, `sys-net`/`sys-usb` PCI attach), and dom0 heap UAF plus double AO completion in `libxl_disk.c:1181-1207` (`cdrom_insert_stubdom_ejected`). Present in `r43`, `r44`, and upstream `119f9b8f47`; not in tracker.

### High defect, Medium trigger under Qubes defaults (new)
- **LEAD X44-0242-02** (`tools/libs/light/libxl_qmp.c:1411`, `qmp_ev_lock_aquired` and `lock_error_callback:1414`): On QMP socket `connect()` failure, `qmp_ev_lock_aquired` registers an uncancellable `libxl__ev_immediate` (`&ev->ei`) on `egc->ev_immediates`. `libxl__ev_qmp_dispose` neither deregisters `ev->ei` nor prevents it from running, and `libxl__ev_qmp_init:1925` resets `ev->rc = 0`. If `ev` is disposed before `egc_run_callbacks` runs (e.g., sibling timeout in the same `afterpoll_internal` pass, or post-connect failure in `libxl__ev_qmp_send:1953` / `libxl_dm.c:2766,3016`), `lock_error_callback` runs on freed/disposed `ev` (UAF or bogus `rc=0` callback / double AO completion). Present in `r43`, `r44`, and upstream `119f9b8f47`; not in tracker.

### High/Medium defect, Low trigger under Qubes defaults (COLO/Remus-only legacy client)
- **LEAD X44-0242-03** (`tools/libs/light/libxl_qmp.c:444`, `qmp_next`): Embedded NUL byte causes `libxl__strndup`/`strncat` length mismatch leaving `incomplete[incomplete_size]` uninitialized, leading to heap buffer overflow in `strncat`, plus unchecked `FD_SET(qmp->qmp_fd, &rfds)` at line 415. `defect: high`, `trigger under Qubes defaults: low` (COLO/Remus only). Unfixed in `r43`, `r44`, and upstream `119f9b8f47`; heap overflow already tracked in `/srv/qubes-lab/tracker/audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:34,181-187` (`C-03`).
- **LEAD X44-0242-04** (`tools/libs/light/libxl_qmp.c:442`, `qmp_next`, `qmp_synchronous_send:651`, `libxl__qmp_initialize:751`): Legacy sync QMP client never enforces `QMP_MAX_SIZE_RX_BUF`, resets `select()` timeout on every read, ignores `ask_timeout`, and loops calling `qmp_next` on the same `gc` without bound, allowing hang and OOM. `defect: medium`, `trigger under Qubes defaults: low` (COLO/Remus only). Partial duplicate of `C-03` (which noted missing `QMP_MAX_SIZE_RX_BUF` in `qmp_next`, but not the ignored `ask_timeout` / infinite event loop / `gc` exhaustion).
- **LEAD X44-0242-05** (`tools/libs/light/libxl_qmp.c:255`, `qmp_handle_response`): Accepts repeated `LIBXL__QMP_MESSAGE_TYPE_QMP` greeting messages without checking connection state, calling `enable_qmp_capabilities` / `qmp_send` and allocating unbounded `callback_list` nodes. `defect: medium`, `trigger under Qubes defaults: low` (COLO/Remus only). Unfixed in `r43`, `r44`, and upstream `119f9b8f47`; not in tracker.

## Model Record
- Source audit, ledger, checklist, duplicate/variant checks, findings, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; verified from session transcript `2026-12-21T04-31-02-939Z_01a296de-071a-75c1-92f7-9723880b27c7.jsonl`, 100% of assistant turns, no refusal fallbacks).
- No patches, PRs, issues, mails, or user-facing docs were generated in this source-review-only lane.
