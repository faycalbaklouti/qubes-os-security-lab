# Bug-Class Review Checklist: X44-0055 (`r44`)

Chunk: `X44-0055` | Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | Class: `G` | 870 lines | 11 functions
Files:
- `xen/arch/x86/hvm/vmx/entry.S:1-205` (3 functions)
- `xen/arch/x86/hvm/vmx/intr.c:1-421` (5 functions)
- `xen/arch/x86/hvm/vmx/realmode.c:1-244` (3 functions)

## Reachability Audit Against `scope.tsv`

`scope.tsv` classifies all three files as `G` with the generic note: "HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default". Checking the code against Qubes defaults:

- `xen/arch/x86/hvm/vmx/entry.S`: Reached by every HVM and PVH qube on Intel VMX hosts. `scope.tsv` omits that PV64 Linux stub domains (Qubes default for HVM qubes via `qubes-core-admin/templates/libvirt/xen.xml:196-197`) also reach the `.Lvmx_vmentry_fail` failure path (`entry.S:172-185`) via `XEN_DMOP_inject_event`, `XEN_DMOP_remote_shutdown`, and the shared ioreq page. In addition, `arch/x86/hvm/vmx/entry.o.unlikely` (`entry.S:101-105`) is only reached when `!vmx_unrestricted_guest(v)` (`vmx.c:1737`), which is not active on modern Intel hardware with Unrestricted Guest enabled.
- `xen/arch/x86/hvm/vmx/intr.c`: Reached by every HVM and PVH qube on Intel VMX hosts, and also influenced by PV64 stub domains (`XEN_DMOP_inject_msi`, `set_pci_intx_level`, `set_isa_irq_level`) and PCI-passthrough driver domains (pirq injection). Contrary to an assumption that nested helpers are unreached when nested HVM is off, `vmx_intr_assist()` calls `nvmx_intr_intercept()` (`intr.c:261`), which calls `nvmx_intr_blocked()` (`intr.c:170`), unconditionally on every pending IRQ; their nested-guest-mode branches remain unreachable because Qubes disables VMX/nested HVM (`<feature name='vmx' policy='disable'/>`, `qubes-core-admin/templates/libvirt/xen.xml:26`) and `HVM_PARAM_NESTEDHVM` returns `-EINVAL` (`hvm.c:4166-4171`).
- `xen/arch/x86/hvm/vmx/realmode.c`: `scope.tsv`'s statement "reached by every HVM or PVH qube" is overly broad for this file. All three functions (`realmode_deliver_exception`, `vmx_realmode_emulate_one`, `vmx_realmode`) are only reached when `vmx_realmode` or `vmx_emulate` is set, which only happens when `!vmx_unrestricted_guest(v)` (`vmx.c:1737,2021,4315`), i.e., on legacy Intel CPUs lacking Unrestricted Guest or when `unrestricted_guest=0` is explicitly configured on the hypervisor command line (shadow paging is not built: `# CONFIG_SHADOW_PAGING is not set`).

---

## Bug-Class Pass

