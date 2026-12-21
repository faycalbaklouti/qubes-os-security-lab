# Findings — Chunk X44-0069

## LEAD X44-0069-01 | xen/arch/x86/include/asm/hvm/vmx/vmx.h:476 | vpid_sync_vcpu_gva() passes VPID 0 to __invvpid(), triggering host BUG()

### Consequences
- **Host crash (`BUG()`) on `INVVPID` with `VPID == 0`** (`shown`): `vpid_sync_vcpu_gva()` unconditionally invokes `__invvpid(type, v->arch.hvm.n1asid.asid, (u64)gva)` with `type` equal to `INVVPID_INDIVIDUAL_ADDR` (0) or `INVVPID_SINGLE_CONTEXT` (1) whenever the host CPU supports either type. Per Intel SDM Vol. 3 (INVVPID), `VPID == 0` is invalid for types 0, 1, and 3 and causes `VMfailValid` (`ZF = 1`, `VM_INSTRUCTION_ERROR = 28`), which hits `jbe %l[vmfail]` and executes `BUG()` in `__invvpid()` (`xen/arch/x86/include/asm/hvm/vmx/vmx.h:436,445`).
- **Wrong VPID invalidated in nested VMX L2 mode** (`shown`): when `nestedhvm_vcpu_in_guestmode(v)` is true (non-default; `nestedhvm` is off under Qubes), `vpid_sync_vcpu_gva()` reads `v->arch.hvm.n1asid.asid` instead of `vcpu_nestedhvm(v).nv_n2asid.asid`, unlike `vmx_vmenter_helper()` (`xen/arch/x86/hvm/vmx/vmx.c:4949-4952`).

### Path from Attacker to the Line

#### Path A — HVM or PVH guest ring-0 `INVPCID` with MMIO descriptor (when `asid=0` is set)
1. Guest kernel (CPL 0) executes `INVPCID` with type `0` (`X86_INVPCID_INDIV_ADDR`) and its 128-bit memory operand referencing an MMIO page (for example, the vLAPIC page at `0xfee00000`, present in both HVM and PVH guests, or a cross-page RAM/MMIO boundary) so that the descriptor yields `pcid = 0` and a canonical linear address.
2. Hardware exits with `EXIT_REASON_APIC_ACCESS` (`xen/arch/x86/hvm/vmx/vmx.c:4693-4695`) or `EXIT_REASON_EPT_VIOLATION` (`xen/arch/x86/hvm/vmx/vmx.c:4758-4769` -> `ept_handle_violation()` -> `hvm_hap_nested_page_fault()` -> `handle_mmio_with_translation()` at `xen/arch/x86/hvm/io.c:91`).
3. `handle_mmio()` (`xen/arch/x86/include/asm/hvm/emulate.h:90-93`) calls `hvm_emulate_one_insn(x86_insn_is_mem_access, "MMIO")` (`xen/arch/x86/hvm/io.c:53-60`) -> `hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2829-2833`).
4. `x86_insn_is_mem_access()` (`xen/arch/x86/x86_emulate/util.c:31-62`) returns `true` because `INVPCID` (`66 0f 38 82`) has `s->ea.type == OP_MEM` and is not excluded in the switch.
5. `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:6276-6313`) checks `vcpu_must_have(invpcid)`, reads 16 bytes via `ops->read()` -> `linear_read()` (`xen/arch/x86/hvm/emulate.c:1256-1316`) -> `vlapic_mmio_read()` (`xen/arch/x86/hvm/vlapic.c:621-653`, returning `X86EMUL_OKAY` with `*pval = 0`), verifies `pcid == 0` and `is_canonical_address(mmvalp->xmm[1])`, and calls `ops->tlb_op(x86emul_invpcid, ...)`.
6. `hvmemul_tlb_op()` (`xen/arch/x86/hvm/emulate.c:2655-2666`) sees `x86emul_invpcid_type(aux) == X86_INVPCID_INDIV_ADDR` and `x86emul_invpcid_pcid(aux) == 0`, and calls `paging_invlpg(current, addr)`.
7. `paging_invlpg()` (`xen/arch/x86/mm.c:6580-6593`) checks `is_canonical_address(linear)` (true), calls `hap_invlpg(v, linear)` (`xen/arch/x86/mm/hap/hap.c:708-719`, which returns `1`), and calls `hvm_invlpg(v, linear)` (`xen/arch/x86/include/asm/hvm/hvm.h:582-585`).
8. `vmx_invlpg()` (`xen/arch/x86/hvm/vmx/vmx.c:3253-3257`) checks only `if ( cpu_has_vmx_vpid )` and calls `vpid_sync_vcpu_gva(v, linear)` (`xen/arch/x86/include/asm/hvm/vmx/vmx.h:455-477`).
9. `vpid_sync_vcpu_gva()` calls `__invvpid(type, v->arch.hvm.n1asid.asid, (u64)gva)` at `vmx.h:476` with `asid == 0` (set by `hvm_asid_handle_vmenter()` at `xen/arch/x86/hvm/asid.c:111-112,137-138` when `asid=0`), hitting `vmfail: BUG()` at `vmx.h:445`.

