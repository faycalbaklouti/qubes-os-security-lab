# Summary — XF44-0061 (`X44-0061`, `xen/arch/x86/hvm/vmx/vmx.c:4175-5043`)

## Counts
- **Functions reviewed:** 6
- **Clean:** 4 (`lbr_tsx_fixup`, `sign_extend_msr`, `ler_to_fixup`, `lbr_fixup`)
- **Lead:** 2 (`vmx_vmexit_handler`, `vmx_vmenter_helper`)
- **Unreachable:** 0
- **Not-built:** 0
- **Ledger gate:** `OK X44-0061 rows=6` (`ledger_check.py X44-0061 LEDGER.tsv`)

## Leads by Confidence

### High defect, High trigger under Qubes defaults (New — not in tracker)
- **`LEAD X44-0061-01`** | `xen/arch/x86/hvm/vmx/vmx.c:4562` | Host `BUG_ON` panic on `EXIT_REASON_TASK_SWITCH` when stub domain injects zero-length software event.
  - `EXIT_REASON_TASK_SWITCH` (`vmx.c:4559-4562`) calls `get_instruction_length()` (`vmx.c:3204-3211`, release-build `BUG_ON((len < 1) || (len > MAX_INST_LEN))`) whenever `source == 3` and `MASK_EXTR(idtv_info, INTR_INFO_INTR_TYPE_MASK) > 3`.
  - Under Qubes OS defaults (`# CONFIG_XSM is not set`, `# CONFIG_DEBUG is not set`, PV64 Linux stub domains on HVM qubes such as `sys-net` and `sys-usb`), a compromised stub domain can call `XEN_DMOP_inject_event` (`dm.c:302-323`) with `type` in `{4, 5, 6}` and `insn_len = 0` (`error_code = ~0u`). On Intel CPUs with `IA32_VMX_MISC[30] == 1`, VM entry succeeds with `VM_ENTRY_INSTRUCTION_LEN = 0`, and delivery through a 32-bit IDT Task Gate produces `VM_EXIT_INSTRUCTION_LEN = 0`, panicking the host.
  - Unfixed in `r44`, `r43`, and upstream Xen `4.23-unstable` (`119f9b8f47`). Not covered by earlier tracker items `EXP-U19-05` / `X44-0035-01` (which only identified debug-only `ASSERT()`s and did not validate `insn_len`).

### High defect, Low trigger under Qubes defaults (Duplicate of existing tracker patch, unfixed upstream)
- **`LEAD X44-0061-02`** | `xen/arch/x86/hvm/vmx/vmx.c:4947` | Early `goto out` when `!cpu_has_vmx_vpid` skips all runtime `INVEPT` flushes for EPT.
  - `vmx_vmenter_helper()` (`vmx.c:4947-4948`) jumps past the `paging_mode_hap()` `__invept()` block (`vmx.c:4980-5020`), which is the only runtime `INVEPT` site for `ept_sync_domain()`. Requires `vpid=0` on the Xen command line (`opt_vpid_enabled` defaults to `true`) or hardware/L0 exposing EPT without VPID.
  - Unfixed in `r44`, `r43`, and upstream Xen `4.23-unstable` (`119f9b8f47`). Duplicate of existing unsubmitted tracker finding `patches/verified/saturation/s1-xen-boot/0002-x86-vmx-do-not-skip-INVEPT-in-vmx_vmenter_helper-whe.patch` / `work/H2-public-fixes/verdicts.json:48`.

## Non-Threat-Model / Known-XSA Notes Observed in Chunk
- **Missing `XSA-518 / CVE-2026-79611` (`vmx.c:4412-4426`):** Both `r44` (`4.22.0-1`) and `r43` (`4.19.6-9`) still lack upstream commit `1017562ac0f2` (2026-09-29, checking `!(vmread(GUEST_IA32_DEBUGCTL) & IA32_DEBUGCTLMSR_BTF)` in `#DB` STI/MovSS fixup). Guest-only VM-entry failure (`domain_crash`), already published as XSA-518 and fixed upstream.
- **Missing TDX instruction handling (`vmx.c:4681-4691`):** `r44` lacks upstream commit `755c9fbbfe` (2026-09-22) handling `EXIT_REASON_SEAMCALL` and `EXIT_REASON_TDCALL`, causing CPL 0 guest `domain_crash()` instead of `#UD` on TDX-capable hardware (guest-only self-DoS).
- **`EXIT_REASON_NOTIFY` NMI unblocking (`vmx.c:4847-4848`):** Calls `undo_nmis_unblocked_by_iret()` without checking `!(idtv_info & INTR_INFO_VALID_MASK)` (unlike lines `4375`, `4766`, and `4817`). Guest-only impact (stuck virtual NMI blocking or guest VM-entry failure / `domain_crash()`), no host or cross-domain impact.
- **`scope.tsv` refinement:** `scope.tsv` lists only HVM/PVH guests for `xen/arch/x86/hvm/vmx/vmx.c`, omitting that PV64 Linux stub domains feed `vmx_vmexit_handler()` via `XEN_DMOP_inject_event` -> `hvm_do_resume()` -> `vmx_inject_event()`, and PCI-passthrough driver domains reach `vmx_pi_do_resume()` and non-noop `vmx_wbinvd_intercept()`.

## Model Record (from transcript)
- **Source audit, bug-class checklist, duplicate/variant checks, and report writing:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant turns in session transcript `2026-12-21T00-54-34-145Z_01a29617-d5a1-7016-ab2c-88d8cfec32d0.jsonl`, no fallback models).
- **Proof-for-publish folders:** none (source-review finder lane only).