### (a) Sizes, counts and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- `entry.S:89-94`: `VCPU_processor(%rbx)` is zero-extended into `%rax`, shifted left by `IRQSTAT_shift` (`ilog2(sizeof(irq_cpustat_t))`), and indexes `irq_stat+IRQSTAT_softirq_pending(%rip)`. `v->processor` is a hypervisor-maintained pCPU id `< NR_CPUS`.
- `entry.S:135-140`: `VCPU_vmx_launched(%rbx)` is read with `movzbl` and shifted left 31 bits (`shl $31, %ecx`); every writer in the tree stores only 0 or 1 (`entry.S:30`, `vvmx.c:1577`, zero-initialized struct). `CPUINFO_scf(%rsp)` is masked with `SCF_verw` (`1 << 3`), checked at compile time by `BUILD_BUG_ON(SCF_verw & ~0xff)`.
- `intr.c:215-222` (`vmx_sync_exit_bitmap`): `n = ARRAY_SIZE(v->arch.hvm.vmx.eoi_exit_bitmap)` (`256 / 64 = 4`); `find_first_bit(..., n)` returns `i < 4`, matching `EOI_EXIT_BITMAP(0..3)`. Writers (`vmx_set_eoi_exit_bitmap`, `vmx_clear_eoi_exit_bitmap` in `vmcs.c:1638-1650`) take `u8 vector` (`0..255`), so `vector / BITS_PER_LONG` is `0..3`.
- `intr.c:291,410` (`vmx_intr_assist`): `tpr_threshold = intack.vector >> 4` where `intack.vector` is `uint8_t`, yielding `0..15` (bits 31:4 always zero), and `hvm_interrupt_blocked()` (`hvm.c:3919-3921`) guarantees `(tpr >> 4) >= (intack.vector >> 4)` so `TPR_THRESHOLD <= VTPR[7:4]`.
- `intr.c:379-383`: `GUEST_INTR_STATUS` low byte (RVI) is cleared and updated with `VMX_GUEST_INTR_STATUS_SUBFIELD_BITMASK & intack.vector` (`0xff`).
- `realmode.c:42-44` (`realmode_deliver_exception`): `vector` arrives as `X86_EXC_UD` (6), `hvmemul_ctxt->ctxt.event.vector` (`0..255` from `x86_emulate`), or `(uint8_t)intr_info` (`0..255`). `last_byte = (vector * 4) + 3` is `3..1023`, no integer overflow; checked against `idtr->limit < last_byte`.
- `realmode.c:75-81`: `pstk` is `uint32_t`, decremented by 6 (`regs->esp -= 6` or `regs->sp -= 6`) and added to `ss.base`; wraps modulo 2^32 for real-mode physical address passed to `hvm_copy_to_guest_phys()`.
- Leads produced: none.

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Audited every array access in `entry.S`, `intr.c`, and `realmode.c`:
  - `entry.S:94`: `irq_stat` indexed by hypervisor-owned `VCPU_processor(%rbx)`, not guest-controlled.
  - `intr.c:221`: `v->arch.hvm.vmx.eoi_exit_bitmap[i]` indexed by `i = find_first_bit(..., 4)`, bounded by bit position `< 4` in hypervisor-owned bitmask.
  - `intr.c:358-370`: debug-only `#ifndef NDEBUG` `printk` loop over constant `X86_IDT_VECTORS / 32` (8 words); not compiled in Qubes (`# CONFIG_DEBUG is not set`).
  - `realmode.c:75,201-202`: constant indices `x86_seg_ss` and `x86_seg_cs` into `hvmemul_ctxt.seg_reg[]`.
- No guest-controlled array index exists in this chunk.
- Leads produced: none.

### (c) Guest memory read twice (double fetch) / guest copy handles
- `entry.S` and `intr.c`: perform no guest memory copies (`copy_from_guest`, `copy_to_guest`, or `hvm_copy_*`).
- `realmode.c:44` (`realmode_deliver_exception`): single 4-byte `hvm_copy_from_guest_phys(&cs_eip, idtr->base + vector * 4, 4)` into local `cs_eip`, with return value checked against `HVMTRANS_okay` (XSA-63 fix intact).
- `realmode.c:81` (`realmode_deliver_exception`): single 6-byte `hvm_copy_to_guest_phys(pstk, frame, sizeof(frame), current)` from fully initialized `uint16_t frame[3]`.
- `realmode.c:105`: instruction fetch/operands delegated to `hvm_emulate_one()`.
- Leads produced: none.

