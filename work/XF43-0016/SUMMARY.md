# Summary for XF43-0016 (`X43-0016`, tree `r43`)

- **Chunk:** `X43-0016` (`xen/arch/x86/hvm/emulate.c:2920-3257`, 338 lines, class G, tree `r43` = Xen 4.19.6 + Qubes `release4.3` rel 9)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0016 LEDGER.tsv` -> `OK X43-0016 rows=12` (exit 0)

## Function counts
| Category | Count |
|---|---:|
| Total functions | 12 |
| `clean` | 9 |
| `lead` | 2 |
| `unreachable` | 1 |
| `not-built` | 0 |

- `unreachable` (1): `hvm_emulate_one_vm_event` (`2921-2981`), gated behind `XEN_DOMCTL_vm_event_op` and `XEN_DOMCTL_monitor_op` (`XSM_PRIV` in `xen/include/xsm/dummy.h:171`), which Qubes dom0 never enables and no untrusted qube, stub domain, or driver domain can invoke.
- `scope.tsv` check: accurate for 11 of 12 functions in this chunk (10 runtime HVM/PVH emulation/cache helpers plus `hvmemul_cache_init` run at dom0 vCPU creation); `hvm_emulate_one_vm_event` is unreachable under Qubes defaults.

## Leads by confidence
1. **`X43-0016-01`** (`xen/arch/x86/hvm/emulate.c:3159`, `hvmemul_cache_disable`) — `defect: high`, `trigger under Qubes defaults: medium`
   - `hvm_domain_relinquish_resources` (`hvm.c:748-749`) frees and NULLs `v->arch.hvm.hvm_io.cache` via `hvmemul_cache_destroy(v)` during `domain_kill`, before `vlapic_destroy(v)` (`vlapic.c:1705`, called only later from RCU `complete_domain_destroy`) kills `vlapic->init_sipi.tasklet`. Any default PVH or HVM qube (`has_vlapic(d)` via `X86_EMU_LAPIC`) can schedule `vlapic_init_sipi_action` via LAPIC ICR `APIC_DM_INIT`/`APIC_DM_STARTUP` writes; racing with teardown reaches `hvmemul_cancel` -> `hvmemul_cache_disable` with no NULL check or lock, causing a Xen Ring-0 NULL dereference (host panic) or xenheap UAF write.
   - Present identically in `r44` (`emulate.c:3095-3103`, `hvm.c:763-764`, `vlapic.c:1725`) and newest upstream `dev-qubes` (`119f9b8f47`). Duplicate cross-reference: independently identified from the `vlapic_destroy` side in `r44` lane `XF44-0054` (`/srv/qubes-lab/tracker/work/XF44-0054/FINDINGS.md`, `X44-0054-01`).
2. **`X43-0016-02`** (`xen/arch/x86/hvm/emulate.c:3228`, `hvmemul_write_cache`) — `defect: medium`, `trigger under Qubes defaults: low`
   - When a `> 8`-byte read via `__hvm_copy` hits an already-cached `1..8`-byte sub-chunk in `hvmemul_read_cache` and misses a later sub-chunk, `hvmemul_read_cache` returns `false`, `__hvm_copy` re-fetches all bytes from live guest memory, and `hvmemul_write_cache` (`3228-3233`) overwrites the previously cached slot with fresh guest-mutated RAM. This breaks the replay-cache single-observation invariant and can hit `ASSERT_UNREACHABLE()`/`ASSERT()` in `hvmemul_phys_mmio_access` (`emulate.c:1036,1055,1064`) on `CONFIG_DEBUG=y` builds, but on Qubes release builds (`# CONFIG_DEBUG is not set`) bounds checks contain the effect to inconsistent guest emulation or self-crash of the calling guest.
   - Present identically in `r44` (`emulate.c:3145-3185`) and newest upstream `dev-qubes` (`119f9b8f47`). Duplicate cross-reference: tracked in `r44` lane `XF44-0033` (`/srv/qubes-lab/tracker/work/XF44-0033/FINDINGS.md`, `X44-0033-01`) and verified in `/srv/qubes-lab/tracker/work/XV-004/VERIFY.md:124-125`.

## Models used (from session transcript)
- Source audit, per-function ledger, bug-class cross-check, duplicate/variant/r44 analysis, and internal lane documentation (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`; 100% of assistant turns in this session transcript, no refusal fallbacks). No patch, PR, issue, or public prose was written.
