# Summary: XF44-0131 (Chunk `X44-0131`, `xen/common/mem_access.c:1-129`, tree `r44`)

## Counts

| Metric | Count |
|---|---:|
| Functions in chunk | 1 |
| `clean` | 0 |
| `lead` | 1 (`mem_access_memop`, 2 distinct leads in `FINDINGS.md`) |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence / Rating

1. **`X44-0131-02`** (`xen/common/mem_access.c:55`, `mem_access_memop`) — **novel**
   - Summary: Unsynchronized use-after-free read and TOCTOU race on `d->vm_event_monitor` (`vm_event_check_ring()` dereferencing `ved->ring_page` under only `rcu_read_lock(&d->rcu_lock)`) against `vm_event_disable()` (`xen/common/vm_event.c:220-221`, which calls `xfree(ved)` synchronously and before `*p_ved = NULL` without pausing stub domains or holding a lock shared with `mem_access_memop()`).
   - Ratings: `defect: high`, `trigger under Qubes defaults: low` (`d->vm_event_monitor` is `NULL` under Qubes defaults unless dom0 enables VM event monitoring via `XEN_DOMCTL_vm_event_op` / `XSM_PRIV`).
   - Present in `r44`, `r43`, and newest upstream (`dev-qubes` HEAD `119f9b8f47`). Direct variant in `xen/arch/x86/mm/mem_paging.c:447` (`CONFIG_MEM_PAGING` disabled in Qubes).

2. **`X44-0131-01`** (`xen/common/mem_access.c:47`, `mem_access_memop`) — **partially overlaps `X44-0016-01`/`X44-0016-02` (`XV-002` `code-note`)**
   - Summary: `rcu_lock_live_remote_domain_by_id()` (line 42) and `p2m_mem_access_sanity_check(d)` (line 47) execute before `xsm_mem_access(XSM_DM_PRIV, d)` (line 50), allowing any unprivileged PVH/HVM/PV64 guest to enumerate foreign domain existence (`-ESRCH`), dying state (`-EINVAL`), and PV vs HVM/PVH domain type (`-EINVAL` vs `-EPERM`) on Intel VMX hosts.
   - Ratings: `defect: low`, `trigger under Qubes defaults: high` (directly reachable from any unprivileged qube with no optional features).
   - Present in `r44`, `r43`, and newest upstream (`dev-qubes` HEAD `119f9b8f47`).

## Reachability Note Check (`scope.tsv`)

- `scope.tsv` says *"XENMEM_access_op only from the stub domain on its target"*.
- Actual code behavior:
  - Lines 31-52 execute for **every** unprivileged guest (PVH AppVM, HVM qube, driver domain, stub domain), not only a stub domain on its target.
  - Lines 54-56 (`vm_event_check_ring(d->vm_event_monitor)`) execute for a stub domain targeting its HVM domain (`XSM_DM_PRIV`) and dom0.
  - Lines 58-115 (`set_access`, `set_access_multi`, `get_access`) require `d->vm_event_monitor` to be enabled by dom0 (`XSM_PRIV`), so they are unreachable even from a stub domain under stock Qubes OS defaults.
- Class `G` remains accurate because all guests reach lines 39-52 and stub domains reach line 55.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0131 LEDGER.tsv`: `OK X44-0131 rows=1` (exit 0).
- Source review only; no lab tests and no PoC/exploit code written. No upstream code or public prose written (internal audit lane deliverables only).

## Model Record (from Session Transcript)

- Session model (every assistant turn, no fallback triggered): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`).
- Steps performed by `ai-gateway/gemini/gemini-4-neon`:
  - Source reading and caller/callee tracing (`r44` `xen/common/mem_access.c` and callers/callees)
  - Per-function ledger and timestamp recording (`LEDGER.tsv`, `LEDGER.times`)
  - Exhaustive 12-class bug checklist (`CHECKLIST.md`)
  - Upstream duplicate search, `r43` comparison, `xenidx.py` variant search, and lead write-up (`FINDINGS.md`)
  - Ledger validation and lane summary (`SUMMARY.md`, `STATUS`)
