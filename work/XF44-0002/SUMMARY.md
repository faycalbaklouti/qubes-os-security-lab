# Summary: XF44-0002 (Chunk X44-0002, `xen/arch/x86/domain.c:1-1110`, tree `r44`)

## Counts

- Functions reviewed: 25 (all `built=yes` in `chunks/X44-0002.tsv`)
- `clean`: 10
- `lead`: 1 function (`arch_domain_soft_reset`), producing 2 distinct leads in `FINDINGS.md`
- `unreachable`: 14
- `not-built`: 0

`ledger_check.py X44-0002 LEDGER.tsv`: `OK X44-0002 rows=25` (exit 0).

## Leads by confidence

1. **`X44-0002-02`** (`xen/arch/x86/domain.c:1038`, `arch_domain_soft_reset`) — `defect: high`, `trigger under Qubes defaults: high` — **Known / duplicate of XSA-548 (CVE-2026-142565) / tracker `11327-04`**, still unpatched in both `r44` (`RELEASE-4.22.0` + `qubes-vmm-xen main 9b0525df4bcc`), `r43` (`4.19.6-9`), and `dev-qubes` (`119f9b8f47`). Unchecked `page_get_owner_and_reference(page)` (release-stripped `ASSERT( owner == d )`) followed by unconditional `put_page(page)` underflows `d->shared_info` refcount after `XENMEM_decrease_reservation` -> host `BUG()` crash. Do not file a duplicate upstream report.
2. **`X44-0002-01`** (`xen/arch/x86/domain.c:1091`, `arch_domain_soft_reset`) — `defect: high`, `trigger under Qubes defaults: low` (for the ABBA deadlock; `high` for the non-security skipped `time_guest_area` teardown on `INVALID_GFN`) — **New defect**, unfixed in `r44`, `r43`, newest upstream `dev-qubes` (`119f9b8f47`), and upstream `xsa548.patch`. Placing the per-vCPU `time_info_guest`/`time_guest_area` cleanup loop (`domain.c:1091-1095`) inside the `get_gfn_query()`..`put_gfn()` P2M write-lock region and after the `gfn == INVALID_GFN` early jump (1) acquires `domain_lock(d)` (and `unmap_domain_page_global()` / `put_page_and_type()`) inside `p2m_lock(hostp2m)`, inverting Xen's `domain_lock -> p2m_lock` order (`hvm_vcpu_reset_state`, `hvm_s3_suspend`, `vlapic_init_sipi_action`, `default_initialise_vcpu`), and (2) skips clearing `v->arch.time_info_guest` and unmapping `v->arch.time_guest_area` whenever `d->shared_info` is unmapped at soft reset.

## Check of `scope.tsv` reachability note

`scope.tsv` lists `xen/arch/x86/domain.c` as class `G` with the note:
`hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers`.

That note is inaccurate for `xen/arch/x86/domain.c` (and specifically for chunk `X44-0002`, lines 1–1110):
- `xen/arch/x86/domain.c` does not implement `sched_op`, `physdev_op`, `xen_version`, `multicall`, `XSM_DM_PRIV` domctls, or guest-memory copy helpers; `do_vcpu_op` starts at line 1672 (outside chunk `X44-0002`).
- Class `G` is still correct for chunk `X44-0002`, via these actual guest/stubdom-reachable paths under Qubes OS defaults:
  - `init_hypercall_page` (`192-204`): reached directly by HVM, PVH, and PV64 stub domains via guest WRMSR to `0x40000000`/`0x40000200` (`xen/arch/x86/msr.c:105`).
  - `update_guest_memory_policy` (`264-287`): reached on guest context switches and vCPU time updates (`update_runstate_area`, `update_secondary_system_time`).
  - `arch_vcpu_regs_init` (`497-505`): reached by HVM/PVH guests via vLAPIC `INIT`/`SIPI` (`vlapic_init_sipi_one` -> `hvm_vcpu_reset_state`) and by stub domains via `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE=3)`.
  - `arch_domain_shutdown` (`984-988`): reached by guests via `SCHEDOP_shutdown`/triple-fault/watchdog and by stub domains via `SCHEDOP_remote_shutdown`/`XEN_DMOP_remote_shutdown`; Qubes enables `<viridian/>` by default on all HVM and PVH qubes (`qubes-core-admin/templates/libvirt/xen.xml:83`).
  - `arch_domain_pause` (`990-994`) and `arch_domain_unpause` (`996-1000`): reached by stub domains on their target HVM domain via `HVMOP_set_param` (`HVM_PARAM_ACPI_S_STATE` = 3/0, `HVM_PARAM_IDENT_PT`, allowed under `XSM_TARGET`).
  - `arch_domain_soft_reset` (`1003-1103`): reached indirectly by any HVM or PVH qube via `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` (or stubdom remote shutdown reason 5) because Qubes's shipped `libvirt_driver_libxl.so` unconditionally invokes `libxl_domain_soft_reset()` -> `XEN_DOMCTL_soft_reset`.
  - `default_idle` (`86-99`), `idle_loop` (`140-179`), `arch_vcpu_destroy` (`575-591`), and `arch_domain_destroy` (`960-982`): indirectly entered on guest halt/block or post-destroy RCU teardown, with no guest-controlled inputs.
  - The other 14 functions in lines 1–1110 are boot-only, CPU-hotplug-only, or dom0 `XSM_PRIV`-only (`unreachable`).

## Minor non-security dom0-only observation

- `arch_sanitise_domain_config()` (`xen/arch/x86/domain.c:694-695`): logs `config->flags` instead of `config->altp2m.opts` in the `dprintk` message `"Invalid altp2m options selected: %#x\n"`. Dom0-only diagnostic typo; not a security issue and not recorded as a lead.

## Model disclosure

From this lane's own transcript (`/srv/lanes/XF44-0002/out.jsonl` and `lane.conf`), all steps were executed by a single model with no refusal fallbacks:
- Source review, caller/callee tracing, bug-class checklist, `r43`/upstream/tracker duplicate checks, `xenidx.py` variant search, and internal deliverables (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning effort `xhigh`).
- No submitted code, patches, or public human-facing prose were written in this lane.
