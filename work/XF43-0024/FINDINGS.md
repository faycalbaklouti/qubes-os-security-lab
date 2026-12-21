# Findings: X43-0024

## LEAD X43-0024-01 | xen/arch/x86/include/asm/hvm/vmx/vmx.h:547 | vpid_sync_vcpu_gva() passes VPID 0 to __invvpid(), triggering host BUG()

### Consequences
- **Host crash (`BUG()`) on `INVVPID` with `VPID == 0`** (`shown`): `vpid_sync_vcpu_gva()` unconditionally invokes `__invvpid(type, v->arch.hvm.n1asid.asid, (u64)gva)` with `type` equal to `INVVPID_INDIVIDUAL_ADDR` (`0`) or `INVVPID_SINGLE_CONTEXT` (`1`) whenever the host CPU supports either type. Per Intel SDM Vol. 3C (`INVVPID`), `VPID == 0` is invalid for types `0`, `1`, and `3` and causes `VMfailValid` (`ZF = 1`, `VM_INSTRUCTION_ERROR = 28`), which triggers `UNLIKELY_START(be, invvpid)` -> `_ASM_BUGFRAME_TEXT(0)` (`BUG()`) in `__invvpid()` (`xen/arch/x86/include/asm/hvm/vmx/vmx.h:504-506,515`).
- **Wrong VPID invalidated in nested VMX L2 guest mode** (`shown`): when `nestedhvm_vcpu_in_guestmode(v)` is true (non-default; `nestedhvm` is off under Qubes defaults), `vpid_sync_vcpu_gva()` passes `v->arch.hvm.n1asid.asid` instead of `vcpu_nestedhvm(v).nv_n2asid.asid`, diverging from `vmx_vmenter_helper()` (`xen/arch/x86/hvm/vmx/vmx.c:4839-4842`).

### Path from the Attacker to the Line

**Path A (HVM or PVH guest kernel with host booted with non-default `asid=0`, while `vpid` stays default enabled):**
1. Guest kernel (CPL 0) executes `INVPCID` with `type = X86_INVPCID_INDIV_ADDR (0)` and a 128-bit memory operand (`pcid = 0`, canonical linear address) residing in an emulated MMIO page (e.g., reserved zero offsets of internal vLAPIC MMIO at `0xfee00000`, HPET MMIO, or a `p2m_mmio_dm` page).
2. `EXIT_REASON_EPT_VIOLATION` -> `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4653-4655`) -> `ept_handle_violation()` (`vmx.c:3772-3840`) -> `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:1845-1847` for internal MMIO, or `hvm.c:1970-1974` for `p2m_mmio_dm`).
3. `handle_mmio_with_translation()` (`xen/arch/x86/hvm/io.c:82-92`) -> `handle_mmio()` -> `hvm_emulate_one()` -> `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:6268-6305`, `case X86EMUL_OPC_66(0x0f38, 0x82)`).
4. `x86_emulate()` checks `vcpu_must_have(invpcid)`, reads the 16-byte descriptor from MMIO, verifies `pcid == 0` and `is_canonical_address(addr)`, and calls `ops->tlb_op(x86emul_invpcid, ...)` (`x86_emulate.c:6302`), which dispatches to `hvmemul_tlb_op()` (`xen/arch/x86/hvm/emulate.c:2635,2729`).
5. `hvmemul_tlb_op()` (`emulate.c:2669-2680`) sees `X86_INVPCID_INDIV_ADDR` with `pcid == 0` and calls `paging_invlpg(current, addr)` (`emulate.c:2680`).
6. `paging_invlpg()` (`xen/arch/x86/mm.c:6661-6674`) passes `is_canonical_address(linear)` (`mm.c:6663`), calls `hap_invlpg()` (`xen/arch/x86/mm/hap/hap.c:697-708`, returns `1`), and calls `hvm_invlpg(v, linear)` (`mm.c:6673` -> `xen/arch/x86/include/asm/hvm/hvm.h:540-543`).
7. `vmx_invlpg()` (`xen/arch/x86/hvm/vmx/vmx.c:3145-3149`) checks only the global capability `if ( cpu_has_vmx_vpid )` and calls `vpid_sync_vcpu_gva(v, linear)` (`vmx.c:3148`).
8. `vpid_sync_vcpu_gva()` (`xen/arch/x86/include/asm/hvm/vmx/vmx.h:526-548`) calls `__invvpid(type, v->arch.hvm.n1asid.asid, (u64)gva)` (`vmx.h:547`) with `n1asid.asid == 0` (set by `hvm_asid_handle_vmenter()` at `xen/arch/x86/hvm/asid.c:109-110,136` when `asid=0`), trapping to `BUG()` in `__invvpid()` (`vmx.h:504-506,515`).