#### Path B — Guest real-mode `INVLPG` before a vCPU's first `vmx_vmenter_helper()` (when `!vmx_unrestricted_guest(v)`, even with default `asid=1`)
1. On a host with VPID but without unrestricted guest (hardware lacking `SECONDARY_EXEC_UNRESTRICTED_GUEST`, such as Intel Nehalem, or Xen boot parameter `unrestricted_guest=0`), a newly created vCPU (or secondary vCPU started via INIT-SIPI by an HVM guest) has zero-initialized `v->arch.hvm.n1asid.asid == 0`, `vmx_realmode == 1` (`vmx.c:1737-1750`), and `vm86_segment_mask != 0` (`vmx.c:1340,1356`).
2. Before `vmx_vmenter_helper()` (`xen/arch/x86/hvm/vmx/entry.S:108`) ever runs to assign a non-zero ASID, `entry.S:99-102` branches to `.Lvmx_goto_emulator` (`entry.S:195-198`) -> `vmx_realmode()` (`xen/arch/x86/hvm/vmx/realmode.c:152-190`) -> `vmx_realmode_emulate_one()` (`realmode.c:98-105`) -> `hvm_emulate_one()`.
3. Emulating a guest-controlled `INVLPG` instruction (`xen/arch/x86/x86_emulate/0f01.c:337-344`) invokes `ops->tlb_op(x86emul_invlpg, ...)` -> `hvmemul_tlb_op()` (`emulate.c:2633-2652`) -> `paging_invlpg()` -> `hap_invlpg()` -> `hvm_invlpg()` -> `vmx_invlpg()` -> `vpid_sync_vcpu_gva()` -> `__invvpid(type, 0, gva)` -> `BUG()` at `vmx.h:445`.

### What the Attacker Controls and What Goes Wrong

`vmx_vmenter_helper()` explicitly treats `p_asid->asid == 0` as meaning VPID is disabled for that vCPU (`xen/arch/x86/hvm/vmx/vmx.c:4954-4975`):
```c
    old_asid = p_asid->asid;
    need_flush = hvm_asid_handle_vmenter(p_asid);
    new_asid = p_asid->asid;

    if ( unlikely(new_asid != old_asid) )
    {
        __vmwrite(VIRTUAL_PROCESSOR_ID, new_asid);
        if ( !old_asid && new_asid )
        {
            /* VPID was disabled: now enabled. */
            curr->arch.hvm.vmx.secondary_exec_control |=
                SECONDARY_EXEC_ENABLE_VPID;
            vmx_update_secondary_exec_control(curr);
        }
        else if ( old_asid && !new_asid )
        {
            /* VPID was enabled: now disabled. */
            curr->arch.hvm.vmx.secondary_exec_control &=
                ~SECONDARY_EXEC_ENABLE_VPID;
            vmx_update_secondary_exec_control(curr);
        }
    }
```

