# Summary — XF43-0001 (`X43-0001`: `xen/arch/x86/domain.c:1-1078`, tree `r43`)

## Counts

- Functions reviewed: 28 (all 28 rows validated by `ledger_check.py`: `OK X43-0001 rows=28`)
- `clean`: 12
- `lead`: 1 function (`arch_domain_soft_reset`), producing 2 leads in `FINDINGS.md`
- `unreachable`: 14
- `not-built`: 1 (`_domain_struct_bits`; `CONFIG_PDX_COMPRESSION` unset in `r43` `xen/.config`)

## Leads by Confidence

1. **`X43-0001-02`** (`xen/arch/x86/domain.c:1007`, `arch_domain_soft_reset`) — `defect: high`, `trigger under Qubes defaults: high` — **Duplicate of XSA-548 (CVE-2026-142565) / tracker `11327-04` / `XF44-0002` (`X44-0002-02`)**, still unpatched in `r43` (`4.19.6-9`), `r44` (`4.22.0-1`), and `dev-qubes` (`119f9b8f47`). Unchecked `page_get_owner_and_reference(page)` (release-stripped `ASSERT( owner == d )`) followed by unconditional `put_page(page)` underflows `d->shared_info`'s `count_info` after `XENMEM_decrease_reservation` -> host `BUG()` crash. Do not file a duplicate upstream report.
2. **`X43-0001-01`** (`xen/arch/x86/domain.c:1063`, `arch_domain_soft_reset`) — `defect: high`, `trigger under Qubes defaults: low` (for the ABBA deadlock; high for the guest-only skipped time-area cleanup) — **Unfixed upstream** in `r43`, `r44`, `dev-qubes` (`119f9b8f47`), and `xsa548.patch`; matches sibling wave lane `XF44-0002` (`X44-0002-01`) on `r44`. Holding `p2m_lock(hostp2m)` (`get_gfn_query`) across `unmap_guest_area()` (`domain_lock(d)`) inverts Xen's `domain_lock -> p2m_lock` order (`hvm_vcpu_reset_state` -> `hap_update_paging_modes`), and the `gfn == INVALID_GFN` early return (`domain.c:1017-1018`) skips clearing `v->arch.time_info_guest` and unmapping `v->arch.time_guest_area`.

## `scope.tsv` Reachability Check

`scope.tsv` lists `xen/arch/x86/domain.c` as class `G` via hypercall/domctl/guest-copy paths (primarily lines 1079-2637). In chunk 1-1078 specifically, direct or indirect guest/stubdom reachability enters via:
- `init_hypercall_page` (`187-199`): guest `WRMSR` to the Xen hypercall MSR (`traps.c:1047`), omitted from `scope.tsv`.
- `update_guest_memory_policy` (`259-282`): vCPU context switch / `VCPUOP_register_*` time/runstate updates.
- `arch_vcpu_regs_init` (`545-553`): HVM LAPIC INIT/SIPI (`vlapic_init_sipi_one` -> `hvm_vcpu_reset_state`).
- `arch_domain_shutdown` (`954-958`): guest `SCHEDOP_shutdown`, triple fault, or `domain_crash`.
- `arch_domain_pause` (`960-964`) and `arch_domain_unpause` (`966-970`): stubdom `XEN_DMOP_*` ioreq ops (`XSM_DM_PRIV`) and `HVM_PARAM_ACPI_S_STATE`.
- `arch_domain_soft_reset` (`972-1072`): HVM qubes (`sys-net`, `sys-usb`, HVM AppVMs) via `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` handled unconditionally by Qubes's `libvirt_driver_libxl.so` -> `libxl_domain_soft_reset()` -> `XEN_DOMCTL_soft_reset`.

## Model Record (from lane transcript)

- Source review, bug-class checklist, duplicate/variant checks, and deliverable authoring: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; all 239+ assistant messages in `out.jsonl`, no refusal fallback).
