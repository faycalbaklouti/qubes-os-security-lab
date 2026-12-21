# Summary for XF44-0278 (X44-0278)

- **Chunk:** `X44-0278` (`r44`, class `D0`, 1,002 lines, 26 functions across `xen/arch/x86/hvm/monitor.c:1-383`, `xen/arch/x86/hvm/save.c:1-478`, `xen/arch/x86/hvm/vm_event.c:1-141`)
- **Counts:**
  - Total functions: 26 (`built=yes`: 26)
  - `clean`: 0
  - `lead`: 3 ledger rows (`hvm_save_one`, `hvm_save`, `hvm_load`, all corresponding to 1 root-cause `code-note` defect `X44-0278-01`)
  - `unreachable`: 23 (22 dom0-only + 1 boot-only `hvm_register_savevm`)
  - `not-built`: 0
  - Leads in `FINDINGS.md`: 1 (`X44-0278-01`, `code-note`, high confidence; 0 security leads)
  - Class changes: 1 (`xen/arch/x86/hvm/save.c:hvm_register_savevm` moved `D0 -> BOOT`; 0 functions moved to `G`)
- **Gate check:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0278 LEDGER.tsv` -> `OK X44-0278 rows=26` (exit 0)

## Review Findings

- **Class verification (0 moved to `G`, 1 moved `D0 -> BOOT`):**
  - All 12 functions in `xen/arch/x86/hvm/monitor.c` and both functions in `xen/arch/x86/hvm/vm_event.c` are gated at every call site by `vm_event_is_enabled(v)` (`v->arch.vm_event != NULL`), which is allocated solely via dom0 `XEN_DOMCTL_vm_event_op` (`XSM_PRIV`, `xen/common/domctl.c:550`). Stub-domain `XENMEM_access_op` (`XSM_DM_PRIV`) fails immediately with `-ENODEV` at `xen/common/mem_access.c:55` without an active monitor ring. Qubes never enables `vm_event` rings.
  - All 11 runtime functions in `xen/arch/x86/hvm/save.c` are reachable only via `XEN_DOMCTL_gethvmcontext`, `XEN_DOMCTL_gethvmcontext_partial`, and `XEN_DOMCTL_sethvmcontext` (`xsm_domctl(XSM_PRIV)`, dom0 only; `CONFIG_MEM_SHARING` is disabled so `hvm_copy_context_and_params()` is not built).
  - `hvm_register_savevm()` (`xen/arch/x86/hvm/save.c:85-102`) is `__init` (`.init.text`), invoked only from `__initcall` hooks at Xen boot, and is moved from `D0` to `BOOT`.
- **`code-note` lead (`X44-0278-01`):**
  - In `r44` (and identical `r43`), `hvm_save_one()` (`save.c:142-143`), `hvm_save()` (`save.c:205,258`), and `hvm_load()` (`save.c:294`) omit a `d->vcpu[0] != NULL` check. If dom0 calls `XEN_DOMCTL_gethvmcontext`, `XEN_DOMCTL_gethvmcontext_partial`, or `XEN_DOMCTL_sethvmcontext` on an HVM domain between `XEN_DOMCTL_createdomain` and `XEN_DOMCTL_max_vcpus`, per-domain save/load handlers dereference `NULL` (`v->domain` or `d->vcpu[0]`), crashing Xen.
  - Already fixed in newest upstream Xen (`aws:/srv/qubes-lab/repos/xen`) by commit `811d4c7a283b` (2026-11-19). Recorded as `code-note` (not security) because only dom0 (`XSM_PRIV`) can reach these domctls.
- **No other memory-safety bugs found** in `monitor.c`, `vm_event.c`, or the remaining 9 functions of `save.c`.

## Model Record (from session transcript)

- Source review, caller/XSM analysis, upstream duplicate search, variant queries (`xenidx.py`), ledger generation, and internal lane documentation: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallback; no submitted code or public prose written).