**Path B (HVM guest on a host with VPID but without unrestricted guest, e.g., non-default `unrestricted_guest=0` or pre-Westmere Intel CPU, even with default `asid=1, vpid=1`):**
1. A newly created vCPU (or secondary vCPU started via INIT-SIPI by an HVM guest) has zero-initialized `v->arch.hvm.n1asid.asid == 0`, `vmx_realmode == 1` (`vmx.c:1705-1718`), and non-zero `vm86_segment_mask`.
2. On first entry to `.Lvmx_do_vmentry` (`xen/arch/x86/hvm/vmx/entry.S:100-108`), Xen branches to `.Lvmx_goto_emulator` -> `vmx_realmode()` (`entry.S:198-201`) **before** `vmx_vmenter_helper()` (`entry.S:111`) has ever run to allocate a non-zero VPID.
3. Emulating a guest `INVLPG` instruction (`xen/arch/x86/x86_emulate/0f01.c:336-343`) calls `ops->tlb_op(x86emul_invlpg, ...)` -> `hvmemul_tlb_op()` (`emulate.c:2647-2667`) -> `paging_invlpg(current, addr)` -> `hap_invlpg()` -> `hvm_invlpg()` -> `vmx_invlpg()` -> `vpid_sync_vcpu_gva()` -> `__invvpid(type, 0, gva)` -> `BUG()` at `vmx.h:504-506,515`.

### What the Attacker Controls and What Goes Wrong

In `xen/arch/x86/hvm/vmx/vmx.c:3145-3149`:
```c
static void cf_check vmx_invlpg(struct vcpu *v, unsigned long linear)
{
    if ( cpu_has_vmx_vpid )
        vpid_sync_vcpu_gva(v, linear);
}
```

In `xen/arch/x86/include/asm/hvm/vmx/vmx.h:526-548`:
```c
static inline void vpid_sync_vcpu_gva(struct vcpu *v, unsigned long gva)
{
    int type = INVVPID_INDIVIDUAL_ADDR;

    /*
     * If individual address invalidation is not supported, we escalate to
     * use single context invalidation.
     */
    if ( likely(cpu_has_vmx_vpid_invvpid_individual_addr) )
        goto execute_invvpid;

    type = INVVPID_SINGLE_CONTEXT;

    /*
     * If single context invalidation is not supported, we escalate to
     * use all context invalidation.
     */
    if ( !cpu_has_vmx_vpid_invvpid_single_context )
        type = INVVPID_ALL_CONTEXT;

execute_invvpid:
    __invvpid(type, v->arch.hvm.n1asid.asid, (u64)gva);
}
```

In `xen/arch/x86/include/asm/hvm/vmx/vmx.h:488-517`:
```c
static always_inline void __invvpid(unsigned long type, u16 vpid, u64 gva)
{
    struct __packed {
        u64 vpid:16;
        u64 rsvd:48;
        u64 gva;
    }  operand = {vpid, 0, gva};

    /* Fix up #UD exceptions which occur when TLBs are flushed before VMXON. */
    asm volatile ( "1: "
#ifdef HAVE_AS_EPT
                   "invvpid %0, %1\n"
#else
                   INVVPID_OPCODE MODRM_EAX_08
#endif
                   /* CF==1 or ZF==1 --> BUG() */
                   UNLIKELY_START(be, invvpid)
                   _ASM_BUGFRAME_TEXT(0)
                   UNLIKELY_END_SECTION "\n"
                   "2:"
                   _ASM_EXTABLE(1b, 2b)
                   :
#ifdef HAVE_AS_EPT
                   : "m" (operand), "r" (type),
#else
                   : "a" (&operand), "c" (type),
#endif
                     _ASM_BUGFRAME_INFO(BUGFRAME_bug, __LINE__, __FILE__, 0)
                   : "memory" );
}
```

