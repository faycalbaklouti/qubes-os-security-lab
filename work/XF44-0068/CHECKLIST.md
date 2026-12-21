# Bug-Class Checklist — X44-0068 (`xen/arch/x86/include/asm/hvm/vlapic.h:1-141`, tree `r44`)

## a. Sizes, counts, and indices from a guest
Checked `vlapic_get_reg` (`vlapic.h:87-91`) and `vlapic_set_reg` (`vlapic.h:93-97`), which index `vlapic->regs->data[reg]` using `uint32_t reg` without internal bounds or alignment checks, and checked every caller across `r44`:
- Constant `APIC_*` offsets (all 16-byte aligned, `<= 0x3e0`) and bounded loops (`APIC_IRR`/`APIC_ISR`/`APIC_TMR + 0x10 * i` for `i = 0..7`, max `0x270`; `APIC_LVTT + 0x10 * i` for `i = 0..5`, max `0x370`) in `vlapic.c`, `hvm.c`, `emulate.c`, `svm.c`, `viridian/synic.c`, `vpt.c`, and `vpmu.c`.
- `vlapic_mmio_read` (`vlapic.c:626-638`) and `vlapic_mmio_write` (`vlapic.c:921-960`): `vlapic_range` (`vlapic.c:1071-1079`) via `hvm_mmio_accept` (`intercept.c:23-40`) validates `offset < PAGE_SIZE` for first and last bytes; the handlers enforce `offset <= APIC_TDCR + 3` (`0x3e3`) / `offset <= APIC_TDCR` (`0x3e0`) and mask `offset & ~0xf` (`<= 0x3e0 < 1024`).
- `guest_rdmsr_x2apic` (`vlapic.c:671-692`): bounds `reg < sizeof(readable) * 8` (`64`), checks the `readable` allowlist bitmap, and computes `offset = reg << 4` (`<= 0x3e0 < 1024`).
- `guest_wrmsr_x2apic` (`vlapic.c:988-1066`): restricts writable offsets by an explicit `switch (offset)` allowlist before `vlapic_reg_write`; inside `vlapic_reg_write` (`vlapic.c:860-880`), the variable-`reg` `vlapic_set_reg(vlapic, reg, val)` is restricted by `switch (reg)` to the six LVT registers (`0x320..0x370`).
- `vlapic_apicv_write` (`vlapic.c:966-969`): called only from `vmx_handle_apic_write` (`vmx.c:4164`) with `exit_qualification & 0xfff`, then masks `offset & ~0xf` (`0..0xff0`); `vlapic->regs` is backed by a full zeroed 4096-byte page (`vlapic.c:1695-1706`) even though `struct hvm_hw_lapic_regs` declares `uint8_t data[1024]`, and VT-x APIC-write VM exits occur only for virtualized offsets `<= 0x3f0`.
- Checked bitmap macros `VEC_POS`, `REG_POS`, `vlapic_test_vector`, `vlapic_test_and_set_vector`, `vlapic_test_and_clear_vector`, `vlapic_set_vector`, and `vlapic_clear_vector` (`vlapic.h:54-65`) and every caller (`vlapic.c:90,95,146,160,162,446,466,1394,1411`, `vmx.c:2240-2241`, plus `vlapic_ack_pending_irq` callers `irq.c:564,567` and `vvmx.c:1391,1398`). Every caller passes a value in `[0, 255]` (`uint8_t`, `0x10..0xff` loop, `vector != -1` from `vlapic_find_highest_isr`, or `intr_info & INTR_INFO_VECTOR_MASK`), keeping `REG_POS(vec)` in `[0x00, 0x70]` within the `0x80`-byte register block. `vlapic_test_and_clear_vector` is unused.
- Checked `_VLAPIC_ID`, `VLAPIC_ID`, and `vlapic_base_address` (`vlapic.h:23-25,41-42`): mask/shift expressions only.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
Checked array indexing in `vlapic_get_reg` (`vlapic.h:90`), `vlapic_set_reg` (`vlapic.h:96`), and `vlapic_*_vector` (`vlapic.h:54-65`):
- `guest_rdmsr_x2apic` (`vlapic.c:684`) clamps `reg = array_index_nospec(reg, sizeof(readable) * 8)` before `test_bit` and `vlapic_read_aligned` -> `vlapic_get_reg`.
- `guest_wrmsr_x2apic` (`vlapic.c:1066`) clamps `array_index_nospec(offset, PAGE_SIZE)` before `vlapic_reg_write`, and `vlapic_reg_write` (`vlapic.c:879`) uses `array_access_nospec(vlapic_lvt_mask, ...)` before `vlapic_set_reg`.
- `vmx_handle_apic_write` (`vmx.c:4164`) masks `exit_qualification & 0xfff` (data-dependency mask keeping `offset & ~0xf` inside the 4096-byte `regs_page`).
- `vlapic_mmio_read` (`vlapic.c:636-638`) and `vlapic_mmio_write` (`vlapic.c:938-942`, outside this chunk) do not apply `array_index_nospec` to `offset`; however, any access accepted by `vlapic_range` (`vlapic.c:1078`) already has `0 <= offset < PAGE_SIZE`, so a mispredicted `offset <= APIC_TDCR + 3` stays within the guest's own zeroed 4096-byte `regs_page`, and reaching `vlapic_mmio_read` on an out-of-page GPA would require speculating past `hvm_mmio_accept` across multiple indirect calls (`ops->accept`, `ops->check`, `ops->read`, `mmio.ops->read`) with no subsequent secret-dependent load on the returned value.
- Vector bitmap macros (`vlapic.h:54-65`) only receive 8-bit vectors (`0..255`).
- Leads: none.

