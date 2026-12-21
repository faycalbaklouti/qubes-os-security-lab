# Summary — XF44-0314 (Chunk X44-0314, tree r44)

## Chunk
- Chunk ID: `X44-0314`
- Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue)
- Class: `G` (raised from `D0` by the compile-unit header rule for `coverage.h` and `smp.h`)
- Files (6 files, 739 lines):
  - `xen/include/xen/bsearch.h:1-50`
  - `xen/include/xen/coverage.h:1-19`
  - `xen/include/xen/hypfs.h:1-209`
  - `xen/include/xen/smp.h:1-79`
  - `xen/include/xen/vm_event.h:1-125`
  - `xen/include/xen/vpci.h:1-257`

## Counts
- Total functions: `18`
- `clean`: `0`
- `lead`: `0`
- `unreachable`: `8` (`bsearch`, `sysctl_cov_op`, `hypfs_string_set_reference`, `on_each_cpu`, `vm_event_claim_slot`, `vm_event_claim_slot_nosleep`, `vmsix_entry_nr`, `vpci_reset_device`)
- `not-built`: `10` (`vm_event_check_ring`, `vm_event_cleanup`, `vm_event_domctl`, `vpci_reinit_ext_capabilities`, `vpci_assign_device`, `vpci_deassign_device`, `vpci_dump_msi`, `vpci_read`, `vpci_write`, `vpci_process_pending`)

## Leads by confidence
- High: `0`
- Medium: `0`
- Low: `0`

## Gate verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0314 LEDGER.tsv` -> `OK X44-0314 rows=18` (exit 0).
- `LEDGER.times` records 18 incremental UTC timestamps (`2026-12-21T04:01:32Z` through `2026-12-21T04:09:07Z`) in source order.

## Notes on `scope.tsv` reachability
- All six `scope.tsv` reachability notes were verified against `r44`. `coverage.h` (`sysctl_cov_op`) and `smp.h` (`on_each_cpu`) were elevated to class `G` only via the compile-unit header rule; neither inline function itself is reachable by an untrusted guest, stub domain, or driver domain under Qubes defaults. For `vm_event.h`, `XEN_DOMCTL_vm_event_op` with `XEN_VM_EVENT_GET_VERSION` (`xen/common/domctl.c:515-522`) deliberately bypasses XSM to return the constant `VM_EVENT_INTERFACE_VERSION` via out-of-line `xen/common/vm_event.c:595`, while all ring and monitor setup operations remain gated by `xsm_domctl(XSM_PRIV)` (`domctl.c:550`) and the header's inline `vm_event_domctl` stub is not compiled (`CONFIG_VM_EVENT=y`).

## Model record
- Source review, caller/input tracing, ledger authoring, 12-class checklist, findings, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), verified from session transcript (no refusal fallbacks occurred).