In contrast, `vmx_vmenter_helper()` (`vmx.c:4844-4865`) explicitly expects `p_asid->asid == 0` to represent "VPID disabled on this vCPU" and clears `SECONDARY_EXEC_ENABLE_VPID` in the vCPU's `secondary_exec_control` when `new_asid == 0` (e.g., when `asid=0` disables ASIDs at `asid.c:57,109,136`). Neither `vmx_invlpg()` nor `vpid_sync_vcpu_gva()` checks `v->arch.hvm.n1asid.asid != 0` (or the per-vCPU `SECONDARY_EXEC_ENABLE_VPID` bit).

The guest controls triggering `INVPCID` (type `0`, `pcid = 0`, canonical `gva`, MMIO operand) in Path A or real-mode `INVLPG` prior to first VM-entry in Path B. When `v->arch.hvm.n1asid.asid == 0` and the host CPU advertises `INVVPID_INDIVIDUAL_ADDR` or `INVVPID_SINGLE_CONTEXT` (true on Intel VT-x CPUs with VPID), hardware rejects `VPID == 0` with `ZF = 1` (`VMfailValid`, error `28`), and `__invvpid()` executes `BUG()` and crashes the host. (Only on a hypothetical CPU supporting neither individual-address nor single-context `INVVPID` would `type` escalate to `INVVPID_ALL_CONTEXT`, where hardware ignores `vpid`.)

### Preconditions Under Qubes Defaults

- Domain type: Any unprivileged HVM or PVH qube (ring 0 inside the guest kernel).
- Architecture: Intel x86_64 with VMX and VPID (`cpu_has_vmx_vpid` true) and `VMX_VPID_INVVPID_INDIVIDUAL_ADDR` or `VMX_VPID_INVVPID_SINGLE_CONTEXT`.
- XSM: Off by default in Qubes (`# CONFIG_XSM is not set` in `r43/xen/.config`); no hypercall or XSM check sits on the VM-exit/emulation path.
- Blocking precondition under default Qubes configuration: On modern Intel CPUs (Westmere and later, where `unrestricted_guest` is present and both `asid=1` and `vpid=1` are the defaults), every vCPU runs `vmx_vmenter_helper()` (`vmx.c:4845`) before executing its first guest instruction and receives `n1asid.asid >= 1`. Reaching `n1asid.asid == 0` therefore requires either:
  1. Non-default Xen boot parameter `asid=0` (with default `vpid=1`), OR
  2. Non-default Xen boot parameter `unrestricted_guest=0` (or older Nehalem-class Intel hardware lacking `SECONDARY_EXEC_UNRESTRICTED_GUEST`), OR
  3. 64-bit `core_asid_generation` overflow (`xen/arch/x86/hvm/asid.c:91-100`, unreachable in practice).
- What could not be established from source alone: whether any Qubes-supported older Nehalem-class Intel hardware without `unrestricted_guest` is still deployed in practice, and whether any out-of-tree boot configuration passes `asid=0` or `unrestricted_guest=0`.

### Decisive Observation for Lab Verification

Boot an Intel VMX host running `r43` Xen 4.19.6 with `asid=0` (leaving `vpid` at its default enabled state) and start an HVM or PVH guest whose kernel executes an `INVPCID` (type `0`, `pcid = 0`, canonical linear address) with its 16-byte memory descriptor located in an emulated zero-returning MMIO range (such as reserved offset `0x00` of vLAPIC MMIO at `0xfee00000`), or boot with `unrestricted_guest=0` and execute `INVLPG` in real mode on an HVM AP brought up via SIPI before its first VM-entry.
- Unpatched: Xen immediately crashes the host with `Xen BUG at arch/x86/include/asm/hvm/vmx/vmx.h:515` (inside `__invvpid()`), with a stack trace through `vmx_invlpg` <- `paging_invlpg` <- `hvmemul_tlb_op` <- `x86_emulate` <- `handle_mmio` (or `vmx_realmode`).
- Patched (returning early in `vpid_sync_vcpu_gva()` or `vmx_invlpg()` when `asid == 0`): the emulated instruction completes cleanly without crashing the host.

### Duplicate Search

