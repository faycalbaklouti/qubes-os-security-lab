# Bug-Class Checklist — X44-0014

Chunk: `X44-0014` (`r44`, class `G`, 1,429 lines, 57 functions)
Files: `xen/arch/x86/x86_64/entry.S:1-1335`, `xen/arch/x86/x86_64/physdev.c:1-94`

## Scope and Reachability Verification

`scope.tsv` lists both files as class `G` with the generic G01 reachability note. Checking against the code under Qubes OS defaults (HVM/PVH AppVMs, PV64 Linux stubdomains, `CONFIG_PV=y`, `CONFIG_PV32=n`, `CONFIG_COMPAT=y`, `CONFIG_HVM=y`, `CONFIG_XEN_SHSTK=y`, `CONFIG_XEN_IBT=y`, `CONFIG_XSM=n`, `CONFIG_KEXEC=n`):
- `xen/arch/x86/x86_64/entry.S`: PV64 guest entries and exits (`lstar_enter`, `cstar_enter`, `sysenter_entry`, `entry_int80`, `switch_to_kernel`, `test_all_events`, `test_guest_events`, `process_softirqs`, `process_mce`, `process_nmi`, `process_trap`, `nmi_exit_to_guest`, `restore_all_guest`, `iret_exit_to_guest`, `iret_to_guest`, `create_bounce_frame`, `domain_crash_page_fault_*`, `dom_crash_sync_extable`, `continue_pv_domain`, `ret_from_intr`, `handle_exception*`, `entry_*`, `handle_ist_exception`, `common_interrupt`) are directly reachable by PV64 stubdomains (and opt-in PV guests); HVM/PVH guests use VMX/SVM entry/exit paths, though external interrupts and IST NMIs/#MCs interrupting Xen while servicing HVM/PVH guests still pass through `common_interrupt`, `handle_ist_exception`, and `restore_all_xen`. Two symbols are unreachable by any guest: `early_page_fault` (`.init.text` BSP boot-only handler replaced in `traps_init()` before any domain runs) and `trap_nop` (installed only on dead offlined CPUs in `play_dead()` or disabled `CONFIG_KEXEC`).
- `xen/arch/x86/x86_64/physdev.c`: compiles `compat_physdev_op()` by `#include "../physdev.c"` (the function itself is accounted in `xen/arch/x86/physdev.c`; `x86_64/physdev.c` has 0 standalone functions in `chunks/X44-0014.tsv`). Even with `CONFIG_PV32=n`, `compat_physdev_op()` is still compiled and reachable by 32-bit compatibility-mode HVM/PVH guests via `hvm_physdev_op()` (`xen/arch/x86/hvm/hypercall.c:102`) for `PHYSDEVOP_map_pirq`, `PHYSDEVOP_unmap_pirq`, and (when `has_pirq(currd)`) `PHYSDEVOP_eoi`, `PHYSDEVOP_irq_status_query`, and `PHYSDEVOP_get_free_pirq`.

## Bug-Class Review

### a. Sizes, counts, and indices from a guest
- Checked `entry.S`:
  - `create_bounce_frame` (`entry.S:554-564`): checked the 16-byte stack alignment (`andq $~0xf, %rsi`) and Xen virtual range check (`HYPERVISOR_VIRT_START+1` .. `HYPERVISOR_VIRT_END+8*8`) with `sbb`/`adc`/`jg`. Verified edge cases (`0x0`, `0x10`, `0x30`, `HYPERVISOR_VIRT_START`, `HYPERVISOR_VIRT_START+0x10`, `HYPERVISOR_VIRT_END`, `HYPERVISOR_VIRT_END+0x38`, `HYPERVISOR_VIRT_END+0x40`, `0xfffffffffffffff0`). Low-address wraparound (`0x0`..`0x30` subtracting 56/64 bytes) lands in PML4 slot 511 (`0xffffff8000000000`–`0xffffffffffffffff`), which is guest-defined space in PV64 (`config.h:108`), not hypervisor space.
  - `restore_all_guest` (`entry.S:200-216`): checked the XPTI L4 page-table copy. `%r9` holds `VCPU_cr3(%rbx)` and `%rsi` is computed as `DIRECTMAP_VIRT_START + (%r9 & PADDR_MASK & PAGE_MASK)` without checking whether the L4 MFN lies within the 5 TB PV directmap (`PML4:262-271`, `HYPERVISOR_VIRT_END`). Above 5 TB (or 3.5 TB under `CONFIG_BIGMEM`), `%rsi` overflows past `HYPERVISOR_VIRT_END` into guest-controlled virtual space (`PML4:272+`). -> **LEAD X44-0014-03** (unpatched XSA-516 in r44).
  - `restore_all_guest` (`entry.S:239-243`): checked canonical RIP test before `sysret` (`sarq $47, %rcx; incl %ecx; cmpl $1, %ecx; ja`), matching 48-bit canonical addresses (5-level paging / LA57 is not used by Xen).
  - `test_guest_events` (`entry.S:88-91`): checked 16-bit load of `(evtchn_upcall_mask << 8) | evtchn_upcall_pending` followed by `decl %eax; cmpl $0xfe, %eax; ja`. Fires iff `mask == 0` and `pending != 0` across all 65,536 values without signedness/wrap error.
  - `handle_exception_saved` (`entry.S:882-933`) and `handle_ist_exception` (`entry.S:1199-1225`): vector is zero-extended from byte (`movzbl`) and matched via fixed compares or 32-bit `bt %eax, %edx` (since `bt` uses `%eax & 31` only for vectors 0..31? Wait: verified all callers of `handle_exception` set `entry_vector` to hardware vectors `< 0x20` — except `entry_int80` sets `0x80` which converts to `X86_EXC_GP` (13) in `int80_slow_path`; vectors >= 0x20 go to `common_interrupt`, never `handle_exception`).