### (d) Locking, lock order, RCU, teardown races, use-after-free
- `entry.S`: executes on `current` vCPU with its VMCS loaded on the local pCPU; checks `irq_stat` softirq pending after `cli` (`entry.S:93-95`) and re-enables interrupts before `do_softirq()` (`entry.S:202`), `vmx_realmode()` (`entry.S:196`), and `vmx_vmentry_failure()` (`entry.S:173`). `ASSERT_NOT_IN_ATOMIC` at `entry.S:87` guards entry invariants (in debug builds).
- `intr.c:218-222` (`vmx_sync_exit_bitmap`): lockless atomic synchronization with concurrent `vmx_set_eoi_exit_bitmap()` / `vmx_clear_eoi_exit_bitmap()` (`vmcs.c:1638-1650`) called from `vlapic_set_irq()` on other pCPUs; `clear_bit(i, &eoi_exitmap_changed)` (locked `btr`, full barrier on x86) precedes the read of `eoi_exit_bitmap[i]` so updates are not lost.
- `intr.c:225-411` (`vmx_intr_assist`): operates on `current` vCPU; delegates locking to `pt_update_irq()`, `hvm_vcpu_has_pending_irq()`, `hvm_vcpu_ack_pending_irq()`, and `pt_intr_post()`.
- `realmode.c`: operates solely on `current` vCPU and stack-local `hvmemul_ctxt`.
- Leads produced: none.

### (e) Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU domain locks, grant maps)
- Checked all 11 functions in `entry.S`, `intr.c`, and `realmode.c`: none directly acquire or release page, domain, or grant references (`hvm_copy_{from,to}_guest_phys` in `realmode.c:44,81` manages its own page references internally).
- Leads produced: none.

### (f) Error paths leaving state half-updated
- **`entry.S:172-186` (`.Lvmx_vmentry_fail` in `vmx_asm_vmexit_handler`)**: On `vmresume`/`vmlaunch` hardware instruction failure, `SAVE_ALL` (`entry.S:174`, `asm_defns.h:246`) executes `xor %ebx, %ebx`, clearing `%rbx` to `0`. Unlike `vmx_asm_vmexit_handler` (`entry.S:28`) and `vmx_asm_do_vmentry` (`entry.S:188`), `.Lvmx_vmentry_fail` does **not** reload `%rbx` via `GET_CURRENT(bx)` before calling `vmx_vmentry_failure()` (`entry.S:184`, preserves callee-saved `%rbx == 0`) and jumping to `.Lvmx_process_softirqs` (`entry.S:185` -> `entry.S:201-204`). When `do_softirq()` returns instead of descheduling `current` (which happens deterministically when `d->is_shutting_down == 1` and `v->defer_shutdown == 1` cause `domain_crash()` -> `domain_shutdown()` to return early at `domain.c:1399-1403` without pausing `v` or raising `SCHEDULE_SOFTIRQ`), `.Lvmx_process_softirqs` jumps to `.Lvmx_do_vmentry` (`entry.S:84`), where `entry.S:89` (`mov VCPU_processor(%rbx), %eax`) dereferences `0x0 + offsetof(struct vcpu, processor)` in ring 0, panicking the host. Recorded as **LEAD X44-0055-01**.
- `entry.S:99-110` (`arch/x86/hvm/vmx/entry.o.unlikely` + `.Lvmx_vmentry_restart`): Noted a non-security quirk when BOTH `!vmx_unrestricted_guest(v)` AND `nestedhvm_vcpu_in_guestmode(curr) && stale_np2m` hold: `vmx_enter_realmode()` (`entry.S:104`, `vmx.c:4020-4021`) saves `regs->eflags` into `vm86_saved_eflags` and sets `X86_EFLAGS_VM | X86_EFLAGS_IOPL`, then `vmx_vmenter_helper()` returns `false` (`vmx.c:4941-4942`) and jumps to `.Lvmx_vmentry_restart` (`entry.S:191`) without restoring `regs->eflags`, so a second pass overwrites `vm86_saved_eflags` with `IOPL=3`. Unreachable under Qubes defaults (requires both nested HVM and a CPU without Unrestricted Guest) and affects only the guest's own `EFLAGS.IOPL` in real mode.
- `intr.c`: All `goto out` paths in `vmx_intr_assist()` properly reach the `TPR_THRESHOLD` write (`intr.c:406-410`); early returns (`intr.c:238,243,248`) precede any state modification except setting MTF on `single_step`.
- `realmode.c:162-174,231-233`: `VM_ENTRY_INTR_INFO` is cleared on entry and reinstated on exit if not discharged into real mode (`intr_info` zeroed on line 173 when delivered). `hvm_emulate_writeback()` (`realmode.c:229`) runs on every exit path from `vmx_realmode()`.
- Leads produced: **X44-0055-01**.

