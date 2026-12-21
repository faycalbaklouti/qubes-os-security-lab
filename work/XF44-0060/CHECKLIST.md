# Bug-Class Checklist — X44-0060 (`xen/arch/x86/hvm/vmx/vmx.c:2952-4174`, tree r44)

## Scope and `scope.tsv` reachability verification

`scope.tsv` marks `xen/arch/x86/hvm/vmx/vmx.c` as class `G` ("HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"). That classification matches the file as a whole. For chunk `X44-0060` (`vmx.c:2952-4174`) specifically:

- Guest-reachable VM exit and emulation paths (HVM and PVH qubes): `pi_notification_interrupt` (via posted-interrupt IPI/VT-d notification), `get_instruction_length`, `update_guest_eip`, `vmx_dr_access`, `vmx_invlpg` (via `hvmemul_tlb_op` -> `paging_invlpg`), `vmx_vmfunc_intercept` (only if altp2m enables `VM_FUNCTIONS`), `vmx_cr_access`, `is_last_branch_msr`, `vmx_msr_read_intercept`, `vmx_vlapic_msr_changed`, `vmx_msr_write_intercept`, `vmx_do_extint`, `vmx_wbinvd_intercept` (driver domains with IO/PCI resources when `!iommu_snoop`), `ept_handle_violation`, `vmx_failed_vmentry`, `vmx_enter_realmode` (only without unrestricted guest), `vmx_handle_eoi_write`, `vmx_propagate_intr`, `vmx_idtv_reinject`, `vmx_handle_xsaves`, `vmx_handle_xrstors`, `vmx_handle_apic_write`, `undo_nmis_unblocked_by_iret`.
- Additional attacker path beyond HVM/PVH direct exits: a PV stub domain (`<qube>-dm`) can influence `get_instruction_length()` (`vmx.c:3204-3211`) indirectly on its target HVM domain via `HYPERVISOR_dm_op(XEN_DMOP_inject_event)` (`xen/arch/x86/hvm/dm.c:302-323`) -> `vmx_inject_event()` -> `EXIT_REASON_TASK_SWITCH` (`vmx.c:4559-4562`), which `scope.tsv`'s summary does not mention explicitly.
- Not directly guest-reachable under Qubes defaults: `__init` boot functions (`has_if_pschange_mc`, `start_vmx`, `vmx_fill_funcs`, `lbr_tsx_fixup_check`, `ler_to_fixup_check`), dom0-only domain/vCPU creation helpers (`vmx_alloc_vlapic_mapping`, `vmx_install_vlapic_mapping`), `vmx_invlpg_intercept` (shadow paging disabled and HAP clears `CPU_BASED_INVLPG_EXITING` at `vmcs.c:1146`), and `vmx_handle_descriptor_access` (`SECONDARY_EXEC_DESCRIPTOR_TABLE_EXITING` cleared at `vmcs.c:1136` and enabled only by dom0 `vm_event` introspection or nested VMX).

## Bug-class pass

### a. Sizes, counts, and indices from a guest
- `get_instruction_length` (`vmx.c:3204-3211`): checked `len` read from `VM_EXIT_INSTRUCTION_LEN` against `(len < 1) || (len > MAX_INST_LEN)`; `len == 0` is reachable via stubdom `XEN_DMOP_inject_event` with `insn_len=0` and an IDT task gate on Intel CPUs with `IA32_VMX_MISC[30]=1`.
- `is_last_branch_msr` (`vmx.c:3431-3443`): checked `lbr->base + lbr->count` against `u32` overflow across all `lbr_info` tables (`p4_lbr`, `c2_lbr`, `nh_lbr`, `sk_lbr`, `at_lbr`, `sm_lbr`, `gm_lbr` at `vmx.c:443-499`); all entries are small constants (< `0x1000`, count <= 32) and `{0, 0}`-terminated.
- `vmx_vlapic_msr_changed` (`vmx.c:3635-3637`, `3656-3658`): bounded constant loop `MSR_X2APIC_FIRST` (`0x800`) to `MSR_X2APIC_LAST` (`0x8ff`).
- `vmx_msr_write_intercept` (`vmx.c:3778-3796`): LBR MSR insertion iterates constant `model_specific_lbr` table (`lbr->base + i`), bounded by <= 100 entries (`sk_lbr`) and `vmx_add_guest_msr`'s `-ENOSPC` check.
- `vmx_failed_vmentry` (`vmx.c:3978-3991`): `unsigned long idx = exit_qualification - 1;` checked with `idx >= (PAGE_SIZE / sizeof(*msr))`; unsigned wrap on `exit_qualification == 0` is rejected.
- `vmx_handle_eoi_write` (`vmx.c:4033-4034`) and `vmx_handle_apic_write` (`vmx.c:4164`): `exit_qualification` masked with `& 0xfff` (4KB virtual-APIC page offset) and `(exit_qualification >> 12) & 0xf`.
- `vmx_cr_access` (`vmx.c:3272-3325`): 2-bit `qual.access_type` (0..3), 4-bit `qual.cr` and `qual.gpr` passed to `hvm_mov_to_cr`/`hvm_mov_from_cr`.
- Leads produced: `X44-0060-01`.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Scanned every `[...]` indexing expression in `vmx.c:2952-4174`:
  - `vmx_cr_access` (`vmx.c:3286, 3296, 3304`): constant index `0` into `curr->arch.hvm.guest_cr[0]` (`hvm_mov_from_cr` uses `array_access_nospec` for variable `cr` at `hvm.c:2237`).
  - `vmx_failed_vmentry` (`vmx.c:3987`): `curr->arch.hvm.vmx.msr_area[idx]`, where `idx` comes from hardware `EXIT_QUALIFICATION` on VM-entry MSR load failure (1..`msr_load_count`), bounded by `PAGE_SIZE / sizeof(*msr)`, executed only immediately before `domain_crash(curr->domain)`.