- Checked `x86_64/physdev.c:1-94`: verified `CHECK_*` compile-time layout assertions and compat typedef/macro overrides for `physdev_apic`, `physdev_pirq_eoi_gmfn`, `physdev_set_iobitmap`, and `physdev_map_pirq_t`.
- Leads produced: **X44-0014-03**.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked `entry.S`:
  - `create_bounce_frame` (`entry.S:566`): uses `guest_access_mask_ptr %rsi, %rax, %rcx` (`CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`) before writing to the guest stack.
  - `handle_exception_saved` (`entry.S:883-887`) and `handle_ist_exception` (`entry.S:1201-1205`): `CONFIG_PERF_COUNTERS` array indexing is disabled in Qubes builds (`# CONFIG_PERF_COUNTERS is not set`), and exception dispatch uses a static compare/branch chain (`DISPATCH`) rather than an indirect table jump.
  - `restore_all_guest` (`entry.S:184`): under `X86_FEATURE_XEN_FRED`, jumps to `eretu_exit_to_guest`, bypassing `SPEC_CTRL_EXIT_TO_PV` (`MSR_SPEC_CTRL` / `DIV`) and `SPEC_CTRL_COND_VERW` (and paired with `entry-fred.S` bypassing `SPEC_CTRL_ENTRY_FROM_PV`). -> **LEAD X44-0014-02**.
- Checked `x86_64/physdev.c`: no array indexing in this wrapper file.
- Leads produced: **X44-0014-02**.

### c. Guest memory double fetch / unchecked guest handles / `copy_*_guest`
- Checked `entry.S`:
  - `test_guest_events` (`entry.S:88`): reads `evtchn_upcall_pending` and `evtchn_upcall_mask` in a single 16-bit `movzwl` from Xen's mapping of shared `vcpu_info`.
  - `create_bounce_frame` (`entry.S:579-587`): reads `VCPUINFO_upcall_mask` once onto Xen's stack (`pushq`), updates the byte with `orb`, then pops the saved value to form both `CS/saved_upcall_mask` and `RFLAGS.IF` (no double fetch). Guest stack writes (`entry.S:568-612`) are range-checked (`555-564`), speculatively masked (`566`), bracketed by `stac`/`clac`, and covered by `_ASM_EXTABLE` fixups (`domain_crash_page_fault_*`).
- Checked `x86_64/physdev.c:80-81`: redefines `guest_handle_okay` to `compat_handle_okay` before `#include "../physdev.c"`. All `copy_from_guest`/`__copy_to_guest` calls on `arg` in `../physdev.c` operate on the compat structs mapped by lines 16–77.
- Leads produced: none.

