# Bug-Class Audit Checklist: X43-0024

Chunk: `X43-0024` (`r43`, `xen/arch/x86/include/asm/hvm/vmx/vmx.h:1-680`, 25 functions)

## Reachability Note Check (`scope.tsv`)

`scope.tsv` describes `vmx.h` as class `G` covering "HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default". Checking `vmx.h:1-680` against `r43`:
- Class `G` is accurate: HVM and PVH guests reach 18 built inline functions (`pi_test_and_set_pir`, `pi_test_pir`, `pi_set_on`, `pi_test_and_clear_on`, `pi_test_on`, `pi_get_pir`, `pi_test_sn`, `pi_set_sn`, `pi_clear_sn`, `__vmptrld`, `__vmpclear`, `__vmread`, `__vmwrite`, `vmread_safe`, `__invept`, `__invvpid`, `vpid_sync_vcpu_gva`, `vpid_sync_all`). A PV64 stub domain also reaches `pi_test_and_set_pir` / `pi_set_on` / `pi_test_on` / `pi_test_sn` indirectly via `XEN_DMOP_inject_msi` / `set_irq_level` -> `vlapic_set_irq` -> `vmx_deliver_posted_intr`.
- Narrowing details: `vmx.h` is Intel VMX-only (not SVM), and 7 of its 25 functions are not guest-reachable under Qubes defaults (`pi_test_and_set_on` at lines 97-100 is unused and not compiled; `vmx_pi_hooks_assign`/`vmx_pi_hooks_deassign` at lines 607-608 are `#ifndef CONFIG_HVM` stubs not compiled under `CONFIG_HVM=y`; `vmwrite_safe` at lines 431-452 is nested-VMX-only and gated by `nestedhvm_enabled()` at `vvmx.c:2075`; `ept_sync_all` at lines 519-522, `__vmxoff` at lines 555-560, and `__vmxon` at lines 562-579 are host CPU bringup/teardown/S3 helpers called only from `vmcs.c:772,800,831`).

## a. Sizes, counts, and indices from a guest

