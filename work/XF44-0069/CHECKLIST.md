# Bug-Class Checklist — Chunk X44-0069

Files reviewed:
- `xen/arch/x86/include/asm/hvm/vmx/vmcs.h:1-767` (5 functions, structs, VMCS field encodings, capability macros)
- `xen/arch/x86/include/asm/hvm/vmx/vmx.h:1-583` (24 functions, EPT/PI/exit-reason/qualification definitions, VMX instruction wrappers)

## Scope & Reachability Note Check (`scope.tsv`)

`scope.tsv` notes that `vmcs.h` and `vmx.h` are reached by every HVM or PVH qube on Intel VMX hosts, with nested virtualization and vPMU off by default. Comparing against the actual code in `r44`:
- Confirmed for Intel VMX hosts (the generic directory note mentions "(VMX and SVM)"; these headers are Intel VMX only).
- Additional per-function reachability boundaries found in the code:
  - `vmx_add_host_load_msr` (`vmcs.h:664-668`) is called only from `vmtrace_set_option` (`vmx.c:2663`, dom0-only `XEN_DOMCTL_vmtrace_op` under `XSM_PRIV`) and `core2_vpmu_alloc_resource` (`vpmu_intel.c:445`, vPMU off by default).
  - `pi_test_and_set_on` (`vmx.h:97-100`) and `pi_get_pir` (`vmx.h:117-120`) have zero callers in the tree (`built=no`).
  - `pi_set_sn` (`vmx.h:127-130`) and `pi_clear_sn` (`vmx.h:132-135`) are called only when VT-d posted interrupts (`iommu_intpost`) are enabled (`vmx.c:209,319`), which defaults to `false` (`xen/drivers/passthrough/x86/iommu.c:58`) and is not enabled by Qubes defaults.
  - `vmwrite_safe` (`vmx.h:380-397`) is called only by nested VMX (`virtual_vmcs_vmwrite_safe` <- `nvmx_handle_vmwrite`).
  - `ept_sync_all` (`vmx.h:448-451`) is called only from `_vmx_cpu_up` (`vmcs.c:784`, boot/CPU-online/S3-resume).
  - `vmx_pi_hooks_assign` (`vmx.h:510`) and `vmx_pi_hooks_deassign` (`vmx.h:511`) are `#else` stubs for `!CONFIG_INTEL_VMX`, whereas Qubes builds `CONFIG_INTEL_VMX=y` (`built=no`).

## Bug-Class Pass

### a. Sizes, counts and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `vmx_add_guest_msr`, `vmx_add_host_load_msr`, `vmx_read_guest_msr`, `vmx_read_guest_loadonly_msr`, `vmx_write_guest_msr` (`vmcs.h:660-717`): `uint32_t msr` is compared via binary search in `locate_msr_entry` (`vmcs.c:1401-1417`), not used as an array index; `vmx_add_msr` bounds total entries to `PAGE_SIZE / sizeof(*ent)` (`vmcs.c:1536`).
- Checked `struct vmx_msr_bitmap` (`vmcs.h:74-79`), `struct ept_data` (`vmcs.h:32-45`), `struct pi_desc` (`vmcs.h:81-95`), `ept_entry_t` (`vmx.h:22-42`), `cr_access_qual_t` (`vmx.h:233-245`), `ept_qual_t` (`vmx.h:517-526`), `ve_info_t` (`vmx.h:532-539`), `idt_or_gdt_instr_info_t` (`vmx.h:542-560`), `ldt_or_tr_instr_info_t` (`vmx.h:563-581`): verified all bitfield widths sum to 64 bits and match Intel SDM Vol. 3 encodings; `vmcs.c:2188-2196` checks `struct vmx_msr_bitmap` layout via `BUILD_BUG_ON`.
- Checked VMCS field encoding macros `GUEST_SEG_SELECTOR`, `GUEST_SEG_LIMIT`, `GUEST_SEG_AR_BYTES`, `GUEST_SEG_BASE` (`vmcs.h:456,541,552,580`), `EOI_EXIT_BITMAP(n)` (`vmcs.h:490`), `GUEST_PDPTE(n)` (`vmcs.h:507`), `CR3_TARGET_VALUE(n)` (`vmcs.h:574`), `VMCS_HIGH(x)` (`vmcs.h:450`): verified all call sites in `vmx.c`, `vmcs.c`, `intr.c`, and `vvmx.c` pass switch-validated or bounded indices.
- Checked `pi_test_and_set_pir` (`vmx.h:87-90`) and `pi_test_pir` (`vmx.h:92-95`): `uint8_t vector` constrains the bit index to `0..255`, matching `DECLARE_BITMAP(pir, X86_IDT_VECTORS)` (`vmcs.h:82`, 256 bits).
- Checked `pi_get_pir` (`vmx.h:117-120`): accepts signed `int group` without bounds check, but has zero callers anywhere in the tree (`built=no`).
- Checked `EXIT_REASON_*` (`vmx.h:143-204`) against `VMX_PERF_EXIT_REASON_SIZE` (`xen/arch/x86/include/asm/perfc_defn.h:9`): highest exit reason `EXIT_REASON_NOTIFY` is 75 and `VMX_PERF_EXIT_REASON_SIZE` is 76.
- Checked `ept_has_2mb(c)` and `ept_has_1gb(c)` (`vmx.h:277-278`): parameter `c` is unparenthesized, but the only call sites (`xen/drivers/passthrough/vtd/iommu.c:2314,2316`) pass a plain variable `ept_cap`.
- Checked `vpid_sync_vcpu_gva` (`vmx.h:455-477`) and `__invvpid` (`vmx.h:425-446`): `vpid_sync_vcpu_gva` does not check that `v->arch.hvm.n1asid.asid` is non-zero before invoking `__invvpid` with `INVVPID_INDIVIDUAL_ADDR` or `INVVPID_SINGLE_CONTEXT`, where Intel hardware rejects `VPID == 0` with `VMfailValid` (error 28), triggering `BUG()` in `__invvpid` (`vmx.h:445`).
- Leads: `X44-0069-01`

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all functions in `vmcs.h` and `vmx.h` that receive guest-controlled values (`vmx_read_guest_msr`, `vmx_write_guest_msr`, `pi_test_and_set_pir`, `pi_test_pir`, `vpid_sync_vcpu_gva`).
- `pi_test_and_set_pir` and `pi_test_pir` take `uint8_t vector` (every possible 8-bit value `0..255` lies within the 256-bit `pi_desc->pir` array; no out-of-bounds value exists).
- `vmx_read_guest_msr` and `vmx_write_guest_msr` perform binary search over `msr_area` by key comparison in `vmcs.c:1401-1417`, not direct indexing by guest `msr`.
- No guest-controlled array indexing occurs in `vmcs.h` or `vmx.h`.
- Leads: none