### (g) Hypercall continuations, preemption, unbounded loops
- `entry.S`: Not a hypercall continuation; checks `softirq_pending` before every VM entry (`entry.S:89-95`) and handles softirqs via `.Lvmx_process_softirqs`.
- `intr.c:218-222` (`vmx_sync_exit_bitmap`): `while ( (i = find_first_bit(&eoi_exitmap_changed, 4)) < 4 )` drains 4 bits (~30-50 cycles per iteration) vs remote `vlapic_set_irq()` requiring VMExit (>1000 cycles per flip), so remote vCPUs cannot realistically starve the drain loop.
- `intr.c:254-310` (`vmx_intr_assist`): `do { ... } while ( intack.source == hvm_intsrc_none );` only repeats if `hvm_vcpu_ack_pending_irq()` returns `hvm_intsrc_none` after a pending source (`nmi_pending`, `mce_pending`, or `vpic.int_output`) was concurrently cleared (`vlapic_ack_pending_irq()` always returns 1); cannot spin unboundedly.
- `realmode.c:41-68` (`realmode_deliver_exception`): `again:` retry loop transitions at most `insn_len != 0 -> GP -> DF -> hvm_triple_fault()` (max 4 iterations).
- `realmode.c:177-203` (`vmx_realmode`): `while` loop checks `!softirq_pending(smp_processor_id())` on every emulated instruction with interrupts enabled (`entry.S:196`) and breaks on pending I/O or `mmio_retry` (`realmode.c:192`).
- Leads produced: none.

### (h) Debug-only `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- `entry.S:87`: `ASSERT_NOT_IN_ATOMIC` (compiled out when `NDEBUG`, i.e., Qubes `# CONFIG_DEBUG is not set`).
- `entry.S:135`: `BUILD_BUG_ON(SCF_verw & ~0xff)` (compile-time only).
- `entry.S:184`: `call vmx_vmentry_failure` calls `domain_crash(curr->domain)` (`vmcs.c:1849`), which assumes `do_softirq()` at `entry.S:203` will never return — violated in **LEAD X44-0055-01**, turning the `domain_crash()` path into a ring-0 NULL pointer dereference host panic (`#PF` in Xen).
- `intr.c:61`: `ASSERT(intack.source != hvm_intsrc_none)` — all callers in `intr.c` verify `intack.source != hvm_intsrc_none` before calling `vmx_enable_intr_window()`.
- `intr.c:289-290`: `ASSERT(vlapic_enabled(vcpu_vlapic(v)))` and `ASSERT(intack.source == hvm_intsrc_lapic)` — guaranteed by `hvm_interrupt_blocked()` (`hvm.c:3917-3922`) and `vlapic_has_pending_irq()` (`vlapic.c:1338`).
- `intr.c:374`: `ASSERT(intack.vector >= pt_vector)` (with diagnostic `#ifndef NDEBUG` dump at `intr.c:333-373`) — debug-only (`# CONFIG_DEBUG is not set` in Qubes); in release builds `vmx_set_eoi_exit_bitmap(v, intack.vector)` operates safely on `uint8_t` (`0..255`).
- `realmode.c:59`: `hvm_triple_fault()` invokes `domain_shutdown(d, reason)` on the guest domain only.
- `realmode.c:149`: `domain_crash(curr->domain)` crashes only the guest domain on unhandleable emulation or protected-mode fault during realmode emulation.
- Leads produced: **X44-0055-01**.