However, `vmx_invlpg()` (`xen/arch/x86/hvm/vmx/vmx.c:3253-3257`) checks only the host hardware capability `cpu_has_vmx_vpid`, and `vpid_sync_vcpu_gva()` (`xen/arch/x86/include/asm/hvm/vmx/vmx.h:455-477`) passes `v->arch.hvm.n1asid.asid` directly to `__invvpid()` without checking that it is non-zero:
```c
static void cf_check vmx_invlpg(struct vcpu *v, unsigned long linear)
{
    if ( cpu_has_vmx_vpid )
        vpid_sync_vcpu_gva(v, linear);
}
```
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
```c
static always_inline void __invvpid(unsigned long type, u16 vpid, u64 gva)
{
    struct __packed {
        u64 vpid:16;
        u64 rsvd:48;
        u64 gva;
    }  operand = {vpid, 0, gva};

    /* Fix up #UD exceptions which occur when TLBs are flushed before VMXON. */
    asm_inline goto (
        "1: invvpid %[operand], %[type]\n\t"
        "   jbe %l[vmfail]\n\t"
        "2:" _ASM_EXTABLE(1b, 2b)
        :
        : [operand] "m" (operand), [type] "r" (type)
        : "memory"
        : vmfail );
    return;

 vmfail:
    BUG();
}
```

The guest controls execution of `INVPCID` (type `0`, `pcid = 0`, canonical `gva`, MMIO operand address) in Path A, or real-mode `INVLPG` at the initial/SIPI instruction pointer in Path B. When `v->arch.hvm.n1asid.asid == 0`, hardware rejects `INVVPID` type `0` (`INVVPID_INDIVIDUAL_ADDR`) or `1` (`INVVPID_SINGLE_CONTEXT`) with `ZF = 1` (`VMfailValid`, error 28), and `__invvpid()` panics the host at `BUG()`. (If the host CPU supported neither individual-address nor single-context `INVVPID` and escalated to `INVVPID_ALL_CONTEXT`, `vpid == 0` would be ignored; modern Intel CPUs support `INVVPID_INDIVIDUAL_ADDR`.)

### Preconditions Under Qubes Defaults and Uncertainties
- Domain type: any untrusted HVM or PVH qube with ring-0 kernel execution (including AppVMs, sys-net, sys-usb) on an Intel VMX host whose CPU supports VPID and `INVVPID_INDIVIDUAL_ADDR` (or `INVVPID_SINGLE_CONTEXT`).
- XSM: XSM is disabled under Qubes defaults (`# CONFIG_XSM is not set`); no privileged hypercall is used, so XSM does not block either path.
- Under default Qubes configuration on modern Intel CPUs (Westmere and later, where `unrestricted_guest` is present and `asid=1` is the default), every vCPU passes through `vmx_vmenter_helper()` before entering guest mode and receives a non-zero `n1asid.asid` (`>= 1`). Thus reaching `n1asid.asid == 0` requires a non-default Xen boot option (`asid=0`, or `unrestricted_guest=0`), older Intel Nehalem-class hardware lacking `SECONDARY_EXEC_UNRESTRICTED_GUEST`, or a 64-bit ASID generation overflow (`xen/arch/x86/hvm/asid.c:93-102`, practically unreachable).
- What could not be established from source alone: whether any Qubes host deployment or troubleshooting guide sets `asid=0` or `unrestricted_guest=0`, or whether any HVM save/restore path can trigger `hvm_emulate_one()` during `hvm_do_resume()` on a freshly restored vCPU before its first `vmx_vmenter_helper()` (initial inspection shows `hvm_io_assist` requires a pending ioreq, which is not restored on a brand-new vCPU).