### c. Guest memory read twice (double fetch) or unchecked guest handles
- Audited all 29 functions and all macros in `vmcs.h:1-767` and `vmx.h:1-583`.
- Neither file accesses guest memory, guest handles, or `copy_from_guest` / `copy_to_guest` / `__copy_*` helpers.
- Leads: none

### d. Locking, lock ordering, RCU, races with vCPU or domain teardown, use-after-free
- Checked `struct vmx_domain` (`vmcs.h:50-67`, `uc_lock`) and `struct vmx_vcpu` (`vmcs.h:104-195`, `vmcs_lock`, `msr_area`, `host_msr_area`, `pi_desc`, `pi_blocking`).
- Checked MSR helpers (`vmcs.h:660-717`): underlying `vmx_find_msr` and `vmx_add_msr` require `v == current || !vcpu_runnable(v)` (`vmcs.c:1427,1469`); all guest-reachable callers (`vmx_msr_read_intercept`, `vmx_msr_write_intercept`, `vmx_get_reg`, `vmx_set_reg`, `vmcs_dump_vcpu`) operate on `current` or a paused vCPU under domctl lock.
- Checked posted-interrupt bit helpers (`vmx.h:87-135`): mutators (`pi_test_and_set_pir`, `pi_test_and_set_on`, `pi_set_on`, `pi_test_and_clear_on`, `pi_set_sn`, `pi_clear_sn`) all use atomic locked bit operations (`test_and_set_bit`, `set_bit`, `test_and_clear_bit`, `clear_bit`) safe against concurrent CPU and IOMMU updates. Plain bitfield readers `pi_test_on` (`vmx.h:112-115`) and `pi_test_sn` (`vmx.h:122-125`) are used in callers with lock/cmpxchg/atomic follow-up (`vmx.c:233,2334,2371,2941`).
- Checked VMCS/EPT/VPID instruction wrappers (`vmx.h:295-482`): all operate on the current CPU's loaded VMCS or local TLB under `vmx_vmcs_enter` or disabled IRQs; `vpid_sync_vcpu_gva` is called only with `v == current` on HVM/PVH paths.
- Leads: none

### e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU, grants)
- Audited all 29 functions in `vmcs.h` and `vmx.h`.
- None of the functions manipulate page, domain, or grant reference counts.
- Leads: none