### (i) Data copied to a guest that wasn't fully initialized
- `entry.S`: Restores guest CR2 (`entry.S:120-121`) and guest GPRs (`entry.S:142-156`) from `cpu_user_regs`; executes conditional `VERW` (`entry.S:158-161`) after popping all GPRs to flush CPU buffers against MDS/TAA/RFDS/MMIO stale data.
- `intr.c`: Writes only VMCS control/status fields (`GUEST_INTERRUPTIBILITY_INFO`, `EOI_EXIT_BITMAP`, `GUEST_INTR_STATUS`, `TPR_THRESHOLD`); copies no data to guest memory.
- `realmode.c:70-81`: `uint16_t frame[3]` has all 3 elements (`frame[0]`, `frame[1]`, `frame[2]`, 6 bytes total, no padding) explicitly assigned before `hvm_copy_to_guest_phys(pstk, frame, sizeof(frame), current)`.
- Leads produced: none.

### (j) 32-bit compat translation; PV / HVM / PVH differences; state of other vCPUs
- All three files are VMX-specific (HVM and PVH domains only; PV domains do not execute VMX entry/exit code).
- PVH vs HVM: both set `is_hvm_domain(d) == true` and execute `entry.S` and `intr.c`. Under Qubes defaults, PVH qubes (AppVMs) have no stub domain and no vPIC/vIOAPIC/emulated IOREQ servers, whereas HVM qubes (`sys-net`, `sys-usb`, HVM templates/qubes) run a PV64 Linux stub domain with `XSM_DM_PRIV` (`dm_op` + shared ioreq page), which is the exact attacker class able to reach `.Lvmx_vmentry_fail` in **LEAD X44-0055-01**.
- Cross-vCPU state: `intr.c:218-222` (`vmx_sync_exit_bitmap`) reads `eoi_exit_bitmap[]` / `eoi_exitmap_changed` updated by remote vCPUs via `vlapic_set_irq()`, with proper atomic bit ops and clear-before-read ordering. In `entry.S:172-186`, concurrent or prior `domain_shutdown()` on `d` (from another vCPU or stubdom `XEN_DMOP_remote_shutdown`) interacts fatally with `v->defer_shutdown` and missing `GET_CURRENT(bx)` (**LEAD X44-0055-01**).
- 32-bit compat: no compat hypercall structures are parsed in this chunk; `realmode.c:75-78` handles 16-bit vs 32-bit `SS.db` stack pointer width cleanly.
- Leads produced: **X44-0055-01**.

### (k) XSM checks (privileged operations reachable by stubdom or driver domain)
- None of the 11 functions in `entry.S`, `intr.c`, or `realmode.c` perform XSM checks directly (they execute on the VMX entry/exit path of the running vCPU).
- Upstream callers feeding untrusted state into this chunk were verified under `# CONFIG_XSM is not set` (`xen/include/xsm/dummy.h`):
  - `xsm_dm_op(XSM_DM_PRIV, d)` (`dm.c:363`, `dummy.h:712-716`) intentionally permits a stub domain (`current->domain->target == d`) to call `XEN_DMOP_inject_event` and `XEN_DMOP_remote_shutdown` on its target HVM domain, which feeds `.Lvmx_vmentry_fail` in **LEAD X44-0055-01**.
  - `HVM_PARAM_NESTEDHVM` (`hvm.c:4166-4171`) unconditionally returns `-EINVAL`, preventing guests or stubdoms from enabling nested VMX (`nvmx_intr_intercept` / `nvmx_intr_blocked` nested branches).
- Leads produced: **X44-0055-01** (via stubdom-permitted `XSM_DM_PRIV` entry points).

