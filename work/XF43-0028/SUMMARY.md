# Summary: XF43-0028 (Chunk X43-0028)

Chunk: `X43-0028` | tree `r43` (Xen 4.19.6 + qubes-vmm-xen `release4.3` rel 9, including patch `0301`) | class `G` | `xen/arch/x86/pv/ro-page-fault.c:1-417`.

## Counts
- Total functions: 9
- `clean`: 5 (`pv_emul_is_mem_write`, `ptwr_emulated_read`, `ptwr_emulated_write`, `ptwr_emulated_cmpxchg`, `ptwr_do_page_fault`)
- `lead`: 3 (`ptwr_emulated_update`, `pv_ro_page_fault`, `ptwr_emulated_insn_fetch`)
- `unreachable`: 1 (`mmio_ro_do_page_fault`, gated on `is_hardware_domain(currd)` at `ro-page-fault.c:366` and `traps.c:1574` — dom0-only under Qubes defaults)
- `not-built`: 0

## Leads by confidence
1. `X43-0028-01` (`xen/arch/x86/pv/ro-page-fault.c:162`, `ptwr_emulated_update`): `defect: high`, `trigger under Qubes defaults: low`. Incomplete XSA-273 fix: the PV32 PAE upper-half write fixup strips `_PAGE_PRESENT` after `get_page_from_l1e()` fails and writes the resulting non-present L1 PTE directly into `*pl1e` at line 202 without calling `pv_l1tf_check_l1e()`, allowing a PV32 guest to install an L1TF-vulnerable non-present PTE in its active page tables. Present in `r43`, `r44`, and upstream `4.23-unstable` (`119f9b8f47`), but compiled out under Qubes defaults because `r43`/`r44` `xen/.config` disables `CONFIG_PV32`.
2. `X43-0028-02` (`xen/arch/x86/pv/ro-page-fault.c:346`, `pv_ro_page_fault`): `defect: medium`, `trigger under Qubes defaults: high`. Unpatched XSA-551 (`CVE-2026-142568`, upstream `2bd1a40c2a34`, `stable-4.19` `43da705865`) hunk: `pv_ro_page_fault()` hardcodes 64-bit `addr_size`/`sp_size` for PV64 domains without calling `pv_emul_read_descriptor(regs->cs, ...)`, mis-emulating compat-mode kernel writes from PV64 stub domains. `ctxt.cpu_policy` is already set at line 357 so no host NULL dereference occurs in this file (the host-crash half of XSA-551 is in `emul-priv-op.c`). Also unpatched in `r44` (4.22.0-1).
3. `X43-0028-03` (`xen/arch/x86/pv/ro-page-fault.c:54`, `ptwr_emulated_insn_fetch`): `defect: low`, `trigger under Qubes defaults: high`. Missing `!bytes` check before `copy_from_guest_pv()`: when `x86_emulate()` validates a non-canonical near-`CALL` target with `(NULL, offset, 0)`, `copy_from_guest_pv()` calls `memset(NULL, 0, 0)` and returns `0` (`X86EMUL_OKAY`), allowing the stack PTE write to commit before `iret_exit_to_guest` traps `#GP` (or injects `#DB` if `EFLAGS.TF` is set). Present in `r43`, `r44`, and `4.23-unstable`; no host crash or isolation break (`_ASM_PRE_EXTABLE(.Lft0, handle_exception)` recovers safely).

## Reachability notes vs `scope.tsv`
- `scope.tsv` marks `xen/arch/x86/pv/ro-page-fault.c` as class `G` ("PV exception, privileged-op, descriptor and callback handling; the stub domains of HVM qubes are PV64").
- Verified against `r43` source: accurate for `pv_ro_page_fault`, `pv_emul_is_mem_write`, and the six `ptwr_*` functions because a PV64 stub domain can self-enable `VMASST_TYPE_writable_pagetables` via `HYPERVISOR_vm_assist()` (`PV64_VM_ASSIST_MASK` at `asm/domain.h:782`). By contrast, `mmio_ro_do_page_fault` (including Qubes patch `0301` lines 336-339) is gated by `is_hardware_domain(currd)` (`ro-page-fault.c:366`, `traps.c:1574`), so only trusted dom0 can reach it under Qubes defaults.

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X43-0028 /srv/lanes/XF43-0028/LEDGER.tsv`: `OK X43-0028 rows=9`
- Verified `LEDGER.times` sequential timestamps across all 9 functions in source order.
- Verified `FINDINGS.md` `## LEAD` headers match `wave_status.py` `LEAD_RE`.

## Model disclosure
- Source audit, ledger, 12-class checklist, duplicate/r44/variant checks, findings, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; verified from session transcript `/root/.omo/agent/sessions/--srv-lanes-XF43-0028--/2026-12-21T05-16-28-211Z_01a29707-9cb3-7ddd-95b9-e9a4d03f633f.jsonl`, all assistant turns on `ai-gateway/gemini/gemini-4-neon`, zero refusal fallbacks).
