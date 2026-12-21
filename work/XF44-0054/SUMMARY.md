# Summary — XF44-0054 (`X44-0054`, `xen/arch/x86/hvm/vlapic.c:1480-1739`, tree `r44`)

## Counts
- Functions reviewed: 13
- `clean`: 0
- `lead`: 1
- `unreachable`: 12
- `not-built`: 0

Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X44-0054 LEDGER.tsv` -> `OK X44-0054 rows=13`.

## Scope note check
`scope.tsv` classifies `xen/arch/x86/hvm/vlapic.c` as class `G` (HVM/PVH emulation). Within lines `1480-1739`, 12 functions are unreachable by guests, stub domains, or driver domains under Qubes defaults (`lapic_rearm`, `lapic_save_hidden`, `lapic_save_regs`, `lapic_load_fixup`, `lapic_check_common`, `lapic_check_hidden`, `lapic_load_hidden`, `lapic_check_regs`, `lapic_load_regs`, and `vlapic_init` require `XSM_PRIV` domctls with `CONFIG_MEM_SHARING` disabled; the two `__hvm_register_LAPIC*_save_and_restore` helpers are boot-time `__initcall` functions). The remaining function, `vlapic_destroy` (`1718-1730`), interacts with the guest-scheduled `vlapic->init_sipi.tasklet` reachable from every HVM and PVH qube.

## Leads by confidence
1. **`X44-0054-01`** (`xen/arch/x86/hvm/vlapic.c:1725`, `vlapic_destroy`) — `defect: high`, `trigger under Qubes defaults: medium`
   - `vlapic_destroy` is the only call site of `tasklet_kill(&vlapic->init_sipi.tasklet)`, invoked per-vCPU in descending order during `complete_domain_destroy`. Because `vlapic_ipi` schedules `init_sipi.tasklet` without taking a domain reference and `hvm_domain_relinquish_resources` destroys `hvmemul_cache` without killing the tasklet, an in-flight `vlapic_init_sipi_action` can dereference NULL/freed `v->arch.hvm.hvm_io.cache` in `hvmemul_cache_disable` during `domain_kill` or access destroyed higher-numbered vCPUs (`vlapic->regs`, VMCS, `sched_unit`) during `complete_domain_destroy`.
   - Also present in `r43` (Xen 4.19.6-9) and unpatched in newest upstream Xen (`119f9b8f47`).

## Model record
- Source review, ledger, checklist, duplicate/variant checks, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; verified from session transcript, no fallback models invoked).
- No fix code, upstream prose, or public proof folders were written (source-review-only lane).