### (l) Chunk's own XSA history (completeness of fixes and recurrence of the same bug class)
Checked every XSA listed in `xsa-history.tsv` for these three files against `r44` and upstream commits in `/srv/qubes-lab/repos/xen`:
- **`entry.S` — XSA-254 (`13682ca8c94b`+5, Meltdown/Spectre v1/v2, `SAVE_ALL` + RSB + `MSR_SPEC_CTRL`)**:
  - `SAVE_ALL` at `entry.S:25` zeroes all GPRs on VMExit; RSB stuffing (`entry.S:40`) and `MSR_SPEC_CTRL` restoration (`entry.S:50-56`) run before any `ret`/`call *`/`jmp *`.
  - **Incomplete/related issue at `.Lvmx_vmentry_fail` (`entry.S:172-186`)**: Commit `13682ca8c94b` introduced `SAVE_ALL` (which zeroes `%rbx`), and later commit `499a76634d` changed `.Lvmx_vmentry_fail` from `domain_crash_synchronous() + BUG` to `domain_crash() + jmp .Lvmx_process_softirqs` without adding `GET_CURRENT(bx)` after `SAVE_ALL` (**LEAD X44-0055-01**). Also checked `SPEC_CTRL` notes at `entry.S:176-182` (note: Jan Beulich observed on `xen-devel` 2026-07 `msg00402.html` that in VMfailValid on MSR-load-list processing, guest MSR list entries are only processed after VM-entry control checks, and Intel SDM 27.4 confirms MSR loading happens after VM-entry control checks in 27.2, causing VMExit `EXIT_REASON_MSR_LOADING` rather than VMfailValid, so `entry.S:179-181`'s assumption about MSR lists not running on VMfailValid holds).
- **`entry.S` — XSA-404 (`e06b95c1d44a`+5, DRPW / runtime-conditional `VERW`) & XSA-452 (`475fa20b7384`+4, RFDS / late `VERW` after popping GPRs)**:
  - Verified `entry.S:135-163`: `movzbl VCPU_vmx_launched(%rbx), %ecx; shl $31, %ecx; movzbl CPUINFO_scf(%rsp), %eax; and $SCF_verw, %eax; or %eax, %ecx` correctly encodes `SF = launched` and `PF = !SCF_verw`; 15 `pop`s preserve flags; `jpe .L_skip_verw` runs `verw STK_REL(CPUINFO_verw_sel, CPUINFO_error_code)(%rsp)` (matching `%rsp` after 15 pops); `VERW` preserves `SF` for `jns .Lvmx_launch`. Fix is complete.
- **`entry.S` — XSA-455 (`c62673c4334b`+4, `scf` rename / spec-ctrl confusion)**:
  - Verified `entry.S:52` uses `CPUINFO_xen_spec_ctrl(%rsp)` (`unsigned int`) for `MSR_SPEC_CTRL` and `entry.S:62,138` use `CPUINFO_scf(%rsp)` (`uint8_t`) for `SCF_entry_bhb` and `SCF_verw`. Fix is complete.
- **`entry.S` — XSA-456 (`954c983abcee`+4, BHI / software BHB-clearing sequences)**:
  - Verified `entry.S:62-69`: `testb $SCF_entry_bhb, CPUINFO_scf(%rsp)` calls `clear_bhb_loops` or `clear_bhb_tsx` (both preserve `%rbx` and `%rsp` per `bhb-thunk.S`) after `DO_OVERWRITE_RSB` and `restore_spec_ctrl`, followed by `ALTERNATIVE "lfence", "", X86_SPEC_NO_LFENCE_ENTRY_VMX` (dropped only when `!opt_bhb_entry_hvm`, `spec_ctrl.c:2472-2473`). `SCF_entry_ibpb` is handled via VM-exit MSR load list (`vmcs.c:1384-1386`). Fix is complete.
- **`intr.c`**: No XSA history in `xsa-history.tsv`.
- **`realmode.c` — XSA-63 (`6bb838e7375f`+3, CVE-2013-4355, unchecked `hvm_copy_from_guest_phys()` leaking stack contents)**:
  - Verified `realmode.c:43-45` still checks `hvm_copy_from_guest_phys(&cs_eip, idtr->base + vector * 4, 4) != HVMTRANS_okay` before using `cs_eip`, and no other `hvm_copy_from_guest_*` call exists in this chunk. `frame[3]` passed to `hvm_copy_to_guest_phys()` (`realmode.c:70-81`) is fully initialized. Fix is complete.
- Leads produced: **X44-0055-01**.