## c. Guest memory read twice (double fetch) and guest copy helpers
Checked the entire header (`vlapic.h:1-141`):
- No `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls exist in `vlapic.h`.
- Checked `vlapic_get_reg` (`vlapic.h:90`) reading `vlapic->regs->data[reg]` without `READ_ONCE`/`volatile`: `vlapic->regs` is a Xen-owned domheap page mapped as the VMCS virtual-APIC page when APICv is active, so hardware updates for the owning vCPU occur only while in guest mode, not concurrently with Xen on that vCPU. Cross-vCPU reads (`vlapic_match_logical_addr`, `VLAPIC_ID`, `vlapic_error`) can race with the target vCPU updating its own LAPIC registers, affecting at most intra-domain interrupt routing or a guest warning printk.
- Checked macro argument multiple-evaluation in `_VLAPIC_ID` (`vlapic.h:23`), `VLAPIC_ID` (`vlapic.h:25`), `vlapic_xapic_mode` (`vlapic.h:46`), and `vlapic_*_vector` (`vlapic.h:56-65`): all callers in `r44` pass simple variables with no side effects.
- Leads: none.

## d. Locking, RCU, races with vCPU or domain teardown, and use after free
Checked `struct vlapic` (`vlapic.h:67-82`) and lifecycle of `vlapic->regs` / `vlapic->regs_page` across `vlapic_init`, `vlapic_destroy`, `hvm_vcpu_initialise`, `hvm_vcpu_destroy`, and `vcpu_create`:
- `vlapic.h` acquires or releases no locks (`spinlock_t esr_lock` was removed in `r44`, commit `1ecc4effa7`).
- `emulation_flags_ok` (`domain.c:774-794`) mandates `X86_EMU_LAPIC` for every HVM and PVH domain, so `has_vlapic(d)` is always true for HVM/PVH domains.
- `vlapic_init` (`vlapic.c:1695-1706`) allocates `regs_page` and maps `vlapic->regs` inside `arch_vcpu_create` (`domain.c:508`) before `vcpu_create` (`domain.c:511`) publishes `d->vcpu[vcpu_id]` to `for_each_vcpu`.
- `vlapic_destroy` (`vlapic.c:1718-1730`) kills `init_sipi.tasklet`, destroys `vlapic->pt`, unmaps `vlapic->regs`, and frees `regs_page` only on `vcpu_create` error teardown (before publication) or during RCU domain destruction (`hvm_vcpu_destroy`, `hvm.c:1705`) after all vCPUs are stopped.
- Checked `vlapic_x2apic_mode` (`vlapic.h:44-45`) invariant (`EXTD` cannot be set while `EN=0`): enforced in `guest_wrmsr_apic_base` (`vlapic.c:1166-1185`) and `lapic_check_hidden` (`vlapic.c:1609-1611`).
- Leads: none.

## e. Reference counts
Checked `vlapic.h:1-141`:
- No `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, or grant reference operations appear in `vlapic.h`. (`regs_page` is allocated with `MEMF_no_owner` in `vlapic_init` and freed once in `vlapic_destroy` in `vlapic.c`.)
- Leads: none.

## f. Error paths leaving state half-updated
Checked `vlapic_get_reg` (`vlapic.h:87-91`), `vlapic_set_reg` (`vlapic.h:93-97`), and all macros (`vlapic.h:17-65`):
- Neither inline function nor any macro has error branches or multi-step state transitions.
- Leads: none.