- No unhardened guest-controlled array indices in this chunk.
- Leads produced: none.

### c. Guest memory double fetches and `copy_{from,to}_guest`
- Scanned `vmx.c:2952-4174` for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_*`, and raw guest memory reads: none present in this chunk. All inputs arrive through VMCS fields, CPU registers, or already-copied internal structures.
- Leads produced: none.

### d. Locking, RCU, teardown races, and use-after-free
- Checked all VMCS and shared-state accesses across `vmx.c:2952-4174`:
  - `vmx_install_vlapic_mapping` (`vmx.c:3602-3605`) and `vmx_vlapic_msr_changed` (`vmx.c:3622-3661`) bracket VMCS reads/writes with `vmx_vmcs_enter(v)` / `vmx_vmcs_exit(v)` (safe for both `v == current` and paused remote `v` during `vlapic_load`).
  - `vmx_free_vlapic_mapping` (`vmx.c:3575-3587`) runs in `vmx_domain_relinquish_resources` after vCPUs are stopped and P2M teardown completes, clearing `apic_access_mfn` before dropping references.
  - `ept_handle_violation` (`vmx.c:3911, 3941, 3953`) calls `get_gfn_query_unlocked` and `ept_walk_table` without `p2m_lock`; EPT page-table pages remain allocated on `d->arch.paging.hap.used_list` until domain teardown after vCPUs stop, preventing UAF during diagnostic walk prior to `domain_crash(d)`.
  - `vmx_msr_write_intercept` (`vmx.c:3773-3803`) mutates `msr_area`, `msr_bitmap`, and `lbr_flags` only on `v == current` (verified `ASSERT(v == current || !vcpu_runnable(v))` in `vmx_add_msr`).
  - `pi_notification_interrupt` (`vmx.c:2954-2998`) runs in direct APIC interrupt context without locks or domain/vCPU pointers.
- Leads produced: none.

### e. Reference counts
- Checked all page/domain refcount operations in `vmx.c:2952-4174`:
  - `vmx_alloc_vlapic_mapping` (`vmx.c:3554-3570`): `alloc_domheap_page(d, MEMF_no_refcount)` + `get_page_and_type(pg, d, PGT_writable_page)`. Runs only during dom0 domain creation before guest code executes.
  - `vmx_free_vlapic_mapping` (`vmx.c:3575-3587`): clears `d->arch.hvm.vmx.apic_access_mfn = _mfn(0)` and drops both refs via `put_page_alloc_ref(pg)` and `put_page_and_type(pg)` idempotently.
  - No other `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain*`, or grant reference operations appear in this chunk.
- Leads produced: none.

### f. Error paths leaving state half-updated
- `start_vmx` (`vmx.c:3095-3102`): restores `CR4.VMXE` cleared if `vmx_vmcs_init()` fails.
- `vmx_cr_access` (`vmx.c:3302-3317`): LMSW updates CR0 only through `hvm_set_cr0(value, true)` and injects `#GP(0)` on `X86EMUL_EXCEPTION`.
- `vmx_msr_write_intercept` (`vmx.c:3773-3803`): on `vmx_add_guest_msr()` failure mid-loop, logs and immediately calls `domain_crash(v->domain)` so the domain cannot execute with partially cleared LBR MSR intercepts.
- `vmx_msr_write_intercept` (`vmx.c:3679-3726`): canonical address checks precede all VMCS/`wrmsrl` writes for `SYSENTER_ESP/EIP`, `FS/GS/SHADOW_GS_BASE`, `LSTAR`, and `CSTAR`.
- Leads produced: none.

