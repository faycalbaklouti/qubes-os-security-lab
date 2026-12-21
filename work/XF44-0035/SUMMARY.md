# Summary: XF44-0035 (Chunk X44-0035)

- **Chunk:** `X44-0035` (`tree r44`, class `G`, `xen/arch/x86/hvm/hvm.c:1-1486`, 1,486 lines)
- **Ledger gate:** `OK X44-0035 rows=37` (`ledger_check.py`)

## Function Counts
- **Total functions:** 37
- **clean:** 20
- **lead:** 1 (`hvm_do_resume`)
- **unreachable:** 16 (5 boot-only `__init`/`__initcall` or host physical CPU hotplug; 1 `vm_event`-gated disabled by Qubes defaults; 10 dom0-only `XSM_PRIV` domctl paths for domain creation, TSC configuration, and HVM save/restore)
- **not-built:** 0 (all 37 functions are `built=yes` in `chunks/X44-0035.tsv`)

## Leads by Confidence
- **Medium defect / Low trigger under Qubes defaults (1):**
  - `LEAD X44-0035-01` | `xen/arch/x86/hvm/hvm.c:545` | Unvalidated `XEN_DMOP_inject_event` fields passed to `hvm_inject_event()` in `hvm_do_resume()` — stubdom-reachable missing validation (`dm.c:302-323` -> `hvm.c:545` -> `hvm.c:1767-1805`, `vmx.c:2012,2108`, `svm.c:1272,1352`); panics `CONFIG_DEBUG=y` hosts, while Qubes ships `# CONFIG_DEBUG is not set` (release builds only fail VM entry and crash the target HVM guest). Present in `r44`, `r43`, and newest upstream `dev-qubes`; **duplicate of existing tracker finding `EXP-U19-05`** (`[bug:low]`, tracker-only, not submitted upstream).

## Notes on `scope.tsv` and Non-Security Observations
- **`scope.tsv` reachability refinement:** `scope.tsv` lists HVM/PVH guests for `xen/arch/x86/hvm/hvm.c` but omits that in lines 1-1486 PV64 Linux stub domains reach `hvm_do_resume()` via `XEN_DMOP_inject_event` / `vcpu_ioreq_handle_completion()` and PCI-passthrough driver domains reach `hvm_migrate_pirqs()` / `migrate_pirq()` / `hvm_migrate_pirq()`, while 16 of the 37 functions are boot-only, `vm_event`-only, or dom0-only (`XSM_PRIV`).
- **Clear dom0-only bug noted (non-security under Qubes threat model):** `hvm_save_cpu_msrs()` (`hvm.c:1408-1486`) leaves the 4-byte alignment padding between `struct hvm_msr.count` (offset 0) and `struct hvm_msr.msr[]` (offset 8) uninitialized in the `xmalloc_bytes()` buffer allocated by `XEN_DOMCTL_gethvmcontext` (`domctl.c:511`), copying 4 uninitialized Xen heap bytes to dom0.

## Models Used (from session transcript)
- **Source review, caller/callee tracing, bug-class audit, duplicate/variant search, and lane notes:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant messages in session transcript, no refusal fallback).
