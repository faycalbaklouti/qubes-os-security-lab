# Audit Summary — Chunk Q43-D-0001 (`r43` / `qubes-core-vchan-xen`)

- **Chunk**: `Q43-D-0001` | tree `r43` | class `R43D` | 604 lines | 3 files (`qubes-core-vchan-xen/vchan/init.c:1-284`, `qubes-core-vchan-xen/vchan/io.c:1-277`, `qubes-core-vchan-xen/vchan/libvchan_private.h:1-43`)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0001 LEDGER.tsv` -> `OK Q43-D-0001 rows=18` (exit 0)

## Exact Function Verdict Counts (`LEDGER.tsv`)

| Category | Count |
|---|---:|
| Total functions / blocks | 18 |
| `clean` | 11 |
| `lead` | 7 |
| `unreachable` | 0 |
| `not-built` | 0 |

(The 7 `lead` function rows map to 2 distinct leads in `FINDINGS.md`: 1 function for `Q43-D-0001-01` and 6 functions for `Q43-D-0001-02`.)

## Leads Grouped by Confidence (`FINDINGS.md`)

### High confidence (2)
1. **`LEAD Q43-D-0001-01`** (`qubes-core-vchan-xen/vchan/io.c:257`, `libvchan_is_open`) — **NEW (present in both `r43` and `r44`)**: Missing `ctrl->xenvchan->is_server` (and local pre-connect state) check on `if (ret == 2)` lets an untrusted vchan server write `ring->srv_live = 2` to skip `xc_evtchn_status(DOMID_SELF, event_port)` and force connected clients into `libvchan__check_domain_alive()`. In unprivileged victim qubes (`cross-qube RPC` VaultVM/target AppVM `qrexec-agent-data`, plus `sys-gui`/`sys-audio`), active `xengnttab` mappings pin the dying attacker domain in Xen's domain hash so `EVTCHNOP_status(dom, -1)` returns `-EINVAL` ("alive") forever, causing a deterministic, zero-race permanent circular zombie-domain deadlock and permanently wedged target service processes even after `qvm-kill`.
2. **`LEAD Q43-D-0001-02`** (`qubes-core-vchan-xen/vchan/io.c:74`, `libvchan_write`, `libvchan_send`, `libvchan_read`, `libvchan_recv`, `libvchan_wait`, `libvchan_fd_for_select`) — **Partially known (`QubesOS/qubes-issues#9884` / `r44` PR `#48` for dom0 only; unfixed in `r43`, and unfixed for unprivileged VMs in `r44`)**: Blocking vchan I/O, connected/client `libvchan_wait` (plus pre-connect server bypass via `cli_live = 1` without notify), and `libvchan_fd_for_select` lack `@releaseDomain` peer-death detection in `r43`, allowing an untrusted peer to permanently hang dom0 (`qrexec-daemon`, `run_qrexec_to_dom0`, `qubes-guid`, `pacat-simple-vchan`, `qubesdb-daemon`) and VaultVM (`qrexec-agent-data`) callers in `evtchn_read` across `qvm-kill`, pinning `(null)` zombie domains in Xen.

### Medium confidence (0)
- None.

### Low confidence (0)
- None.

## Notable Non-Security Reliability Bugs Observed (marked `clean` in `LEDGER.tsv`)
- `vchan/init.c:276-279` (`libvchan_client_init`): Missing `libvchan_close(ctrl)` when `libvchan_client_init_async_finish()` returns `< 0`, leaking `ctrl`, `ctrl->xc_handle`, `ctrl->xs`, and `ctrl->xs_path` (all `r43` callers exit immediately on `NULL`; already patched in tracker `11327b-qubes-core-vchan-xen-init-cleanup-r43.patch`).
- `vchan/io.c:209,219` (`libvchan_close`): Leaks `ctrl->xs_path` when `ctrl->xenvchan == NULL` and lacks `NULL` check on `ctrl` (no caller invokes async init in a loop; already patched in `11327b`).
- `vchan/io.c:168-171` (`libvchan_wait`): Missing `NULL` check after `strdup(ctrl->xs_path)` (OOM-only; already patched in `11327b`).