### f. Error paths leaving state half-updated
- Checked `vmx_read_guest_msr` (`vmcs.h:673-687`) and `vmx_read_guest_loadonly_msr` (`vmcs.h:689-704`): on `-ESRCH`, both explicitly set `*val = 0`.
- Checked `vmx_write_guest_msr` (`vmcs.h:706-717`): returns `-ESRCH` without modifying state on miss.
- Checked `vmx_add_guest_msr` and `vmx_add_host_load_msr` (`vmcs.h:660-668`): return `vmx_add_msr()` return code directly.
- Checked `vmread_safe` (`vmx.h:358-378`) and `vmwrite_safe` (`vmx.h:380-397`): return `VMX_INSN_FAIL_INVALID` on `CF=1` and `vmread(VM_INSTRUCTION_ERROR)` on `ZF=1` (where a valid current VMCS is architecturally guaranteed); all callers of `vmread_safe` (`vmcs.c:1933`, `vvmx.c:1019`, `vvmx.c:1944`) inspect the return value before consuming `*value`.
- Checked `__vmptrld`, `__vmpclear`, `vmread`, `__vmwrite`, `__invept`, `__invvpid` (`vmx.h:295-446`): trap via `BUG()` on instruction failure rather than continuing with corrupt state (see class h).
- Leads: none

### g. Hypercall continuations and preemption
- Audited all 29 functions in `vmcs.h` and `vmx.h`.
- None contain loops, hypercall continuations, or unbounded work; all are constant-time wrappers (or delegate to bounded binary search over <= 256 MSR entries in `vmcs.c`).
- Leads: none

