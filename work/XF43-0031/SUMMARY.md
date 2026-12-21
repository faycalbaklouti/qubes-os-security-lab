# Summary — XF43-0031 (Chunk X43-0031)

- **Chunk:** `X43-0031` | tree `r43` | class `G` | `xen/arch/x86/x86_64/traps.c:1-398` (398 lines)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0031 LEDGER.tsv` -> `OK X43-0031 rows=10` (exit 0)

## Counts
- **Functions:** 10
- **clean:** 7 (`print_xen_info`, `read_registers`, `get_hvm_registers`, `_show_registers`, `show_registers`, `write_stub_trampoline`, `subarch_percpu_traps_init`)
- **lead:** 1 (`show_page_walk`)
- **unreachable:** 2 (`vcpu_show_registers`, `do_double_fault`)
- **not-built:** 0

## Leads by confidence
1. **`X43-0031-01`** (`xen/arch/x86/x86_64/traps.c:207`, `show_page_walk`) — **defect: high**, **trigger under Qubes defaults: low**
   - `show_page_walk()` walks active PV64 guest page tables with IRQs enabled and `printk()` between levels without locking or acquiring page/type references (unlike `spurious_page_fault()` + `_get_page_type()`'s `FLUSH_TLB | FLUSH_NO_ASSIST`), allowing a concurrent second vCPU of the same PV64 domain to unlink and retype an L3 or empty L2 page-table page to `PGT_writable_page` and inject a present non-PSE entry pointing to an `mfn_valid` unmapped directmap hole MFN, triggering an unhandled Xen ring-0 `#PF` host panic on release builds (`NDEBUG`). Same code exists in `r44` (`xen/arch/x86/traps.c:320-380`) and upstream HEAD (`119f9b8f47`). Trigger rating under Qubes defaults is `low` because Qubes AppVMs default to PVH and `libxl` hardcodes PV64 stub domains to `max_vcpus = 1` (`libxl_dm.c:2082`), so reaching the race requires a multi-vCPU PV64 guest (`virt_mode=pv`, where Qubes defaults `vcpus=2`).

## Check of `scope.tsv` reachability note
`scope.tsv` classifies `r43:xen/arch/x86/x86_64/traps.c` as class `G` with note:
`PV exception, privileged-op, descriptor and callback handling; the stub domains of HVM qubes are PV64`.

Class `G` is correct, but the note is inaccurate in three ways:
1. This file contains no PV privileged-op, descriptor, or callback handlers (those live under `xen/arch/x86/pv/`). It contains x86_64 register-dumping helpers, `show_page_walk()`, `do_double_fault()`, and per-CPU PV SYSCALL/SYSENTER trampoline/MSR setup.
2. Reachability is not limited to PV64 stub domains: **HVM and PVH qubes** (including driver domains) also reach `show_registers()`, `get_hvm_registers()`, `_show_registers()`, and `print_xen_info()` via `__domain_crash()` (`xen/common/domain.c:1068`) -> `show_execution_state()` (`xen/arch/x86/traps.c:651`) and via `hvm_triple_fault()` (`xen/arch/x86/hvm/hvm.c:1740`).
3. `vcpu_show_registers()` is unreachable by untrusted guests (called only by dom0/serial debug keyhandler `'0'` on `hardware_domain`, as `hvm_triple_fault()` passes `v == current` and returns early at `arch/x86/traps.c:674`), `do_double_fault()` has a DPL=0 `#DF` IST gate, and `write_stub_trampoline()`/`subarch_percpu_traps_init()` run only at CPU bringup/S3 resume (though PV64 guests execute the emitted SYSCALL/CSTAR trampoline code at runtime). Only `show_page_walk()` is specifically PV64 guest-reachable.

## Model record (from session transcript)
- **Source audit, caller tracing, ledger authoring, bug-class pass, duplicate/variant checks, and report drafting:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript; no refusal fallbacks occurred).
- No fix code or public prose was written (source-review finder lane only).