- Checked `pi_test_and_set_pir` (`vmx.h:87-90`) and `pi_test_pir` (`vmx.h:92-95`): parameter `vector` has type `uint8_t`, bounding bit index strictly to `0..255`, matching `DECLARE_BITMAP(pir, X86_NR_VECTORS)` (256 bits) in `struct pi_desc` (`vmcs.h:74`).
- Checked `pi_get_pir` (`vmx.h:117-120`): parameter `group` (`int`) is passed only by `vmx_sync_pir_to_irr` (`vmx.c:2328,2333-2334`) as a hypervisor loop counter `0 <= group < ARRAY_SIZE(pending_intr)` (4 longs), matching `pi_desc->pir`.
- Checked `pi_test_and_set_on`, `pi_set_on`, `pi_test_and_clear_on`, `pi_test_on`, `pi_test_sn`, `pi_set_sn`, `pi_clear_sn` (`vmx.h:97-135`): operate on compile-time constant bit positions `POSTED_INTR_ON` (0) and `POSTED_INTR_SN` (1) in 64-bit `pi_desc->control` (`vmcs.h:77-78,84`).
- Checked all bitfield unions/structs in `vmx.h`: `ept_entry_t` (`22-42`, 64 bits), `cr_access_qual_t` (`233-245`, 64 bits), `ept_qual_t` (`614-623`, 64 bits), `ve_info_t` (`629-636`, 34 bytes + 6 trailing padding), `idt_or_gdt_instr_info_t` (`639-657`, 64 bits), `ldt_or_tr_instr_info_t` (`660-678`, 64 bits; line 676 comment says `31:63` for the `:34` tail starting at bit 30, benign comment typo).
- Checked `cpu_has_vmx_ept_*` (`280-291`) and `cpu_has_vmx_vpid_*` (`301-306`) bitmask macros returning `u64` against all callers in `r43`: every caller evaluates them in boolean contexts (`if`, `!`, `!!`, `&&`) or assigns to `bool : 1` fields (`vmx.c:3039-3040` -> `hvm.h:92-93`), avoiding 64-to-32-bit truncation of bits 40-43 (`VMX_VPID_INVVPID_*`).
- Checked `ept_has_2mb(c)` and `ept_has_1gb(c)` (`295-296`): unparenthesized `c`, used only in `xen/drivers/passthrough/vtd/iommu.c:2337,2339` with plain variable `ept_cap`.
- Checked `vpid_sync_vcpu_gva` (`526-548`) -> `__invvpid` (`488-517`): `v->arch.hvm.n1asid.asid` (`uint32_t`, max `(1u << 16) - 1 = 65535` from `vmcs.c:797`) narrows cleanly to `u16 vpid`, but `asid == 0` is not checked before `INVVPID_INDIVIDUAL_ADDR` / `INVVPID_SINGLE_CONTEXT`, where Intel hardware rejects `VPID == 0` with `VMfailValid`.
- Leads: `X43-0024-01`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`

- Checked `pi_test_and_set_pir` (`vmx.h:87-90`) and `pi_test_pir` (`vmx.h:92-95`): `uint8_t vector` is inherently bounded to `0..255` by its 8-bit unsigned type with no conditional bounds check that could be mispredicted; x86 `lock btsl`/`btl` accesses strictly within the 32-byte `pi_desc->pir` bitmap.
- Checked `pi_get_pir` (`vmx.h:117-120`): `group` is a hypervisor loop counter (`0..3` in `vmx.c:2333`), not guest-controlled.
- Checked remaining functions (`319-579`, `607-608`): no array indexing.
- Leads: none.

## c. Guest memory double fetch and guest handle copies

- Audited `vmx.h:1-680` for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_*`, and direct guest pointer dereferences: none exist in this header. All helpers operate on hypervisor-owned `struct pi_desc`, stack descriptors (`operand` in `__invept`/`__invvpid`), or CPU VMX instructions.
- Checked caller use of `ve_info_t` (`vmx.h:629-636`) in `vmx_vcpu_emulate_ve` (`vmx.c:2452-2466`): maps guest `veinfo_pg` once, checks `veinfo->semaphore != 0`, and writes individual fields directly without double-fetching guest data for validation.
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free

- Checked posted-interrupt bitops (`vmx.h:87-135`): `pi_test_and_set_pir`, `pi_set_on`, `pi_test_and_clear_on`, `pi_set_sn`, `pi_clear_sn` use atomic `lock; btsl` / `lock; btrl` (`bitops.h:35,76,161,210`) with `"memory"` clobbers; `pi_get_pir` uses atomic `xchg` (`vmx.h:119`).
- Checked non-atomic bitfield readers `pi_test_on` (`112-115`) and `pi_test_sn` (`122-125`) across all callers: `vmx_deliver_posted_intr` (`vmx.c:2306`) reads local stack variable `prev` refreshed by `cmpxchg`; `vmx_pi_desc_fixup` (`vmx.c:222,229`) reads after `pi_set_sn` `"memory"` clobber under `spin_lock_irqsave(old_lock)`; `pi_wakeup_interrupt` (`vmx.c:2836,2845`) reads under per-CPU `vmx_pi_blocking` spinlock; `vmx_vcpu_block` (`vmx.c:121`) is `ASSERT`-only.
- Checked VMCS lifecycle wrappers `__vmptrld` (`319-339`) and `__vmpclear` (`341-361`): callers in `vmcs.c:635,671,1014-1017` execute with local IRQs disabled or `vmcs_lock` held.
- Checked `vpid_sync_vcpu_gva` (`526-548`): callers (`vmx_invlpg_intercept` at `vmx.c:3142`, `hvmemul_tlb_op` at `emulate.c:2666,2680`) pass `v == current`, so `v->arch.hvm.n1asid.asid` is not concurrently modified on another pCPU (`hvm_asid_flush_vcpu` only writes `generation = 0`).
- Leads: none.

## e. Reference counts