### h. Checks existing only as `ASSERT()`, and guest-reachable `BUG()`, `BUG_ON()`, `domain_crash()` or `panic()` paths
- Verified Qubes `r44/xen/.config` has `# CONFIG_DEBUG is not set`, so `ASSERT()` compiles out in release builds. No `ASSERT()` appears directly in `vmcs.h` or `vmx.h`.
- Audited all six `BUG()` sites in `vmx.h`:
  1. `__vmptrld` (`vmx.h:306`): all non-nested callers pass Xen-allocated 4KB-aligned VMCS physical addresses (`vmcs.c:669`).
  2. `__vmpclear` (`vmx.h:320`): all non-nested callers pass Xen-allocated 4KB-aligned VMCS physical addresses (`vmcs.c:633,1810`).
  3. `vmread` (`vmx.h:330-334`, `BUGFRAME_bug`): all reachable callers pass constant VMCS field encodings or switch-validated segment field encodings (`vmx.c:1239-1255`); `vmread_safe`/`vmwrite_safe` read `VM_INSTRUCTION_ERROR` only when `ZF=1`.
  4. `__vmwrite` (`vmx.h:355`): all reachable callers pass constant or bounded VMCS field encodings (`vmx.c:1376-1383`, `intr.c:218-221`, `vmx.c:2244-2245`); `VMWRITE` does not fail on guest-controlled field values.
  5. `__invept` (`vmx.h:422`): escalates `INVEPT_SINGLE_CONTEXT` to `INVEPT_ALL_CONTEXT` when unsupported (`vmx.h:409-411`); `vmcs.c:399` requires `VMX_EPT_INVEPT_ALL_CONTEXT` when EPT is enabled; `eptp` is hypervisor-constructed and `operand.rsvd` is zeroed.
  6. `__invvpid` (`vmx.h:445`): called by `vpid_sync_all` (`vmx.h:481`, always `INVVPID_ALL_CONTEXT` with `vpid=0, gva=0`, gated on `cpu_has_vmx_vpid` and `vmcs.c:408`) and by `vpid_sync_vcpu_gva` (`vmx.h:476`), which passes `v->arch.hvm.n1asid.asid` without checking it is non-zero. When `v->arch.hvm.n1asid.asid == 0` (under `asid=0`, or before a vCPU's first `vmx_vmenter_helper()` on `!unrestricted_guest` CPUs in `vmx_realmode`), `__invvpid` with `INVVPID_INDIVIDUAL_ADDR` or `INVVPID_SINGLE_CONTEXT` fails with `VMfailValid` (error 28) and executes `BUG()` at `vmx.h:445`.
- Leads: `X44-0069-01`

### i. Data copied to a guest that wasn't fully initialised
- Audited all 29 functions and struct initializers in `vmcs.h` and `vmx.h`.
- No data is copied directly to guest memory from these headers.
- `vmx_read_guest_msr` (`vmcs.h:680`) and `vmx_read_guest_loadonly_msr` (`vmcs.h:697`) zero `*val` on miss.
- Hardware descriptor structs `operand` in `__invept` (`vmx.h:403`) and `__invvpid` (`vmx.h:431`) explicitly zero-initialize reserved fields (`rsvd = 0`).
- Leads: none

### j. 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs
- No 32-bit compat translation in `vmcs.h` or `vmx.h`.
- Both HVM and PVH guests execute on Intel VMX with HAP/EPT and vLAPIC (`0xfee00000`), so both reach the MSR helpers, CPU posted-interrupt helpers, VMCS wrappers, and `vpid_sync_vcpu_gva` (including via emulated `INVPCID` reading from vLAPIC MMIO).
- Checked `vpid_sync_vcpu_gva` (`vmx.h:476`) in nested VMX (off by default under Qubes): it always passes `v->arch.hvm.n1asid.asid` rather than selecting `vcpu_nestedhvm(v).nv_n2asid.asid` when `nestedhvm_vcpu_in_guestmode(v)` is true (unlike `vmx_vmenter_helper` at `vmx.c:4949-4952`).
- Checked remote-vCPU access: `vmx_get_reg` and `vmx_set_reg` call `vmx_read_guest_msr`/`vmx_write_guest_msr` only on `current` or paused vCPUs.
- Leads: `X44-0069-01`

### k. XSM checks (stub domains and driver domains)
- Neither `vmcs.h` nor `vmx.h` implements hypercall handlers directly.
- Verified privilege checks on callers: `vmx_add_host_load_msr` is reached only via `XEN_DOMCTL_vmtrace_op` (`xsm_domctl` requires `XSM_PRIV`, denying stub domains and driver domains) or vPMU (off by default).
- Stub domains (`PV64` under Qubes) do not use VMX directly, though their `dm_op` interrupt injection into the associated HVM guest triggers `vmx_deliver_posted_intr` -> `pi_test_and_set_pir` / `pi_set_on` / `pi_test_on` / `pi_test_sn` with `uint8_t vector`.
- Driver domains (HVM/PVH with PCI passthrough) do not reach VT-d posted-interrupt hooks (`pi_set_sn`, `pi_clear_sn`) under Qubes defaults because `iommu_intpost` defaults to `false`.
- Leads: none

### l. Chunk's own XSA history (`xsa-history.tsv`)
- `XSA-60` (`vmcs.h`, `1c84d04673` / `9569b05e9b`, CVE-2013-2212): problematic `vmx_set_uc_mode` cache-disable logic. Checked `struct vmx_domain.in_uc_mode`, `uc_lock` (`vmcs.h:65-66`), and `vmx_vcpu.cache_mode` (`vmcs.h:168-170`); only data declarations remain in `vmcs.h`, no unguarded UC-mode logic here.
- `XSA-156` (`vmcs.h`, `vmx.h`, `573279cde1c4`, Notify VM Exit for unbounded guest loops without interrupt windows): added `SECONDARY_EXEC_NOTIFY_VM_EXITING` (`vmcs.h:271`), `cpu_has_vmx_notify_vm_exiting` (`vmcs.h:415-417`), `NOTIFY_WINDOW` (`vmcs.h:532`), `EXIT_REASON_NOTIFY` (`vmx.h:203`), and `NOTIFY_VM_CONTEXT_INVALID` (`vmx.h:222`). Verified bit positions, field encoding `0x4024`, and `VMX_PERF_EXIT_REASON_SIZE == 76 > 75`.
- `XSA-273` (`vmcs.h`, L1TF / `spec-ctrl` / EPT): checked `ept_data` (`vmcs.h:32-45`), `ept_entry_t` (`vmx.h:22-42`), and `SPEC_CTRL_MASK`/`SPEC_CTRL_SHADOW` (`vmcs.h:498-499`); field encodings and bit layouts match Intel SDM.
- `XSA-304` (`vmcs.h`: `183f354e1430`, `vmx.h`: `59e89cdabc71`, CVE-2018-12207 executable EPT superpages): added `struct vmx_domain.exec_sp` (`vmcs.h:59`) and `extern int8_t opt_ept_exec_sp` (`vmx.h:20`). Note: Qubes `r44/xen/.config` explicitly sets `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` (deliberate Qubes configuration choice, not a header defect).
- `XSA-348` (`vmx.h`: `e6ebd394385d`, CVE-2020-29566 recursive `vmx_do_resume` stack overflow): changed `vmx_do_resume` declaration (`vmx.h:75`) to `void noreturn cf_check vmx_do_resume(void);` invoked via stack reset. Confirmed declaration matches no-return stack-reset contract.
- `XSA-412` (`vmcs.h`: `3b5beaf49033`, CVE-2022-42327 global APIC access page shared across domains): restored per-domain `mfn_t apic_access_mfn` in `struct vmx_domain` (`vmcs.h:51`), ensuring no global shared APIC access page remains.
- Related historical VMX `BUG()` / `INVVPID` failure class checked across all VMX instruction wrappers in `vmx.h:295-482`; this check confirmed `vpid_sync_vcpu_gva` lacks a non-zero VPID check before `__invvpid` (`vmx.h:455-477`).
- Leads: `X44-0069-01`
