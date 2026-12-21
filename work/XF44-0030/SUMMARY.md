# Summary: Lane XF44-0030 (Chunk X44-0030, tree r44)

## Scope and Counts
- Chunk: `X44-0030` (`r44`, class `G`, `G02 HVM emulation`, 485 lines)
  - `xen/arch/x86/hvm/asid.c:1-150` (5 functions)
  - `xen/arch/x86/hvm/domain.c:1-335` (2 functions)
- Function verdicts (`LEDGER.tsv`, verified `OK X44-0030 rows=7` by `ledger_check.py`):
  - Total functions: 7
  - `clean`: 5 (`hvm_asid_flush_vcpu_asid`, `hvm_asid_flush_vcpu`, `hvm_asid_flush_core`, `hvm_asid_handle_vmenter`, `check_segment`)
  - `lead`: 2 functions (`hvm_asid_init`, `arch_set_info_hvm_guest`), yielding 3 distinct defect leads in `FINDINGS.md`
  - `unreachable`: 0
  - `not-built`: 0
- `scope.tsv` reachability verification:
  - Both files are correctly class `G` (reached by HVM and PVH qubes; not reached by PV64 stub domains).
  - For `xen/arch/x86/hvm/domain.c`, the generic directory note in `scope.tsv` says VM-exit emulation/CPUID/MSR/FPU/instruction emulator; the actual guest entry point is the `VCPUOP_initialise` hypercall (`arch_initialise_vcpu` / `compat_common_vcpu_op`).
  - For `xen/arch/x86/hvm/asid.c`, `hvm_asid_init` is invoked by host boot, AP online, and ACPI S3 resume rather than directly by a VM-exit, though its state isolates every HVM/PVH guest on that core.

## Leads by Confidence / Triggerability under Qubes Defaults
1. **`X44-0030-02` | `xen/arch/x86/hvm/domain.c:268`** (`defect: high`, `trigger under Qubes defaults: high`): `arch_set_info_hvm_guest` lets any unprivileged HVM or PVH qube (`vcpus >= 2`, Qubes default is 2) enable `CR4.PKE` via `VCPUOP_initialise` without setting `X86_XCR0_PKRU` in `v->arch.xcr0_accum`. This bypasses the XSA-220 fix (`de20bb6c4f65`, which patched only `hvm_set_cr4`), causing `fpu_xrstor`/`fpu_xsave` to skip `PKRU` on context switch and letting a guest read another HVM/PVH domain's hardware `PKRU` register via `RDPKRU` or share a 32-bit `PKRU` covert channel via `WRPKRU`/`RDPKRU` on PKU-capable Intel and AMD hosts. Present in `r43`, `r44`, and upstream Xen HEAD (`119f9b8f47`).
2. **`X44-0030-01` | `xen/arch/x86/hvm/asid.c:69`** (`defect: high`, `trigger under Qubes defaults: medium`): `hvm_asid_init` unconditionally resets `core_asid_generation = 1` and `next_asid = 1` on ACPI S3 resume and CPU online (introduced by commit `2f5d40aab98f` under a false assumption that all vCPUs migrate and flush their ASIDs). On AMD SVM hosts, `svm_cpu_down` does not clear vCPU `launch_core` or flush vCPU ASIDs (unlike VMX `vmx_cpu_down`), so vCPUs retaining their pre-S3/pre-offline `launch_core` and `(n1asid.generation, n1asid.asid)` falsely match `core_asid_generation` once it climbs back to their saved generation, causing two domains to run with the same hardware ASID and `TLB_CTRL_NO_FLUSH`. Present in `r43`, `r44`, and upstream Xen HEAD (`119f9b8f47`).
3. **`X44-0030-03` | `xen/arch/x86/hvm/domain.c:199`** (`defect: high`, `trigger under Qubes defaults: low`): `arch_set_info_hvm_guest` writes `v->arch.hvm.guest_cr[0]` (and `guest_cr[3,4]`, `guest_efer`, `user_regs`) before checking CR4, EFER, and shadow CR3. On `CONFIG_SHADOW_PAGING=y` Xen builds, a failed `VCPUOP_initialise` leaves `guest_cr[0] & X86_CR0_PG` set with `v->arch.guest_table == pagetable_null()` and `v->is_initialised == 0`, so a subsequent vLAPIC SIPI invokes `hvm_vcpu_reset_state` -> `put_page(mfn_to_page(0))`. Unreachable on stock Qubes OS hypervisors because `# CONFIG_SHADOW_PAGING is not set` in both `r43` and `r44` `xen/.config`. Present in `r43`, `r44`, and upstream Xen HEAD (`119f9b8f47`).

## Model Record (from session transcript)
- Session transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0030--/2026-12-21T00-15-15-827Z_01a295f3-d973-76a7-aeec-b31deb230a45.jsonl`
- Finding, source audit, caller/variant/duplicate analysis, checklist, and report writing: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant turns, no refusal-fallback model used).
- Patch, live testing, and submission prose: not performed (source-review-only finder lane).