- **Newest upstream Xen (`ssh aws`, `/srv/qubes-lab/repos/xen`, `dev-qubes`)**: Not fixed. `git log -L 457,479:xen/arch/x86/include/asm/hvm/vmx/vmx.h` shows `vpid_sync_vcpu_gva()` has not had any functional logic change since commits `434b6d5aa8b1` (2010, INVVPID type escalation) and `3c9c26645ddd` (2011, switched `.asid` to `.n1asid.asid`), with only a struct field rename in `f99b99ed6381` (2018). The identical `vpid_sync_vcpu_gva()` body remains at `xen/arch/x86/include/asm/hvm/vmx/vmx.h:457-479` in `dev-qubes`.
- **`xsa-history.tsv`**: Three XSAs touched `vmx.h` (`XSA-156`, `XSA-304`, `XSA-348`), none related to `vpid_sync_vcpu_gva()` or `VPID == 0`.
- **Tracker grep (`/srv/qubes-lab/tracker` on `aws`)**: **Duplicate of existing r44 wave leads**:
  - `work/XF44-0069/FINDINGS.md`: `LEAD X44-0069-01` (`xen/arch/x86/include/asm/hvm/vmx/vmx.h:476` in `r44`) reports this exact `vpid_sync_vcpu_gva()` `VPID == 0` host `BUG()` and nested `nv_n2asid` mismatch.
  - `work/XV-007/VERIFY.md` (verifying `X44-0060-02` at `vmx.c:3256` in `r44`) already verified this exact defect on `r44` and confirmed `r43`, `dev-qubes`, `staging`, and `stable-4.22` carry the same code.
  - Note also from `work/EXP-U67-ver/logs/xen-devel-idx/`: `xen-devel` had unmerged RFC/v2 patch series (`[RFC PATCH v3 1/3] vmx: Rewrite vpid_sync_vcpu_gva` in 2025 and `[PATCH v2 1/5] vmx: Refactor vpid_sync_vcpu_gva()` in Jul–Sep 2026).

### Other Tree (`r44`) Comparison

`r44` (`/srv/lanes/xenwave/trees/r44/xen/arch/x86/include/asm/hvm/vmx/vmx.h:455-477`) has the **exact same vulnerable code** in `vpid_sync_vcpu_gva()` (line 476: `__invvpid(type, v->arch.hvm.n1asid.asid, (u64)gva);`). The only difference between `r43` and `r44` in this region is that `r44` refactored `__invvpid()` (`vmx.h:425-446`) from `UNLIKELY_START(be, invvpid)` + `_ASM_BUGFRAME_TEXT(0)` to `asm_inline goto` branching to `vmfail: BUG();` (line 445), which preserves the identical host `BUG()` behavior on `CF == 1 || ZF == 1`.

### Variants Checked (`xenidx.py`)

Commands run on `r43`:
- `xenidx.py similar r43:xen/arch/x86/include/asm/hvm/vmx/vmx.h:vpid_sync_vcpu_gva -k 15`
- `xenidx.py query --tree r43 "invalidate VPID or ASID TLB entry without checking zero ASID" -k 15`

Hits inspected:
- `xen/arch/x86/hvm/vmx/vmx.c:3145-3149` (`vmx_invlpg`): direct caller of `vpid_sync_vcpu_gva()`, checks only global `cpu_has_vmx_vpid`, part of the same defect (`X43-0024-01`).
- `xen/arch/x86/hvm/vmx/vvmx.c:2043-2067` (`nvmx_handle_invvpid`): does not execute hardware `__invvpid`; safely calls `hvm_asid_flush_vcpu_asid(&vcpu_nestedhvm(current).nv_n2asid)` (clean).
- `xen/arch/x86/hvm/svm/svm.c:2359-2363` (`svm_invlpg`): safely calls `hvm_asid_flush_vcpu(v)` instead of hardware `invlpga` (clean).
- `xen/arch/x86/hvm/svm/svm.h:38-45` (`svm_invlpga`) and caller `xen/arch/x86/hvm/svm/svm.c:2334-2341` (`svm_invlpga_intercept`): **related AMD SVM variant** (outside this chunk; also noted as `V-007-03` in `work/XV-007/VARIANTS.md`) — passes `v->arch.hvm.n1asid.asid` (when `asid == 0`) or `vcpu_nestedhvm(v).nv_n2asid.asid` (when `asid != 0`) to `svm_invlpga()` without checking whether the selected ASID is `0` (only reachable under `nestedhvm=1` or `asid=0`, and AMD `INVLPGA` with ASID 0 flushes host TLB rather than raising a VMfail `BUG()`).
- `xen/arch/x86/include/asm/invpcid.h:11-55` (`invpcid`, `invpcid_flush_one`, `invpcid_flush_single_context`): host TLB flush helpers with hypervisor-controlled PCIDs and canonical addresses (clean).
- `xen/arch/x86/hvm/nestedhvm.c:74-92` (`nestedhvm_flushtlb_ipi`): calls `hvm_asid_flush_core()`, which safely checks `if ( data->disabled ) return;` (`asid.c:88`) (clean).
- `xen/arch/x86/include/asm/hvm/vmx/vmx.h:550-553` (`vpid_sync_all`): executes `INVVPID_ALL_CONTEXT`, where Intel hardware ignores `vpid` and `gva` (clean).

