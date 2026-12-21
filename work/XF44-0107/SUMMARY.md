# Summary — Chunk X44-0107 (r44)

## Counts
- functions: 21
- clean: 11
- lead: 0
- unreachable: 6
- not-built: 4

## Leads by confidence
- high: 0
- medium: 0
- low: 0

## Scope and reachability note check (`scope.tsv`)
`scope.tsv` assigns class `G` and the shared note *"memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured"* to all three headers:
- `xen/arch/x86/include/asm/altp2m.h`: `altp2m_active()` is called on every HVM/PVH VM exit, EPT fault, and p2m update (always returning `false` under Qubes defaults), while `altp2m_is_eptp_valid()` and `altp2m_vcpu_idx()` are unreachable because altp2m is disabled (`nr_altp2m == 0`, `HVM_PARAM_ALTP2M == 0`). Also note `XENMEM_access_op` (`xen/common/mem_access.c:55`) is further gated by `vm_event_check_ring(d->vm_event_monitor)` (disabled under Qubes defaults) and always passes `altp2m_idx = 0`.
- `xen/arch/x86/include/asm/mem_sharing.h`: `scope.tsv` omits that `CONFIG_MEM_SHARING` is not set in Qubes `xen/.config`, so all real memory-sharing code is compiled out and only the `#else` constant stubs (`0`, `false`, `-EOPNOTSUPP`) are active.
- `xen/arch/x86/include/asm/mm.h`: Accurate for `virt_to_page`, `page_to_virt`, `get_page_from_mfn`, `put_page_and_type`, `put_page_and_type_preemptible`, and `get_page_and_type` (reached by PV64 stub domains via PV MMU/GDT/grant hypercalls and by HVM/PVH qubes via memory/grant/ioreq/viridian/physmap operations); `arch_mfns_in_directmap()` is only reached at boot or via dom0-only `XENPF_mem_hotadd`.

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0107 /srv/lanes/XF44-0107/LEDGER.tsv` -> `OK X44-0107 rows=21` (exit 0).
- `LEDGER.times` records incremental UTC timestamps as each function was audited in source order.

## Model record
- Source review, caller/input tracing, XSA history check, bug-class pass, and deliverables: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), verified from session transcript (`PI_SESSION_FILE`). No refusal fallback occurred.