### d. Locking, RCU, races with vCPU or domain teardown, use after free
- Checked `entry.S`:
  - `test_all_events` (`entry.S:68`): disables interrupts (`cli`) before inspecting `irq_stat.softirq_pending`, `TRAPBOUNCE_flags`, `VCPU_mce_pending`, `VCPU_nmi_pending`, and `VCPUINFO_upcall_pending`, avoiding missed wakeup races; re-enables interrupts (`sti`) before calling `do_softirq`, `create_bounce_frame`, or trapbounce helpers.
  - `nmi_exit_to_guest` (`entry.S:159-176`): avoids calling `do_softirq()` (which could schedule out of NMI context) and instead sends `EVENT_CHECK_VECTOR` self-IPI if softirqs are pending.
  - `common_interrupt`, `handle_exception`, `handle_ist_exception`: save and restore per-CPU `xen_cr3` / `use_pv_cr3` across nested interrupts/exceptions/ISTs, clearing the restore registers when interrupting Ring 3 (`testb $3, UREGS_cs(%rsp)`).
  - `restore_all_guest` (`entry.S:197-220`): runs with interrupts disabled (`ASSERT_INTERRUPTS_DISABLED`); updates `root_pgt_changed`, `xen_cr3`, `use_pv_cr3`, and `%cr3` atomically with respect to maskable IRQs, and IST handlers (`handle_ist_exception`, `restore_all_xen`) preserve/reapply `pv_cr3` if an NMI/#MC lands after `use_pv_cr3 = 1`.
- Checked `x86_64/physdev.c`: contains no locking code itself (delegated to `../physdev.c`).
- Leads produced: none.

### e. Reference counts and error-path leaks/underflows
- Checked `entry.S`: no page, domain, or grant reference-count manipulations directly in assembly; `toggle_guest_mode()` and C exception/hypercall handlers manage their own references.
- Checked `x86_64/physdev.c`: macro/type wrapper only; no direct refcount operations.
- Leads produced: none.

### f. Error paths leaving state half-updated
- Checked `entry.S`:
  - `create_bounce_frame` (`entry.S:553, 561-564, 628-631, 642-675`): if a guest stack write faults after `andb $0xfc, UREGS_cs+8(%rsp)` (line 553), `domain_crash_page_fault_*` runs `clac`, logs `show_page_walk`, and `dom_crash_sync_extable` resets `%rsp` to `guest_cpu_user_regs` and restores `UREGS_cs` RPL=3 (`orb $3, UREGS_cs(%rsp)`) before calling `asm_domain_crash_synchronous` (noreturn). On `bad_sp` (`561`) or `bad_bounce_ip` (`628`), `asm_domain_crash_synchronous` clears AC and never returns.
  - `exception_with_ints_disabled` (`entry.S:962-995`): on an `iret_to_guest` fault, updates both regular stack RIP and CET shadow stack return IP (`wrssq %rax, 1*8(%rdi)`), aligns the frame, copies `ec/ev`, and restores `xen_cr3`/`use_pv_cr3` before returning via `restore_all_xen`.
  - `restore_all_guest` (`entry.S:184`) under FRED: jumps directly to `eretu_exit_to_guest`, leaving `RFLAGS.IF=0` (from `entry_from_pv()` `SYSENTER` at `traps.c:2458`) unsanitized on exit to Ring-3 PV64 guest. -> **LEAD X44-0014-01**.
- Checked `x86_64/physdev.c`: no error paths in wrapper.
- Leads produced: **X44-0014-01**.

### g. Hypercall continuations and preemption
- Checked `entry.S`:
  - `lstar_enter` (`entry.S:328-330`): invokes `pv_hypercall`, then jumps to `test_all_events` which checks `irq_stat.softirq_pending` before returning to guest or looping on guest events.
  - `test_all_events` / `test_guest_events` (`entry.S:66-147`): every bounce loops back through `test_all_events` (checking host softirqs first) so a guest cannot spin indefinitely in Xen without preemption.
- Checked `x86_64/physdev.c`: `compat_physdev_op` does not create hypercall continuations.
- Leads produced: none.

### h. `ASSERT()`-only checks, `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()` reachable by a guest
- Checked `entry.S`:
  - `ASSERT_CONTEXT_IS_XEN` (`entry.S:16-23`), `ASSERT_NOT_IN_ATOMIC` (`entry.S:67`), `ASSERT_INTERRUPTS_DISABLED` (`entry.S:182`), `ASSERT_INTERRUPTS_ENABLED` (`entry.S:541`): compiled out in release builds (`#ifndef NDEBUG`). None substitutes for a security check in release builds, except `restore_all_guest` under FRED does not force `EFLAGS.IF=1` so a FRED `SYSENTER` guest hits `ASSERT(regs->eflags & X86_EFLAGS_IF)` in debug builds (`pv/emul-priv-op.c:1382`) and runs with interrupts disabled in release builds (**LEAD X44-0014-01**).
  - `entry_int80` (`entry.S:464-468`): calls `check_for_unexpected_msi(0x80)` (`BUG_ON(apic_isr_read(0x80))`) only when `untrusted_msi` is true (i.e. hardware/IOMMU without interrupt remapping where an untrusted PCI device can forge MSI vector `0x80`).
  - `create_bounce_frame` (`entry.S:563, 630, 675`): calls `asm_domain_crash_synchronous` on bad guest stack/IP/fault, which crashes only the offending PV domain (expected behavior).
  - `FATAL_exception_with_ints_disabled` (`entry.S:999-1002`): panics host if an IDT exception arrives from Ring 3 with `EFLAGS.IF == 0`; unreachable in IDT mode because `restore_all_guest` (`236`) and `iret_exit_to_guest` (`269`) unconditionally set `X86_EFLAGS_IF`.
