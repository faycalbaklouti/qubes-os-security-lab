# Summary — XF43-0017 (`X43-0017`, `r43`, `xen/arch/x86/hvm/hvm.c:1-1470`)

## Counts

- **Functions reviewed:** 37
- **Clean:** 19
- **Lead:** 1
- **Unreachable:** 17
- **Not-built:** 0
- **`ledger_check.py` gate:** `OK X43-0017 rows=37` (exit 0)

## Leads by Confidence

### High defect / Medium trigger under Qubes defaults
- **`LEAD X43-0017-01` | `xen/arch/x86/hvm/hvm.c:534` | Unvalidated stubdom `XEN_DMOP_inject_event` fields passed to `hvm_inject_event()` in `hvm_do_resume()`**
  - Missing validation in `dm.c:inject_event()` (`dm.c:301-322`) and `hvm_do_resume()` (`hvm.c:529-537`) passes stub-domain-controlled `type`, `vector`, `error_code`, and `insn_len` directly to `hvm_inject_event()`.
  - On Intel VT-x CPUs with `MSR_IA32_VMX_MISC[30] == 1`, injecting a software interrupt/exception (`type` 4/5/6) with `insn_len == 0` into a target HVM vCPU in 32-bit protected mode whose IDT has a task gate at that vector reaches the active release-build `BUG_ON((len < 1) || (len > MAX_INST_LEN))` in `get_instruction_length()` (`xen/arch/x86/hvm/vmx/vmx.c:3087`), panicking the host. On debug builds (`CONFIG_DEBUG=y`, off in Qubes), mismatched `type`/`vector`/`error_code` also trips `ASSERT()` panics on both VMX and SVM.
  - Identical code exists in `r44` and newest upstream `dev-qubes` (`119f9b8f47`).
  - **Duplicate status:** Already tracked in `/srv/qubes-lab/tracker` as `EXP-U19-05` (original missing-validation finding, whose held patch omitted `insn_len`), `LEAD X44-0035-01` (`work/XF44-0035/FINDINGS.md`), `X44-0060-01`, and `work/XV-004/VERIFY.md:151-154`.

## Additional Observations

- **`scope.tsv` reachability refinement:** `scope.tsv` describes `xen/arch/x86/hvm/hvm.c` as reached by HVM and PVH qubes (nested virt and vPMU off by default). In lines 1-1470 specifically, PV64 Linux stub domains also reach `hvm_do_resume()` (`XEN_DMOP_inject_event` / `vcpu_ioreq_handle_completion()`) and `hvm_migrate_pirq()` (`XEN_DOMCTL_bind_pt_irq`), and PCI-passthrough driver domains (`sys-net`, `sys-usb`) reach `hvm_migrate_pirqs()`, `migrate_pirq()`, and `hvm_migrate_pirq()`. Meanwhile, 17 of the 37 functions in lines 1-1470 are boot-only (`__init` / `__initcall`), `vm_event`-gated, or dom0-only (`XSM_PRIV`).
- **Clear dom0-only bug noted (not a security issue under the Qubes threat model):** `hvm_save_cpu_msrs()` (`xen/arch/x86/hvm/hvm.c:1392-1470`) leaves 4 bytes of unnamed alignment padding between `struct hvm_msr.count` (offset 0) and `struct hvm_msr.msr[]` (offset 8) uninitialized in the `xmalloc_bytes()` buffer allocated by `XEN_DOMCTL_gethvmcontext` (`xen/arch/x86/domctl.c:430`) and `hvm_save_one()` (`xen/arch/x86/hvm/save.c:149`), copying 4 uninitialized Xen heap bytes to dom0 (dom0 is trusted under `XSM_PRIV`).

## Model Record

From this session's transcript (`PI_SESSION_FILE`):
- **All steps (source audit, ledger, bug-class pass, duplicate/variant checks, findings, summary):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns, no refusal fallbacks).
