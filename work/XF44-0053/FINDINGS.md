# Findings — Chunk X44-0053 (`xen/arch/x86/hvm/vlapic.c:1-1479`)

## LEAD X44-0053-01 | xen/arch/x86/hvm/vlapic.c:511 | Sub-dword REP MMIO writes to APIC_ICR trigger unratelimited Xen WARN() dumps

- **Path from attacker to the line:**
  1. Untrusted HVM or PVH qube executes a sub-dword repeating string store/move (`REP STOSW` with `bytes_per_rep=2, reps>=2`, `REP STOSB` with `bytes_per_rep=1, reps>=2`, or `REP MOVSW`/`REP MOVSB`) targeting guest physical address `0xfee00300` (`APIC_DEFAULT_PHYS_BASE + APIC_ICR`) in xAPIC mode on a host where GFN `0xfee00` has `p2m_mmio_dm` (default on all AMD SVM hosts and on Intel hosts without `virtualize_apic_accesses`).
  2. Nested page fault / EPT violation enters `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:1807`, calls `handle_mmio_with_translation()` at `hvm.c:1871` or `2002`) -> `handle_mmio_with_translation()` (`xen/arch/x86/hvm/io.c:81`) -> `hvm_emulate_one_mmio()` -> `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:2228`, calls `ops->rep_stos` for `STOS` with `nr_reps > 1`, or `ops->rep_movs` for `MOVS`).
  3. `hvmemul_rep_stos()` (`xen/arch/x86/hvm/emulate.c:2114`) queries `get_gfn_query_unlocked(..., 0xfee00, &p2mt)` (`emulate.c:2157`), sees `p2m_mmio_dm` (`emulate.c:2234`), and calls `hvmemul_do_mmio_buffer(gpa, reps, bytes_per_rep, IOREQ_WRITE, df, p_data)` (`emulate.c:2236`) (equivalently `hvmemul_rep_movs()` at `emulate.c:2030-2035` calls `hvmemul_do_mmio_addr()`).
  4. `hvmemul_do_io()` (`xen/arch/x86/hvm/emulate.c:283-299`) caps `p.count` only at the 4 KiB page boundary (`PAGE_SIZE - 0x300 = 0xd00`, leaving `p.count = 2` for `REP STOSW` or `4` for `REP STOSB`), then calls `hvm_io_intercept(&p)` (`xen/arch/x86/hvm/intercept.c:239`).
  5. `hvm_find_io_handler(&p)` (`intercept.c:215-237`) calls `hvm_mmio_accept()` (`intercept.c:23-40`) -> `vlapic_range()` (`xen/arch/x86/hvm/vlapic.c:1071-1079`), accepting both first and last bytes (`0xfee00300..0xfee00303`).
  6. `hvm_process_io_intercept()` (`intercept.c:156-194`) runs `for ( i = 0; i < p->count; i++ )` calling `ops->write()` -> `hvm_mmio_write()` (`intercept.c:57`) -> `vlapic_mmio_write()` (`xen/arch/x86/hvm/vlapic.c:917-964`) on every iteration without checking `softirq_pending()` or vCPU pause state.
  7. Each sub-dword write at `0xfee00300..0xfee00303` satisfies `(alignment + len) <= 4 && offset <= APIC_TDCR` (`vlapic.c:938`), performs a read-modify-write via `vlapic_read_aligned()` (`vlapic.c:942`), and calls `vlapic_reg_write(v, APIC_ICR, val)` (`vlapic.c:960`) -> `vlapic_ipi(vlapic, val, ...)` (`vlapic.c:852` -> `494`).
  8. Iteration `i = 0` writes `APIC_DM_INIT` (`0x500`) or `APIC_DM_STARTUP` (`0x600`), calls `vcpu_pause_nosync(vlapic_vcpu(vlapic))`, stores non-zero `vlapic->init_sipi.icr = icr_low`, and schedules `vlapic->init_sipi.tasklet` on the current pCPU (`vlapic.c:514-517`). Because `current` is still inside the `hvm_process_io_intercept` loop on that pCPU and has not descheduled, the tasklet cannot execute yet and `vlapic->init_sipi.icr` remains non-zero.
  9. Iteration `i = 1` (and `i = 2, 3` for 1-byte `REP STOSB`/`REP MOVSB`) re-reads `APIC_ICR` (still containing `APIC_DM_INIT`/`APIC_DM_STARTUP`), calls `vlapic_reg_write` -> `vlapic_ipi`, hits `if ( vlapic->init_sipi.icr != 0 )` (`vlapic.c:509`), and executes `WARN()` (`vlapic.c:511`).