### g. Hypercall continuations and preemption
- No hypercall handlers or continuations in `vmx.c:2952-4174`.
- Checked all loops for upper bounds: `is_last_branch_msr` (<= 7 constant entries), `vmx_vlapic_msr_changed` (256 constant x2APIC MSR indices), `vmx_msr_write_intercept` LBR loop (<= 100 constant entries, executed at most once per vCPU).
- Leads produced: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Audited every assertion, bug check, and crash call in `vmx.c:2952-4174` and direct callees:
  - `get_instruction_length` (`vmx.c:3209`): `BUG_ON((len < 1) || (len > MAX_INST_LEN));` — reachable in release builds with `len == 0` via stubdom `XEN_DMOP_inject_event` (`insn_len = 0`, `type = SW_INT/PRIV_SW_EXC/SW_EXC`) + target HVM guest IDT task gate on Intel CPUs with `IA32_VMX_MISC[30] == 1` (`EXIT_REASON_TASK_SWITCH` at `vmx.c:4559-4562`).
  - `vmx_invlpg` (`vmx.c:3255-3256`) -> `vpid_sync_vcpu_gva` (`vmx.h:476`) -> `__invvpid` (`vmx.h:445`): `BUG()` if `INVVPID` fails; `vmx_invlpg` checks only `cpu_has_vmx_vpid` and does not check `v->arch.hvm.n1asid.asid != 0`, so with `asid=0` (or in `vmx_realmode` before first VM-entry when `!unrestricted_guest`), guest-emulated `INVPCID`/`INVLPG` invokes `INVVPID` with `VPID=0` and triggers `BUG()`.
  - `vmx_cr_access` (`vmx.c:3320`): `ASSERT_UNREACHABLE()` — unreachable because `qual.access_type` is 2-bit and cases 0..3 are exhaustive.
  - `vmx_install_vlapic_mapping` (`vmx.c:3597`): `ASSERT(cpu_has_vmx_virtualize_apic_accesses)` — guarded by `apic_access_mfn != 0`, allocated only when `cpu_has_vmx_virtualize_apic_accesses` is true.
  - `vmx_do_extint` (`vmx.c:3854`): `BUG_ON(!(vector & INTR_INFO_VALID_MASK))` — guaranteed by mandatory `VM_EXIT_ACK_INTR_ON_EXIT` (`vmcs.c:456`).
  - `vmx_handle_apic_write` (`vmx.c:4161`): `ASSERT(cpu_has_vmx_apic_reg_virt)` — hardware generates `EXIT_REASON_APIC_WRITE` only when `SECONDARY_EXEC_APIC_REGISTER_VIRT` is set.
  - `domain_crash()` at `vmx.c:3564, 3790, 3958, 4010, 4121, 4127`: affects only `current->domain` (or newly created `d` during dom0 init).
- Leads produced: `X44-0060-01`, `X44-0060-02`.

### i. Uninitialized data copied to a guest
- `vmx_msr_read_intercept` (`vmx.c:3445-3544`): every `X86EMUL_OKAY` branch writes `*msr_content` (and `vmx_vmexit_handler` initializes `msr_content = 0` at `vmx.c:4630`); `MSR_IA32_MISC_ENABLE` masks off BTS/PEBS; unknown LBR MSRs before enable return 0 rather than host values.
- `vmx_propagate_intr` (`vmx.c:4054-4076`): zero-initializes `struct x86_event` via designated initializer and explicitly populates `vector`, `type`, `error_code`, and `insn_len`.
- `ept_handle_violation` (`vmx.c:3893-3914`): `struct npfec` and trace payload `_d` (disabled under `# CONFIG_TRACEBUFFER is not set`) initialize all fields with no uninitialized padding.
- Leads produced: none.