### Optional Features, Modes, and Parameters (Qubes Defaults)

| Parameter / Feature | Qubes Default | Source | Guest-modifiable? |
|---|---|---|---|
| `asid` (Xen boot param) | `true` (`asid=1`) | `xen/arch/x86/hvm/asid.c:17-18` (`opt_asid_enabled = true`); not overridden in `qubes-anaconda/qubesos.conf:56` (`GRUB_CMDLINE_XEN_DEFAULT`) or `qubes-vmm-xen/xen.spec.in:779-783` | No (host Xen boot command line only) |
| `vpid` (Xen boot param) | `true` (`vpid=1`) | `xen/arch/x86/hvm/vmx/vmcs.c:35-36` (`opt_vpid_enabled = true`); not overridden in Qubes GRUB defaults | No (host Xen boot command line only) |
| `unrestricted_guest` (Xen boot param & HW feature) | `true` on Westmere+ Intel CPUs | `xen/arch/x86/hvm/vmx/vmcs.c:38-39` (`opt_unrestricted_guest_enabled = true`); hardware capability `SECONDARY_EXEC_UNRESTRICTED_GUEST` present on Intel Westmere and later | No (host boot command line / host CPU feature) |
| `INVPCID` (guest CPUID feature) | Exposed to HVM/PVH guests when host CPU supports it (Haswell+) | `xen/include/public/arch-x86/cpufeatureset.h:195` (`XEN_CPUFEATURE(INVPCID, 5*32+10) /*H*/`) | No (guest cannot enable if hidden, but enabled by default on Haswell+ Intel hosts) |
| `nested_hvm` / `XEN_DOMCTL_CDF_nested_virt` | `false` (disabled) | `tools/libs/light/libxl_create.c:529` (`false`), `qubes-core-admin/templates/libvirt/xen.xml:25-27` (`<feature name='vmx' policy='disable'/>`), `xen/arch/x86/hvm/hvm.c:4203,4481` (`HVM_PARAM_NESTEDHVM` returns `-EINVAL`) | No (`XEN_DOMCTL_CDF_nested_virt` is dom0 domain-creation only) |

### Ratings

- `defect: high` — Unconditional `BUG()` on hardware `VMfailValid` when `v->arch.hvm.n1asid.asid == 0` is a direct mismatch with `hvm_asid_handle_vmenter()` and `vmx_vmenter_helper()` (which explicitly define `asid == 0` as VPID-disabled), turning a guest-emulated `INVPCID`/`INVLPG` into an immediate host hypervisor panic; additionally, `vpid_sync_vcpu_gva()` ignores `nv_n2asid` in nested L2 mode.
- `trigger under Qubes defaults: low` — Under default Qubes OS 4.3 configuration on standard Westmere+ Intel hardware (`asid=1`, `vpid=1`, `unrestricted_guest=1`, `nestedhvm=0`), every vCPU runs `vmx_vmenter_helper()` before executing guest code and holds `n1asid.asid >= 1`, so an unprivileged qube cannot reach `n1asid.asid == 0` unless the host is booted with non-default `asid=0` or `unrestricted_guest=0` (or runs on pre-Westmere Nehalem hardware without unrestricted guest).