- **What the attacker controls and what goes wrong:**
  - Attacker controls the xAPIC MMIO destination (`0xfee00300`), access width (`len = 1` or `2`), repetition count (`RCX >= 2`), direction flag (`DF = 0`), written data (`APIC_DM_INIT = 0x500` or `APIC_DM_STARTUP = 0x600`), and `APIC_ICR2` destination (e.g., an unmatched APIC ID so `vlapic_init_sipi_action` immediately clears `init_sipi.icr = 0` and unpauses the calling vCPU).
  - Quoted code (`xen/arch/x86/hvm/vlapic.c:507-518` and `938-961`):
    ```c
    /* vlapic_ipi (vlapic.c:507-518) */
    case APIC_DM_INIT:
    case APIC_DM_STARTUP:
        if ( vlapic->init_sipi.icr != 0 )
        {
            WARN(); /* should be impossible but don't BUG, just in case */
            break;
        }
        vcpu_pause_nosync(vlapic_vcpu(vlapic));
        vlapic->init_sipi.icr = icr_low;
        vlapic->init_sipi.dest = dest;
        tasklet_schedule(&vlapic->init_sipi.tasklet);
        break;
    ```
    ```c
    /* vlapic_mmio_write (vlapic.c:938-961) */
    if ( (alignment + len) <= 4 && offset <= APIC_TDCR )
    {
        if ( unlikely(len < 4) )
        {
            uint32_t reg = vlapic_read_aligned(vlapic, offset);
            ...
        }
        vlapic_reg_write(v, offset, val);
    }
    ```
    ```c
    /* hvm_process_io_intercept (intercept.c:156-194) */
    for ( i = 0; i < p->count; i++ )
    {
        ...
        rc = ops->write(handler, addr, p->size, data);
        if ( rc != X86EMUL_OKAY )
            break;
    }
    ```
  - Consequences:
    - `shown`: Violates the `vlapic->init_sipi.icr == 0` invariant in `vlapic_ipi()` and fires `WARN()` (`BUGFRAME_warn`, `xen/common/bug.c:68-71`) up to 3 times per single guest instruction, printing unratelimited `Xen WARN at arch/x86/hvm/vlapic.c:511` plus a full `show_execution_state(regs)` register and stack dump on release builds (`CONFIG_DEBUG` off).
    - `shown`: Because line 512 breaks without calling `vcpu_pause_nosync` again, the calling vCPU's pause count remains balanced (`1`), so once `hvm_process_io_intercept` returns the tasklet unpauses the vCPU and the guest can loop the instruction indefinitely, overwriting the Xen console ring buffer and flooding attached consoles.
    - `inferred`: On hosts with a slow serial console (or synchronous console logging enabled), continuous unratelimited `show_execution_state()` dumps from an unprivileged guest can cause severe host scheduling stalls or trigger a host NMI watchdog reset.

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: any HVM or PVH qube (Qubes defaults AppVMs to PVH and PCI/device qubes like `sys-net`/`sys-usb` to HVM; both have `X86_EMU_LAPIC` enabled). Even a 1-vCPU guest suffices.
  - CPU / Xen configuration: requires GFN `0xfee00` to have P2M type `p2m_mmio_dm`. This holds by default on **all AMD SVM Qubes hosts** (Xen implements no AMD AVIC and leaves `0xfee00` unmapped) and on Intel VMX hosts where `virtualize_apic_accesses` is absent or `apicv=0`. On Intel VMX hosts with `apicv=1` and `cpu_has_vmx_virtualize_apic_accesses` (modern Intel default), `0xfee00` is mapped as `p2m_mmio_direct` (`vmx.c:618`), causing `hvmemul_rep_stos` (`emulate.c:2231`) and `hvmemul_rep_movs` (`emulate.c:2019`) to return `X86EMUL_UNHANDLEABLE` and fall back to 1-rep `hvmemul_write`.
  - XSM: XSM is off by default under Qubes; no XSM check applies to guest MMIO emulation.
  - Unknowns: whether any Qubes host configuration enables synchronous serial console logging where unratelimited `WARN()` flooding provokes a watchdog timeout (log ring exhaustion and unratelimited `Xen WARN` emission occur regardless).