- Audited `vmx.h:1-680` for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain*`, and grant map counts: none exist in this header.
- Leads: none.

## f. Error paths leaving state half-updated

- Checked `vmread_safe` (`vmx.h:408-429`) and `vmwrite_safe` (`vmx.h:431-452`): capture `CF` (`fail_invalid`) and `ZF` (`fail_valid`) without trapping; return `VMX_INSN_FAIL_INVALID` on `CF` without executing `__vmread(VM_INSTRUCTION_ERROR, ...)`, and read `VM_INSTRUCTION_ERROR` only on `ZF`. Verified every caller of `vmread_safe` (`vmr` at `vmcs.c:1933`, `shadow_to_vvmcs` at `vvmx.c:1017`, `nvmx_handle_vmread` at `vvmx.c:1946-1951`) checks the return value before consuming `*value`.
- Checked `__vmxon` (`vmx.h:562-579`): initializes `rc = 0` via `"0" (0)` (distinct from `"a" (&addr)`), returns `-1` on `CF|ZF` and `-2` on `#UD`/`#GP` via `_ASM_EXTABLE(1b, 3b)`; `_vmx_cpu_up` (`vmcs.c:772-795`) handles all cases before setting `this_cpu(vmxon) = 1`.
- Checked `__vmptrld`, `__vmpclear`, `__vmread`, `__vmwrite`, `__invept`, `__invvpid`: trap `CF|ZF` to `BUG()` rather than continuing with partially updated state.
- Leads: none.

## g. Hypercall continuations and preemption