### j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- `vmx.c` applies to HVM and PVH domains only (PV guests never enter VMX).
- 32-bit/compat guests: `hvm_sanitize_regs_fields` (`vmx.c:4191`) clears upper 32 bits on exit and XSA-170 RIP sanitization at the end of `vmx_vmexit_handler` handles non-canonical / >32-bit RIP resulting from `update_guest_eip()`.
- PVH vs HVM: PVH qubes have `has_vlapic(d)` enabled (`XEN_X86_EMU_LAPIC`) and no stub domain; `XEN_DMOP_inject_event` applies to HVM qubes with a PV stub domain (`<qube>-dm`).
- Cross-vCPU state: all VM exit handlers in this chunk touch `current` only, except `vmx_vlapic_msr_changed(v)` (called remotely only during paused `vlapic_load` or `construct_vmcs`, properly bracketed with `vmx_vmcs_enter/exit`).
- Leads produced: none.

### k. XSM checks for stub domains and driver domains
- No direct `xsm_*` hooks reside in `vmx.c:2952-4174`.
- Checked cross-boundary XSM policy for callers reaching this chunk:
  - `XEN_DMOP_inject_event` (`xen/arch/x86/hvm/dm.c:363, 523-534`) requires `xsm_dm_op(XSM_DM_PRIV, d)`, which under Qubes default (`# CONFIG_XSM is not set`, `xen/include/xsm/dummy.h:93-95`) permits a PV stub domain (`src->target == target`) to inject arbitrary unvalidated `(type, vector, insn_len)` events into its HVM qube, feeding `get_instruction_length()` (`vmx.c:3204-3211`).
  - `vmx_wbinvd_intercept` (`vmx.c:3865`) gates cache eviction on `cache_flush_permitted(current->domain) && !iommu_snoop` (restricting to passthrough driver domains on non-snooping IOMMUs).
- Leads produced: `X44-0060-01`.

### l. Chunk XSA history re-check
Checked all 18 XSAs listed for `xen/arch/x86/hvm/vmx/vmx.c` in `xsa-history.tsv` (`XSA-60, XSA-100, XSA-110, XSA-125, XSA-156, XSA-170, XSA-191, XSA-220, XSA-267, XSA-269, XSA-273, XSA-278, XSA-304, XSA-308, XSA-412, XSA-454, XSA-456, XSA-518`) against `vmx.c:2952-4174`:
- **XSA-60** (`c13b0d65dded`, `start_vmx`): `cpu_has_vmx_pat || opt_force_ept` gate intact at `vmx.c:3119`.
- **XSA-100 / XSA-125 / XSA-412** (`a2b4b8c20413`, `c3c756bde3fe`, `3b5beaf49033`, `vmx_alloc_vlapic_mapping` / `vmx_free_vlapic_mapping`): per-domain APIC access page allocation and idempotent teardown intact at `vmx.c:3546-3587`.
- **XSA-110** (`28b4baacd599`, `vmx_failed_vmentry`): failed VM-entry cleanly crashes only `curr->domain` at `vmx.c:4010`.
- **XSA-156 / XSA-170 / XSA-278 / XSA-308 / XSA-518** (event injection, RIP/instruction-length handling, and VM-exit interception): re-checking instruction-length and event-injection assumptions in `get_instruction_length()` (`vmx.c:3204-3211`) uncovered `X44-0060-01`, where `BUG_ON(len < 1)` still assumes `VM_EXIT_INSTRUCTION_LEN` can never be `0` despite `IA32_VMX_MISC[30]=1` and unvalidated `XEN_DMOP_inject_event`.
- **XSA-269** (`2a8a8e99feb9`, `vmx_msr_write_intercept` `MSR_IA32_DEBUGCTLMSR`): strict reserved-bit allow-list (`rsvd`) and LBR MSR list error handling intact at `vmx.c:3728-3806`.
- **XSA-304** (`59e89cdabc71`, `has_if_pschange_mc` and `start_vmx`): `has_if_pschange_mc()` fails safe on unknown Intel Family 6 models and `start_vmx()` defaults `opt_ept_exec_sp = !cpu_has_bug_pschange_mc` when unset (`-1`). Note: Qubes' `xen/.config` ships `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`, which overrides `opt_ept_exec_sp` via the build command line rather than via a bug in `has_if_pschange_mc()`/`start_vmx()`.
- Other XSAs (`XSA-191, XSA-220, XSA-267, XSA-273, XSA-454, XSA-456`) touched functions outside lines `2952-4174` (verified no analogous pattern in this chunk).
- Leads produced: `X44-0060-01`.