- **Decisive observation for a lab test:**
  - On an AMD bare-metal Qubes host (or an Intel host booted with `apicv=0`), have an unprivileged HVM or PVH guest in xAPIC mode execute a single 2-rep 16-bit string store (`REP STOSW`) or 4-rep 8-bit string store (`REP STOSB`) to `0xfee00300` carrying `APIC_DM_INIT` (`0x0500`) with an unmatched `APIC_ICR2` destination, then check `xl dmesg` in dom0: observe `Xen WARN at arch/x86/hvm/vlapic.c:511` followed by a full hypervisor register/stack dump for each extra iteration, and verify that repeating the instruction in the guest produces unbounded `Xen WARN` entries without guest throttling or crashing the guest.

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 505,520:xen/arch/x86/hvm/vlapic.c` and `git log -L 917,964:xen/arch/x86/hvm/vlapic.c` show lines 505-518 and 917-964 are completely unchanged (last touched by `4396761654` and `ed907a0214`); unfixed upstream.
  - `xsa-history.tsv`: lists XSA-45, XSA-108, XSA-462 for `vlapic.c`; none relate to sub-dword `REP` MMIO re-entry into `vlapic_ipi`.
  - `/srv/qubes-lab/tracker`: grep for `vlapic_ipi`, `vlapic_mmio_write`, `init_sipi` returned no advisory, finding, or open issue describing this `WARN()` trigger (`EXP-U4/covered-clean.md` marked `vlapic.c` clean without noticing this path).

- **Comparison with `r43`:**
  - Identical code exists in `r43` (`xen/arch/x86/hvm/vlapic.c:509-518` and `925-972`; `intercept.c` and `emulate.c` carry the same `REP` batching path).

- **Variants:**
  - Ran `xenidx.py similar r44:xen/arch/x86/hvm/vlapic.c:vlapic_ipi`, `xenidx.py similar r44:xen/arch/x86/hvm/vlapic.c:vlapic_mmio_write`, and `xenidx.py query --tree r44 "vcpu_pause_nosync tasklet_schedule WARN guest MMIO write"`, plus `grep -rn vcpu_pause_nosync xen/arch/x86/hvm/`.
  - Checked hits: `vlapic_apicv_write` (`vlapic.c:966-983`, single write per VM exit, not batched in `hvm_process_io_intercept`), `vioapic_write` (`vioapic.c:353-383`, no `vcpu_pause_nosync` or tasklet), `viridian.c:send_ipi` (`787-806`, FIXED vectors only, no INIT/SIPI). `vlapic.c:514` is the sole `vcpu_pause_nosync` caller under `xen/arch/x86/hvm/`.

- **Optional features, modes, and parameters:**
  - `X86_EMU_LAPIC` (`<apic/>`): Qubes default is enabled for all HVM and PVH qubes (`qubes-core-admin/templates/libvirt/xen.xml:82`, `tools/libs/light/libxl_x86.c:11,16`); guest cannot disable `has_vlapic(d)`.
  - xAPIC mode (`IA32_APIC_BASE.EXTD == 0, ENABLE == 1`): default at vCPU reset (`vlapic.c:1473`), and even a guest kernel that enabled x2APIC can transition `x2APIC -> HW-disabled -> xAPIC` via `WRMSR IA32_APIC_BASE` (`vlapic.c:1166-1193`).
  - `apicv` (Intel VMX `virtualize_apic_accesses`): Xen default `opt_apicv_enabled = true` (`xen/arch/x86/hvm/vmx/vmcs.c:43`); not overridden in `qubes-vmm-xen/xen.spec.in`; guest cannot change it.
  - AMD SVM AVIC: absent in Xen 4.22/4.19 (`grep -rn avic xen/arch/x86/hvm/svm/` returns nothing), so AMD hosts always leave `0xfee00` as `p2m_mmio_dm`; guest cannot change it.

- **Ratings:**
  - `defect: medium` — Violates an explicit "should be impossible" invariant (`vlapic.c:511`) on a single architectural string write, giving an unprivileged guest an unratelimited hypervisor `WARN()` and stack-dump flood in release builds (DoS on logs/serial consoles, no memory corruption or direct panic).
  - `trigger under Qubes defaults: medium` — Trivial and unconditional from any HVM or PVH qube on all AMD Qubes hosts (and Intel hosts without `virtualize_apic_accesses` / with `apicv=0`), but blocked on modern Intel VMX hosts with default `apicv=1` because `p2m_mmio_direct` prevents `REP` batching.

---

## LEAD X44-0053-02 | xen/arch/x86/hvm/vlapic.c:638 | Missing array_index_nospec on guest-controlled MMIO offset in vlapic_mmio_read and vlapic_mmio_write

- **Path from attacker to the line:**
  1. Untrusted HVM or PVH qube in xAPIC mode performs an MMIO read or write to a guest physical address (either an unmapped `p2m_mmio_dm` GPA causing NPF/EPT violation -> `hvm_hap_nested_page_fault()` `hvm.c:1871,2002` -> `handle_mmio_with_translation()` `io.c:81`, or on Intel VMX an `EXIT_REASON_APIC_ACCESS` at `vmx.c:4693` -> `handle_mmio()`).
  2. `hvm_emulate_one_mmio()` -> `hvmemul_read()` / `hvmemul_write()` -> `hvmemul_do_io()` (`xen/arch/x86/hvm/emulate.c:299`) -> `hvm_io_intercept(&p)` (`xen/arch/x86/hvm/intercept.c:239`).
  3. `hvm_find_io_handler(&p)` (`intercept.c:215-237`) calls `ops->accept()` -> `hvm_mmio_accept()` (`intercept.c:23-40`) -> `vlapic_range(current, first)` (`xen/arch/x86/hvm/vlapic.c:1071-1079`), checking `offset < PAGE_SIZE` via conditional branches with no `evaluate_nospec` / `lfence`.
  4. `hvm_process_io_intercept()` (`intercept.c:125` or `191`) calls `vlapic_mmio_read()` (`vlapic.c:621-653`) or `vlapic_mmio_write()` (`vlapic.c:917-964`).
  5. Both functions compute `unsigned int offset = address - vlapic_base_address(vlapic)` (`vlapic.c:626`, `921`), test `offset <= (APIC_TDCR + 3)` (`vlapic.c:636`) or `offset <= APIC_TDCR` (`vlapic.c:938`) with no `array_index_nospec()`, and pass `offset & ~0xf` into `vlapic_read_aligned()` (`vlapic.c:638`, `942`) -> `vlapic_get_reg(vlapic, offset)` (`xen/arch/x86/include/asm/hvm/vlapic.h:87-91`, dereferencing `&vlapic->regs->data[offset]`), and in `vlapic_mmio_write()` pass unclamped `offset` into `vlapic_reg_write(v, offset, val)` (`vlapic.c:960`).

- **What the attacker controls and what goes wrong:**
  - Attacker controls the 64-bit guest physical address `address` of the trapping MMIO access, hence the arbitrary 32-bit `unsigned int offset = address - vlapic_base_address(vlapic)` (up to `0xfffffff0` after `& ~0xf`), as well as `len` (`1, 2, 4`) and branch predictor training via valid xAPIC MMIO accesses.
  - Quoted code (`xen/arch/x86/hvm/vlapic.c:625-645` and `920-961`):
    ```c
    /* vlapic_mmio_read (vlapic.c:625-645) */
    struct vlapic *vlapic = vcpu_vlapic(v);
    unsigned int offset = address - vlapic_base_address(vlapic);
    unsigned int alignment = offset & 0xf, result = 0;

    if ( (alignment + len) <= 4 && offset <= (APIC_TDCR + 3) )
    {
        uint32_t reg = vlapic_read_aligned(vlapic, offset & ~0xf);

        switch ( len )
        {
        case 1: result = (uint8_t) (reg >> (alignment * 8)); break;
        case 2: result = (uint16_t)(reg >> (alignment * 8)); break;
        case 4: result = reg;                                break;
        }
    ```
    ```c
    /* vlapic_mmio_write (vlapic.c:920-961) */
    struct vlapic *vlapic = vcpu_vlapic(v);
    unsigned int offset = address - vlapic_base_address(vlapic);
    unsigned int alignment = offset & 0xf;

    offset &= ~0xf;
    ...
    if ( (alignment + len) <= 4 && offset <= APIC_TDCR )
    {
        if ( unlikely(len < 4) )
        {
            uint32_t reg = vlapic_read_aligned(vlapic, offset);
            ...
        }

        vlapic_reg_write(v, offset, val);
    }
    ```
    Contrast with Xen's own x2APIC MSR handlers in the same file (`vlapic.c:684` and `1066`):
    ```c
    reg = array_index_nospec(reg, sizeof(readable) * 8);
    ...
    vlapic_reg_write(v, array_index_nospec(offset, PAGE_SIZE), val);
    ```
  - Consequences:
    - `shown`: Under speculative execution bypassing the bounds branches in `vlapic_range()` (`vlapic.c:1078`) and `vlapic_mmio_read()` (`vlapic.c:636`) or `vlapic_mmio_write()` (`vlapic.c:938`), `vlapic_read_aligned()` -> `vlapic_get_reg()` performs a speculative out-of-bounds load at `&vlapic->regs->data[offset & ~0xf]` up to +4 GiB past the guest's `vlapic->regs` domheap page in Xen's directmap.
    - `inferred`: If a microarchitectural transmission gadget operates on the speculatively loaded `reg` / `*pval` value before misprediction recovery, an untrusted HVM or PVH guest could leak adjacent Xen heap or other-domain directmap memory (Spectre v1 / bounds-check bypass, the same class mitigated by `array_index_nospec` in `guest_rdmsr_x2apic`, `guest_wrmsr_x2apic`, `vioapic`, `vmsi`, and `hpet`).

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: any HVM or PVH qube on both Intel VMX and AMD SVM hosts (xAPIC mode is default at boot and always selectable by the guest via `WRMSR IA32_APIC_BASE`).
  - XSM: off by default; no XSM gate applies.
  - Unknowns: whether a practical Spectre-v1 side-channel gadget exists downstream of `*pval = result` (or inside `vlapic_mmio_write` RMW) on target Intel/AMD microarchitectures when mispredicting both `hvm_find_io_handler` -> `vlapic_range` and the `offset <= APIC_TDCR + 3` check; requires disassembly/hardware microarchitectural verification.

- **Decisive observation for a lab test:**
  - Inspect compiled `xen-syms` disassembly of `vlapic_mmio_read`, `vlapic_mmio_write`, and `hvm_find_io_handler` to confirm absence of `cmov`/`sbb` masking (`array_index_nospec`) or `lfence` between the `offset` comparison and the `mov (%rax,%rdx,1), ...` load from `vlapic->regs->data`, in contrast with `guest_rdmsr_x2apic` (`vlapic.c:684`) and `guest_wrmsr_x2apic` (`vlapic.c:1066`), and verify whether speculative load probing past `vlapic->regs` is observable via cache/timing telemetry in a controlled test.

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 621,653:xen/arch/x86/hvm/vlapic.c` and `git log -L 917,964:xen/arch/x86/hvm/vlapic.c` confirm neither function has `array_index_nospec`; unfixed upstream.
  - `xsa-history.tsv`: XSA-108 (`8d0a20587e4e`) addressed architectural OOB reads in x2APIC MSR handling (`guest_rdmsr_x2apic`), which later received `array_index_nospec`; xAPIC MMIO was missed.
  - `/srv/qubes-lab/tracker`: grep for `vlapic_mmio_read` and `vlapic_mmio_write` found no advisory or finding for missing `array_index_nospec` in xAPIC MMIO.

- **Comparison with `r43`:**
  - Identical code exists in `r43` (`xen/arch/x86/hvm/vlapic.c:621-653` and `925-972`).

- **Variants:**
  - Ran `xenidx.py similar r44:xen/arch/x86/hvm/vlapic.c:vlapic_mmio_read`, `xenidx.py similar r44:xen/arch/x86/hvm/vlapic.c:vlapic_mmio_write`, and `xenidx.py query --tree r44 "HVM MMIO read write handler register offset array_index_nospec"`.
  - Checked top hits: `guest_rdmsr_x2apic` (`vlapic.c:684`, HAS `array_index_nospec`), `guest_wrmsr_x2apic` (`vlapic.c:1066`, HAS `array_index_nospec`), `vlapic_apicv_write` (`vlapic.c:966-983`, caller `vmx_handle_apic_write` at `vmx.c:4164` applies bitwise `& 0xfff` keeping `offset` within 4096-byte `regs_page`), `vioapic_read_indirect` (`vioapic.c:126`, HAS `array_index_nospec`), `vioapic_write_redirent` (`vioapic.c:229`, HAS `array_index_nospec`), `hpet.c` (`126, 454, 496`, HAS `array_index_nospec`), `vmsi.c` (`366, 431, 441`, HAS `array_index_nospec`). `vlapic_mmio_read` and `vlapic_mmio_write` are the outlier xAPIC MMIO handlers lacking `array_index_nospec`.

- **Optional features, modes, and parameters:**
  - `X86_EMU_LAPIC` (`<apic/>`): Qubes default is enabled for all HVM and PVH qubes (`qubes-core-admin/templates/libvirt/xen.xml:82`, `tools/libs/light/libxl_x86.c:11,16`); guest cannot disable it.
  - xAPIC mode (`IA32_APIC_BASE.EXTD == 0, ENABLE == 1`): default at reset and always selectable by the guest via `WRMSR IA32_APIC_BASE`.
  - `spec-ctrl` / Spectre v1 mitigations: Xen relies on software `array_index_nospec()` / `evaluate_nospec()` for Spectre v1 bounds-check bypass (`xen/include/xen/nospec.h`); hardware IBRS/STIBP does not prevent Spectre v1 intra-mode bounds-check bypass.

- **Ratings:**
  - `defect: medium` — Missing `array_index_nospec()` on a guest-controlled MMIO array offset into `vlapic->regs->data[]` in both `vlapic_mmio_read` and `vlapic_mmio_write`, inconsistent with `guest_rdmsr_x2apic`, `guest_wrmsr_x2apic`, `vioapic`, `hpet`, and `vmsi`.
  - `trigger under Qubes defaults: medium` — The unguarded MMIO path is directly reachable by every HVM and PVH qube under Qubes defaults on both Intel and AMD hosts, though end-to-end speculative leakage depends on microarchitectural training of two branches (`vlapic_range` + `offset <= APIC_TDCR + 3`) and a downstream transmission gadget not yet confirmed in disassembly.
