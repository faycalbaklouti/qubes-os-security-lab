# Summary — XF44-0246 (Chunk X44-0246)

- **Chunk:** `X44-0246` | tree `r44` | class `G` | `tools/libs/vchan/init.c:1-479`, `tools/libs/vchan/io.c:1-394` (873 lines)
- **Scope note check:** `scope.tsv` class `G` is accurate, but its reachability note only mentions `libxl` / `vchan-socket-proxy` relaying stub-domain QMP. In Qubes OS defaults, `qubes-core-vchan-xen` (`libvchan-xen`) also calls `libxenvchan_server_init`, `libxenvchan_client_init`, and all `io.c` functions from dom0 daemons (`qubesdb-daemon`, `qrexec-daemon`, `qrexec-client`, `qubes-guid`), exposing both server and client paths to every untrusted PVH/HVM qube, stub domain, and driver domain.

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 35 |
| clean | 31 |
| lead | 4 |
| unreachable | 0 |
| not-built | 0 |

## Leads by Confidence (defect / trigger under Qubes defaults)

1. **`X44-0246-01`** (`tools/libs/vchan/init.c:338`, defect: `high`, trigger under Qubes defaults: `low`) — `libxenvchan_server_init` allocates `ctrl` via `malloc` without zeroing `ctrl->xs_path` or ring buffer pointers (and `init_gnt_srv:84-85` skips resetting `order` on ring share failure), causing `libxenvchan_close`/`close_xs_srv` to unmap/free uninitialized pointers on error cleanup. **Duplicate of** `QubesOS/qubes-vmm-xen#224` (`tracker/work/L3-e2e-ipc/proof/QubesOS__qubes-vmm-xen__224/`).
2. **`X44-0246-03`** (`tools/libs/vchan/io.c:266`, defect: `high`, trigger under Qubes defaults: `low`) — Blocking `libxenvchan_write` adds unchecked `do_send()` `-1` error return to unsigned `size_t pos`, wrapping `pos` to `SIZE_MAX` and risking OOB read of `data - 1` on retry; remote peer cannot force `xenevtchn_notify()` failure on Linux/Xen (`ECS_UNBOUND` returns `0`). **Duplicate of** tracker `LXV-09` (`audit/tcb/linux-xen-vchan-qemu-tcb.md:37,205`).
3. **`X44-0246-02`** (`tools/libs/vchan/init.c:416`, defect: `medium`, trigger under Qubes defaults: `medium`) — `libxenvchan_client_init` (and `libxenvchan_server_init`) leaves `ctrl->blocking` uninitialized; `vchan-socket-proxy` does not set it, allowing a compromised stub domain to stall the dom0 QMP proxy when stale heap sets `blocking = 1`. **Duplicate of** `QubesOS/qubes-vmm-xen#224` patch (`0640`) and `libxenvchan-blocking-unset.md`.
4. **`X44-0246-04`** (`tools/libs/vchan/io.c:365`, defect: `medium`, trigger under Qubes defaults: `low`) — Qubes patch `0602` in `libxenvchan_close` calls `xengntshr_unshare(ctrl->gntshr, ...)` without checking `ctrl->is_server`, confusing the `gntshr`/`gnttab` union on client multi-page rings and bypassing `xengnttab_unmap` (mitigated on Linux by `osdep_gntshr_unshare` + `xengnttab_close`; aborts on Mini-OS). **Duplicate of** tracker `LXV-09` (`audit/tcb/linux-xen-vchan-qemu-tcb.md:37,204`).

## Verification & Model Record

- `ledger_check.py X44-0246 LEDGER.tsv`: `OK X44-0246 rows=35`
- All 35 functions verified in source order in `LEDGER.tsv` and `LEDGER.times`; `r43` diff confirmed byte-identical; `dev-qubes` upstream git history, XSA-86/XSA-155 commits, tracker, `submissions.md`, and `xenidx.py` variants checked.
- **Models used:**
  - Source audit, caller/input tracing, bug-class checklist, duplicate & variant checks, and report drafting: `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`; no refusal fallbacks occurred).