- Checked `x86_64/physdev.c`: no `ASSERT`/`BUG` calls directly.
- Leads produced: **X44-0014-01**.

### i. Uninitialized data or unintended metadata copied to a guest
- Checked `entry.S`:
  - `create_bounce_frame` (`entry.S:573-576`): copies 64-bit `UREGS_ss+8(%rsp)` onto the PV64 guest stack (`movq UREGS_ss+8(%rsp), %rax; STORE_GUEST_STACK(rax,6)`). Under IDT delivery, the upper 48 bits are always zero. Under FRED delivery, hardware stores FRED event metadata (`sti`, `swint`, `nmi`, `vector`, `type`, `enclave`, `l`, `nested`, `insnlen`) in bits 16–63 of `regs->ssx`, which is pushed verbatim onto the PV guest's stack for hardware exceptions and external interrupts. (Only the guest's own event metadata is exposed, no cross-domain leak; recorded as **LEAD X44-0014-04** for completeness.)
  - `create_bounce_frame` (`entry.S:579-587`): `pushq VCPUINFO_upcall_mask(%rax)` reads 8 bytes from guest-shared `vcpu_info` (starting at `evtchn_upcall_mask`), shifts left by 32 (`shlq $32, %rax` — placing `evtchn_upcall_mask` in bits 32–39 and `evtchn_pending_sel` low bytes in bits 40–63, all from the guest's own `vcpu_info`), and writes `CS` into bits 0–15 with bits 16–31 zeroed. No Xen memory is leaked.
  - `create_bounce_frame` (`entry.S:591-606`): `movl` zero-extends 32-bit `eflags` and `error_code` to 64 bits before `STORE_GUEST_STACK`.
  - `RESTORE_ALL` (`entry.S:229`): restores all 15 GPRs from the guest's own frame; `SAVE_ALL` zeroes all GPRs on entry to prevent guest-controlled speculation values.
- Checked `x86_64/physdev.c`: `CHECK_*` verifies identical struct layouts; `physdev_map_pirq_compat_t` has no 4-byte inter-field padding gap before `table_base`.
- Leads produced: **X44-0014-04**.

### j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs' state
- Checked `entry.S`:
  - `CONFIG_PV32` is disabled in Qubes (`# CONFIG_PV32 is not set`), so all `compat_*` branches in `entry.S` (`170-174`, `368-372`, `435-438`, `482-490`, `507-510`, `664-670`, `705-709`, `837-876`, `941-945`) are compiled out.
  - PV64 vs FRED differences: `switch_to_kernel` (`entry.S:37-39`) checks `VGCF_syscall_disables_events` even on `cstar_enter` (32-bit compat `SYSCALL` inside a PV64 guest), whereas FRED `entry_from_pv()` (`traps.c:2432`) uses `CALLBACKTYPE_syscall32` (`syscall32_disables_events`). Likewise, `entry_int80` (`entry.S:479-513`) in IDT mode does not check `TI_GET_DPL(trap_ctxt[0x80])` (allowing Ring-3 `INT $0x80` regardless of guest DPL), whereas FRED `entry_from_pv()` (`traps.c:2343`) calls `permit_softint()`. Both are intra-guest PV64 ABI differences with no Xen boundary impact.
  - Major PV64 IDT vs FRED gap: `restore_all_guest` (`entry.S:184`) unconditionally jumps to `eretu_exit_to_guest` under `X86_FEATURE_XEN_FRED`, diverging from IDT exit by skipping EFLAGS sanitization (**LEAD X44-0014-01**) and all PV exit speculation mitigations / XPTI switching (**LEAD X44-0014-02**).
- Checked `x86_64/physdev.c`:
  - Verified all struct mappings and `CHECK_*` assertions against `xen/arch/x86/physdev.c` and `xen/include/public/physdev.h`. `physdev_dbgp_op` is not in `CHECK_*` but has identical 6-byte layout on 32-bit and 64-bit (`uint8_t op; uint8_t bus; struct { uint16_t seg; uint8_t bus; uint8_t devfn; }`), and is hardware-domain-only (`hvm_physdev_op` checks `is_hardware_domain(currd)`). `physdev_map_pirq_compat_t` properly removes the 4-byte 64-bit alignment pad before `uint64_t table_base`.
- Leads produced: **X44-0014-01**, **X44-0014-02**.

### k. XSM checks
- Checked `entry.S`: low-level entry/exit assembly contains no XSM hooks; privileged operations are gated inside the C hypercall/emulation handlers (`pv_hypercall`, `do_general_protection`, etc.). `lstar_enter` (`entry.S:325`) checks `TF_kernel_mode` before invoking `pv_hypercall` so guest user space cannot invoke hypercalls directly.
- Checked `x86_64/physdev.c`: wrapper inherits all XSM checks in `xen/arch/x86/physdev.c` (`xsm_map_domain_pirq`, `xsm_unmap_domain_pirq`, etc.) and `hvm_physdev_op` command filtering (`xen/arch/x86/hvm/hypercall.c:72-97`).
- Leads produced: none.

### l. Chunk's own XSA history (`entry.S`: 21 XSAs)
Checked every XSA listed in `xsa-history.tsv` for `xen/arch/x86/x86_64/entry.S`:
- **XSA-7** (`6b091fa4457c`, non-canonical RIP on `sysret`): intact at `entry.S:239-243`; FRED uses `eretu` instead of `sysret`, and `handle_eretu_event()` handles `#GP` on non-canonical RIP.
- **XSA-8** (`c7c2c6225625`, `create_bounce_frame` stack/fault handling): intact (`entry.S:554-564`, `642-675`).
- **XSA-44** (`fdac9515607b`, `EFLAGS.NT` in `sysenter_entry`): intact at `entry.S:414-420`; FRED `eretu` handles `NT` cleanly in Ring 3 and `create_bounce_frame` clears `NT` at line `622`.
- **XSA-77 / XSA-97** (`070493dfd278`): preemption/hypercall context intact.
- **XSA-183** (`9f1441487aa2`, SMAP `stac`/`clac` in bounce frame): intact at `entry.S:574, 612, 655, 659` and `asm_domain_crash_synchronous` (`traps.c:2248`).
- **XSA-202** (`0e47f92b0725`, force `EFLAGS.IF=1` and clear `IOPL`/`VM` when exiting to PV guests): intact in IDT `restore_all_guest` (`entry.S:235-236, 268-269`), **regressed in FRED mode** because `entry.S:184` jumps to `eretu_exit_to_guest` ahead of the EFLAGS sanitization, allowing FRED `SYSENTER` (`traps.c:2458`) to return to a Ring-3 PV64 guest with `EFLAGS.IF=0` -> **LEAD X44-0014-01**.
- **XSA-215** (`eb9a3bfd8759`, PV failsafe/iret/segment fixup): intact.
- **XSA-254 / XSA-407 / XSA-429 / XSA-446 / XSA-452 / XSA-455 / XSA-456 / XSA-469** (speculation mitigations — XPTI, `IBPB`, `RSB`, `SPEC_CTRL`, `VERW`, `BHB`, return thunks): intact on IDT paths, **completely bypassed under FRED** because `entry.S:184` jumps past `SPEC_CTRL_EXIT_TO_PV`, XPTI `pv_cr3` switching, and `SPEC_CTRL_COND_VERW` (paired with `entry-fred.S` lacking `SPEC_CTRL_ENTRY_FROM_PV` / `SPEC_CTRL_ENTRY_FROM_INTR_IST` / `SPEC_CTRL_EXIT_TO_XEN`) -> **LEAD X44-0014-02**.
- **XSA-259** (`5a5c368faf45`, `int80_slow_path` XPTI `%r14`/`%r15` setup): intact at `entry.S:529-530` (`%r15` remains 0 from `SAVE_ALL`).
- **XSA-260** (`5d37af364dc1`, IST stack for `#DB`): intact at `entry.S:1034-1039` and `1136-1194`.
- **XSA-339** (`910093d54fc7`, clear `TRAPBOUNCE_eip`/`flags` to avoid double exception injection): intact at `entry.S:635-637`.
- **XSA-348** (`8e186f98ce0e`, indirect-call `continue_pv_domain` stack/SHSTK drop): intact at `entry.S:686-696`.
- **XSA-516** (`288fb615858e`, XPTI directmap overflow past 5 TB in `restore_all_guest`): **MISSING in r44 (and r43)** — `entry.S:200-209` still computes `%rsi = DIRECTMAP_VIRT_START + (%r9 & PADDR_MASK & PAGE_MASK)` instead of using `PV_EFF_ROOT_PT(v)` -> **LEAD X44-0014-03**.
- Leads produced: **X44-0014-01**, **X44-0014-02**, **X44-0014-03**.