- Audited `vmx.h:1-680`: no loops, hypercall continuations, or guest-controlled iteration counts appear in any function or macro.
- Leads: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`

- Confirmed `CONFIG_DEBUG` is not set in `r43/xen/.config` (release build; `ASSERT()` compiles out).
- Audited all six inline-asm `BUG()` traps (`UNLIKELY_START(be, ...)` + `_ASM_BUGFRAME_TEXT(0)`):
  - `__vmptrld` (`319-339`) and `__vmpclear` (`341-361`): all callers pass Xen-allocated VMCS physical addresses (`vmcs_pa`, `vmcs_shadow_maddr`, `nv_n1vmcx_pa`, `nv_n2vmcx_pa`).
  - `__vmread` (`363-384`) and `__vmwrite` (`386-406`): all non-nested callers pass valid compile-time constant or switch/loop-bounded VMCS field encodings under an active VMCS; nested guest `VMREAD`/`VMWRITE` use `vmread_safe`/`vmwrite_safe`.
  - `__invept` (`454-486`): escalates unsupported `INVEPT_SINGLE_CONTEXT` to `INVEPT_ALL_CONTEXT`; `vmcs.c:398` disables EPT if `VMX_EPT_INVEPT_ALL_CONTEXT` is unsupported; `operand.rsvd` is zero-initialized; all callers pass Xen-controlled `type` and `eptp`.
  - `__invvpid` (`488-517`) via `vpid_sync_vcpu_gva` (`526-548`): `paging_invlpg` (`mm.c:6663`) checks `is_canonical_address(linear)` (48-bit canonical, matching host `VADDR_BITS == 48`), and `vmcs.c:407-408` disables VPID if `VMX_VPID_INVVPID_ALL_CONTEXT` is unsupported. However, neither `vmx_invlpg` (`vmx.c:3147`) nor `vpid_sync_vcpu_gva` (`vmx.h:547`) verifies `v->arch.hvm.n1asid.asid != 0` before executing `__invvpid(INVVPID_INDIVIDUAL_ADDR/SINGLE_CONTEXT, v->arch.hvm.n1asid.asid, gva)`. When `n1asid.asid == 0` (non-default `asid=0`, or `unrestricted_guest=0` / CPU lacking unrestricted guest prior to first `vmx_vmenter_helper`), hardware signals `VMfailValid` (`ZF=1`, error 28), hitting the `BUG()` trap at `vmx.h:504-506,515`.
- Leads: `X43-0024-01`.

## i. Uninitialized data copied to a guest (padding, partial structures)

- Checked stack descriptors passed to hardware: `__invept` (`456-458`) initializes `struct { uint64_t eptp, rsvd; } operand = { eptp };` (C aggregate init zeroes `rsvd`, no padding); `__invvpid` (`490-494`) initializes `struct __packed { u64 vpid:16; u64 rsvd:48; u64 gva; } operand = {vpid, 0, gva};` (zeroes `rsvd`, no padding).
- Checked `ve_info_t` (`629-636`): has 6 bytes trailing padding after `u16 eptp_index`, but `vmx_vcpu_emulate_ve` (`vmx.c:2458-2465`) assigns each field directly into the guest-mapped page without copying a hypervisor struct.
- No hypervisor memory is copied to guests by any function in `vmx.h`.
- Leads: none.

## j. 32-bit compat translation; PV, HVM, and PVH path differences; other vCPUs

- Audited `vmx.h:1-680`: x86_64 hypervisor-internal VMX definitions only; no 32-bit compat translation (`CONFIG_PV32` is off).
- Checked PV vs HVM/PVH paths: `do_mmuext_op` (`mm.c:3501,3528-3542`) and `do_update_va_mapping` (`hypercall-defs.c:245,257`) do not allow HVM/PVH domains to reach `paging_invlpg`; HVM and PVH guests reach `vpid_sync_vcpu_gva` through `hvmemul_tlb_op` (`emulate.c:2666,2680`) and `vmx_invlpg_intercept` (`vmx.c:3142`). PV64 stub domains reach `pi_test_and_set_pir` / `pi_set_on` / `pi_test_on` / `pi_test_sn` via `dm_op` IRQ injection into an HVM target domain.
- Checked nested HVM path (`nestedhvm` off by default): `vpid_sync_vcpu_gva` (`vmx.h:547`) unconditionally uses `v->arch.hvm.n1asid.asid` even when `nestedhvm_vcpu_in_guestmode(v)` is true, diverging from `vmx_vmenter_helper` (`vmx.c:4839-4842`), which selects `nv_n2asid` in L2 guest mode.
- Leads: `X43-0024-01`.

## k. XSM checks

- Audited `vmx.h:1-680`: no hypercall handlers or privileged XSM-gated interfaces are defined in this header. Host-only operations (`ept_sync_all`, `__vmxoff`, `__vmxon`) are called solely from internal CPU online/offline/S3 paths (`vmcs.c:772,800,831`) unreachable by guests, stub domains, or driver domains.
- Leads: none.

## l. Chunk's own XSA history (`xsa-history.tsv`)

Checked all three XSAs touching `xen/arch/x86/include/asm/hvm/vmx/vmx.h`:
- `XSA-156` (commit `573279cde1c4`): added `EXIT_REASON_NOTIFY` (`75`, `vmx.h:203`) and `NOTIFY_VM_CONTEXT_INVALID` (`1u`, `vmx.h:222`). Verified `VMX_PERF_EXIT_REASON_SIZE` (`xen/arch/x86/include/asm/perfc_defn.h:9`) is `76`, keeping exit-reason performance counter indexing in bounds for reason 75.
- `XSA-304` / CVE-2018-12207 (commit `59e89cdabc71`): added `extern int8_t opt_ept_exec_sp;` (`vmx.h:20`), matching definition in `vmcs.c:63` and usage in `vmx.c:579,3027-3030`.
- `XSA-348` / CVE-2020-29566 (commit `e6ebd394385d`): changed `vmx_do_resume` declaration to `void noreturn cf_check vmx_do_resume(void);` (`vmx.h:75`) so context-switch tail calls reset the stack rather than recursing; matches definition in `vmcs.c:1866` and hook assignment in `vmx.c:569`.
- Checked all other exit-reason constants (`vmx.h:140-203`) and `noreturn` / context-switch declarations (`vmx.h:74-83`): no incomplete fix or recurrence in `vmx.h`.
- Leads: none.