### Decisive Lab Observation
- Boot an Intel VMX host with Xen command-line parameter `asid=0` (leaving `vpid` at its default `1`) and start an unprivileged HVM or PVH guest on a CPU exposing `INVPCID`.
- Observe Xen's serial console when the guest kernel executes a single `INVPCID` instruction (type 0, PCID 0, canonical address) whose 128-bit memory operand reads from the vLAPIC MMIO region (`0xfee00000`).
- Decisive observation: Xen immediately panics with `Xen BUG at arch/x86/include/asm/hvm/vmx/vmx.h:445` (or line 516 on `r43`), with stack trace showing `vmx_invlpg` -> `paging_invlpg` -> `hvmemul_tlb_op` -> `x86_emulate` -> `handle_mmio`. On a patched hypervisor that returns early when `asid == 0` (or when `!(v->arch.hvm.vmx.secondary_exec_control & SECONDARY_EXEC_ENABLE_VPID)`), the instruction completes without crashing the host.
- Similarly, on a host booted with `unrestricted_guest=0` (and default `asid=1`), observe the same Xen `BUG()` at `vmx.h:445` when an HVM guest brings up a secondary vCPU via INIT-SIPI whose initial real-mode code executes `INVLPG`.

### Duplicate Search
- Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47`, Xen 4.23-unstable): **unfixed**. `vpid_sync_vcpu_gva()` at `xen/arch/x86/include/asm/hvm/vmx/vmx.h:457-479` and `vmx_invlpg()` at `xen/arch/x86/hvm/vmx/vmx.c:3253-3257` are identical to `r44`.
- `git log -L :vpid_sync_vcpu_gva:xen/arch/x86/include/asm/hvm/vmx/vmx.h`: last touched by `434b6d5aa8` ("VMX: enforce INVVPID checking", after `7aab6d6523` "hvm: Share ASID logic between VMX and SVM"); never checked for `asid == 0`.
- `xsa-history.tsv`: `vmx.h` lists `XSA-156`, `XSA-304`, and `XSA-348` — none relate to `vpid_sync_vcpu_gva()` or `INVVPID` with `VPID == 0`.
- Tracker grep (`ssh aws` `/srv/qubes-lab/tracker`):
  - No advisory, proof, or doc in `/srv/qubes-lab/tracker/{advisories,proofs,docs}/` reports this defect.
  - `reproducers/pc-control-proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul/tests/test_pc_obscure_dma_xen_emul.c:1122` mentions `vmx_invlpg` only in a comment describing an unrelated older bug (`8eb223559992`: skipping `__invept()` when `vpid=0` in `vmx_vmenter_helper`).
  - `work/EXP-U67-ver/logs/xen-devel-idx/` lists unmerged upstream xen-devel mailing-list threads (`[RFC PATCH v3 1/3] vmx: Rewrite vpid_sync_vcpu_gva`, June–Aug 2025, and `[PATCH v2 1/5] vmx: Refactor vpid_sync_vcpu_gva()`, July–Sept 2026); neither has landed in `QubesOS/xen` `HEAD` (`119f9b8f47`).

### Comparison with r43
- **Same code in r43**: `xen/arch/x86/include/asm/hvm/vmx/vmx.h:526-548` (`vpid_sync_vcpu_gva`), `vmx.h:488-517` (`__invvpid`), and `xen/arch/x86/hvm/vmx/vmx.c:3145-3149` (`vmx_invlpg`) have identical logic and the same missing `n1asid.asid != 0` check.

### Variants Checked (`xenidx.py`)
- `xenidx.py similar r44:xen/arch/x86/include/asm/hvm/vmx/vmx.h:vpid_sync_vcpu_gva -k 15` and `xenidx.py query --tree r44 "invalidate vcpu TLB or VPID or ASID with guest linear address without checking zero ASID" -k 15`:
  - `xen/arch/x86/include/asm/hvm/vmx/vmx.h:__invvpid` (425-446): only other caller is `vpid_sync_all()` (`vmx.h:479-482`), which uses `INVVPID_ALL_CONTEXT` where `vpid == 0` is architecturally valid.
  - `xen/arch/x86/hvm/vmx/vmx.c:vmx_invlpg` (3253-3257): co-located caller of `vpid_sync_vcpu_gva()`; checks only `cpu_has_vmx_vpid`, not `n1asid.asid` or `SECONDARY_EXEC_ENABLE_VPID`.
  - `xen/arch/x86/hvm/vmx/vvmx.c:nvmx_handle_invvpid` (2040-2064): calls `hvm_asid_flush_vcpu_asid(&vcpu_nestedhvm(current).nv_n2asid)` instead of `__invvpid()`; does not trigger `BUG()`.
  - `xen/arch/x86/hvm/svm/svm.c:svm_invlpg` (2312-2316): calls `hvm_asid_flush_vcpu(v)` instead of an instruction; does not crash on `asid == 0`.
  - `xen/arch/x86/hvm/svm/svm.c:svm_invlpga_intercept` (2287-2294) / `xen/arch/x86/hvm/svm/svm.h:svm_invlpga` (34-37): AMD `INVLPGA` does not fail/panic on `asid == 0` (and is gated on nested SVM, off by default).
  - `xen/arch/x86/mm/hap/hap.c:flush_tlb` (735-769) / `xen/arch/x86/hvm/asid.c:hvm_asid_flush_vcpu` (80-84): resets `asid->generation = 0` without issuing `INVVPID`.
  - `xen/arch/x86/include/asm/invpcid.h:invpcid` (8-21): host Xen TLB flushing only, not guest-reachable with `vpid = 0`.
  - `xen/arch/x86/hvm/emulate.c:hvmemul_tlb_op` (2621-2676) / `xen/arch/x86/mm.c:paging_invlpg` (6580-6593): part of the call chain to `vpid_sync_vcpu_gva()`; `paging_invlpg` properly checks `is_canonical_address(linear)` before calling `hvm_invlpg()`.

### Optional Features, Modes, and Parameters
| Feature / Parameter | Qubes Default | Source | Guest-Changeable? |
|---|---|---|---|
| Xen `asid` boot param (`opt_asid_enabled`) | `true` (`asid=1`) | `xen/arch/x86/hvm/asid.c:17-18`; not overridden in `qubes-vmm-xen/config:105` or `qubes-anaconda/qubesos.conf:56` | No |
| Xen `vpid` boot param (`opt_vpid_enabled`) | `true` (`vpid=1`) | `xen/arch/x86/hvm/vmx/vmcs.c:37-38`; not overridden in Qubes configs | No |
| Xen `unrestricted_guest` boot param (`opt_unrestricted_guest_enabled`) | `true` (when CPU supports it: Intel Westmere+) | `xen/arch/x86/hvm/vmx/vmcs.c:40-41`; not overridden in Qubes configs | No |
| Guest CPUID `INVPCID` | Exposed to HVM/PVH when host CPU has `SECONDARY_EXEC_ENABLE_INVPCID` (Intel Haswell+) | `xen/include/public/arch-x86/cpufeatureset.h:198` (`/*H */`), `xen/arch/x86/cpu-policy.c:848-849` | No (guest uses it if exposed) |
| `nested_hvm` (secondary consequence only) | `false` | `tools/libs/light/libxl_create.c:437` (`libxl_defbool_setdefault(&b_info->nested_hvm, false)`) | No |

### Ratings
- `defect: high` — `vmx_vmenter_helper()` explicitly uses `n1asid.asid == 0` to represent VPID disabled, yet `vmx_invlpg()` and `vpid_sync_vcpu_gva()` omit any `asid != 0` check and invoke `__invvpid()` with `VPID == 0`, which architecturally fails with `VMfailValid` and executes `BUG()` to panic the host.
- `trigger under Qubes defaults: low` — Under default Qubes settings (`asid=1` and `unrestricted_guest=1` on modern Westmere+ Intel CPUs), `vmx_vmenter_helper()` runs before guest execution and sets `n1asid.asid >= 1`, so triggering requires a non-default Xen boot option (`asid=0` or `unrestricted_guest=0`), pre-Westmere Intel Nehalem hardware lacking unrestricted guest, or an infeasible 64-bit ASID generation wrap.