## g. Hypercall continuations and preemption
Checked `vlapic.h:1-141`:
- No hypercall handlers, loops, or continuations exist in this header.
- Leads: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`
Checked `vlapic.h:1-141` and `r44` `xen/.config` (`CONFIG_DEBUG` is not set):
- No `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic` invocations exist in `vlapic.h`.
- Checked callers of `vlapic_get_reg` and `vlapic_set_reg` for `ASSERT`-only preconditions: bounds and `has_vlapic` checks do not rely solely on `ASSERT`.
- Leads: none.

## i. Uninitialised data copied to a guest
Checked `vlapic.h:1-141`, `vlapic_init` (`vlapic.c:1695-1708`), and `struct vlapic` (`vlapic.h:67-82`):
- `vlapic.h` copies no buffers to guests directly.
- `vlapic_init` zeroes the entire 4096-byte `vlapic->regs` page with `clear_page(vlapic->regs)` (`vlapic.c:1706`) and calls `vlapic_reset(vlapic)` (`vlapic.c:1708`) before guest execution, so `vlapic_get_reg` reads no uninitialised memory.
- `struct vlapic` is embedded in the zero-allocated `struct vcpu`; `hw` (`struct hvm_hw_lapic`, defined in `public/arch-x86/hvm/save.h`) is saved only for dom0.
- Leads: none.

## j. 32-bit compat translation; PV, HVM, and PVH differences; other vCPUs
Checked `vlapic.h:1-141` and `r44` `xen/.config` (`CONFIG_PV32` is not set, `CONFIG_HVM=y`, `CONFIG_PV=y`):
- No 32-bit compat translation exists in `vlapic.h`.
- PV domains (including PV64 stub domains) have `!has_vlapic(d)` and do not enter HVM paths calling `vlapic_get_reg` or `vlapic_set_reg`. Both HVM and PVH domains require `X86_EMU_LAPIC` (`domain.c:774-794`) and share the same `vlapic.h` helpers and macros.
- Cross-vCPU vector updates (`vlapic_set_irq`, `vlapic_test_irq`, `vlapic_test_and_set_irr`, `vlapic_clear_irr`) use atomic bitops via `vlapic.h:56-65`; cross-vCPU register reads (`VLAPIC_ID`, `vlapic_match_logical_addr`, `vlapic_error`) access published vCPUs with valid `vlapic->regs`.
- Leads: none.

## k. XSM
Checked `vlapic.h:1-141` and `r44` `xen/.config` (`CONFIG_XSM` is not set):
- No privileged operations or XSM hooks exist in `vlapic.h`; all helpers operate on a domain's own virtual LAPIC state.
- Leads: none.

## l. Chunk XSA history
Checked `xsa-history.tsv` and `aws:/srv/qubes-lab/repos/xen` git history:
- `xen/arch/x86/include/asm/hvm/vlapic.h` has no direct XSA entries (`-` in `xsa-history.tsv`).
- Checked the three XSAs touching companion `xen/arch/x86/hvm/vlapic.c`:
  - **XSA-108** (`8d0a20587e4e`): OOB read via `vlapic_get_reg(vlapic, offset)` on x2APIC MSR range `0x800..0xbff` reading pages adjacent to `vlapic->regs`. Re-checked all variable-offset callers of `vlapic_get_reg` and `vlapic_set_reg` (`guest_rdmsr_x2apic`, `guest_wrmsr_x2apic`, `vlapic_mmio_read`, `vlapic_mmio_write`, `vlapic_apicv_write`, `vlapic_reg_write`): all constrain offsets within the `vlapic->regs` backing page (`<= 0x3e0` for MMIO/x2APIC, `<= 0xff0` for VMX APIC-write exit qualification `& 0xfff` inside the 4096-byte page).
  - **XSA-462** (`c42d9ec61f6d`): non-recursive `esr_lock` deadlock on illegal LVTERR vector in `vlapic_error()`. In `r44`, `esr_lock` was removed from `struct vlapic` (`vlapic.h`, commit `1ecc4effa7`), and `vlapic_error()` (`vlapic.c:105-135`) uses lockless `test_and_set_bit` on `pending_esr` with an `APIC_VECTOR_VALID(lvterr)` guard.
  - **XSA-45** (`4939f9a6dee4`): `vcpu_reset()` preemption in `vlapic_init_sipi_one()` (`vlapic.c`), outside `vlapic.h`.
- Leads: none.
