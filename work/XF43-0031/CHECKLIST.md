# Bug-Class Checklist — X43-0031 (`xen/arch/x86/x86_64/traps.c:1-398`, tree `r43`)

## a. Sizes, counts, and indices from a guest
- Checked `print_xen_info()` (`traps.c:28-35`): `taint_str[TAINT_STRING_MAX_LEN]` (20 bytes, `xen/include/xen/lib.h:157`) is filled via `print_tainted()` using `snprintf(str, TAINT_STRING_MAX_LEN, ...)` (`xen/common/kernel.c:389,399`); max formatted string length is 16 bytes including NUL; no guest-controlled length or index.
- Checked `read_registers()` (`traps.c:40-50`) and `get_hvm_registers()` (`traps.c:52-83`): `crs[8]` is indexed solely by compile-time constants `0, 2, 3, 4, 5, 6, 7`.
- Checked `_show_registers()` (`traps.c:85-124`): `context_names[context]` is indexed by caller-selected `enum context` (`0..2`), and `crs` is indexed only by constants `0, 2..7`.
- Checked `vcpu_show_registers()` (`traps.c:173-205`): `crs[6 + !kernel]` and `crs[7 - !kernel]` (`lines 198-199`) with `bool kernel` always resolve to indices `6` and `7` within `crs[8]`. `v->domain->vcpu[v->vcpu_id]` (`line 183`) uses the vCPU's own Xen-assigned `vcpu_id`.
- Checked `show_page_walk()` (`traps.c:207-267`): `l{4,3,2,1}_table_offset(addr)` (`xen/arch/x86/include/asm/page.h:207-214`) masks with `L*_PAGETABLE_ENTRIES - 1` (`0x1ff`), keeping all page-table indices strictly within `0..511` of each 4096-byte page. `l{4,3,2,1}e_get_pfn()` masks with `PADDR_MASK & PAGE_MASK` before `>> PAGE_SHIFT` (`asm/page.h:58-65`), discarding NX and upper bits.
- Checked `write_stub_trampoline()` (`traps.c:293-332`) and `subarch_percpu_traps_init()` (`traps.c:339-388`): emits 28 bytes (or 32 bytes with 4-byte `endbr64`), rounded to 32 bytes (`line 331`); two calls total `offset == 64 <= STUB_BUF_SIZE / 2` (`STUB_BUF_SIZE >= 128`, `asm/config.h:75-76`). `stub_va` starts aligned to `STUB_BUF_SIZE` within a page, so `stub_va += offset` (`line 364`) stays in the same page. Both `stub_va` (`alloc_stub_page`, `smpboot.c:674`) and `lstar_enter`/`cstar_enter` lie inside the 1 GiB `XEN_VIRT_START..XEN_VIRT_END` range, so `int32_t` jump displacement (`line 327`) cannot truncate.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked `show_page_walk()` (`traps.c:207-267`): `l{4,3,2,1}_table_offset(addr)` (`lines 220,232,246,260`) uses a bitwise AND mask (`& 511`) rather than a range branch, so speculation cannot index outside the mapped 4 KiB page table. For `get_gpfn_from_mfn(mfn)` (`lines 224,236,250,264`), `__mfn_valid()` (`xen/common/pdx.c:32-44`) bounds `mfn >= max_page` and `mfn & pfn_hole_mask` with `evaluate_nospec(invalid)` (`pdx.c:40`) before testing `pdx_group_valid`.
- Checked `_show_registers()` (`traps.c:101`): `context_names[context]` uses an internal enum, not a guest value.
- Checked all other functions in `traps.c:1-398`: no guest-controlled array indices.
- Leads produced: none.

## c. Guest memory double fetches, unchecked guest handles, and copy helpers
- Checked the whole file (`traps.c:1-398`): no `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls appear in this chunk.
- Checked `_show_registers()` (`traps.c:99-100`) and `show_registers()` (`traps.c:145`): `vcpu_info(v, evtchn_upcall_mask)` and `arch_get_cr2(v)` each perform a single read from `v->vcpu_info_area.map` solely for console formatting.
- Checked `show_page_walk()` (`traps.c:219-266`): reads `l4e`, `l3e`, `l2e`, and `l1e` with plain dereferences (`l4t[...]`, `l3t[...]`, `l2t[...]`, `l1t[...]`) rather than `l*e_read_atomic()`, and walks across page-table levels without holding a page reference or blocking concurrent page-table retyping by another vCPU.
- Leads produced: `X43-0031-01`.

## d. Locking, RCU, vCPU/domain teardown races, and use after free
- Checked `show_page_walk()` (`traps.c:207-267`): reached with IRQs enabled from `pv_inject_event()` (`arch/x86/pv/traps.c:93`, via `do_page_fault` `arch/x86/traps.c:1610-1611`) and `create_bounce_frame` fixup (`x86_64/entry.S:510,626`), with no lock held and no `local_irq_save()` around the walk (unlike `spurious_page_fault()` at `arch/x86/traps.c:1527-1533`). Between reading `l4e`/`l3e`/`l2e` and mapping/reading `l3t`/`l2t`/`l1t`, `show_page_walk()` runs `printk()`, releasing IRQs after each line; a concurrent vCPU of the same PV64 domain can unlink the next-level page-table page, trigger the `FLUSH_TLB | FLUSH_NO_ASSIST` IPI (`arch/x86/mm.c:3065-3069`, serviced immediately because IRQs are enabled), retype the page to `PGT_writable_page`, and write a forged present non-PSE entry pointing to an `mfn_valid` unmapped directmap hole.
- Checked `show_registers()` (`traps.c:126-171`) and `get_hvm_registers()` (`traps.c:52-83`): called from `show_execution_state()` under `console_lock_recursive_irqsave()` (`arch/x86/traps.c:649`); on VMX, `vmx_get_segment_register()` uses `vmx_vmcs_try_enter(v)` (`vmx.c:1237-1246`) and `vmx_get_reg(v, MSR_SHADOW_GS_BASE)` avoids VMCS acquisition (`vmx.c:2671-2675`).
- Checked `vcpu_show_registers()` (`traps.c:173-205`): only caller `vcpu_show_execution_state()` (`arch/x86/traps.c:677-697`) pauses `v`, enters its VMCS on VMX before disabling IRQs, and holds `console_lock_recursive_irqsave()`.
- Checked `_show_registers()` (`traps.c:99-100`) and `show_registers()` (`traps.c:145`): `v->vcpu_info_area.map` is set at vCPU creation via `vcpu_info_reset()` (`common/domain.c:126-134,263`) and only unmapped while `v` or `d` is paused during teardown (`common/domain.c:1663-1687`).
- Checked `read_registers()` (`traps.c:49`) -> `read_gs_shadow()` (`asm/msr.h:214-228`): `swapgs; __rdgsbase(); swapgs` runs under IRQ-off in `show_registers()`; Xen does not use `%gs` in hypervisor mode, and a nested NMI preserves `swapgs` parity.
- Leads produced: `X43-0031-01`.

## e. Reference counts and mapping leaks
- Checked `show_page_walk()` (`traps.c:219-261`): `map_domain_page()` and `unmap_domain_page()` are paired at every level (`219/221`, `231/233`, `245/247`, `259/261`), with no unmap leak on early returns. However, no `get_page()` or `get_page_type()` reference is acquired on the next-level page-table MFN before mapping it.
- Checked `subarch_percpu_traps_init()` (`traps.c:353,383`): `map_domain_page()` is always paired with `unmap_domain_page()` with no intervening early return.
- Checked all other functions in `traps.c:1-398`: no page, domain, or grant references acquired or released.
- Leads produced: `X43-0031-01`.

## f. Error paths leaving state half-updated
- Checked all diagnostic functions (`traps.c:28-291`): operate exclusively on local stack copies (`taint_str`, `fault_regs`, `fault_crs`, `aux_regs`, `crs`) and read-only lookups; no persistent Xen or domain state is mutated.
- Checked `write_stub_trampoline()` (`traps.c:293-332`) and `subarch_percpu_traps_init()` (`traps.c:339-388`): early return on `!IS_ENABLED(CONFIG_PV)` (`line 350`) precedes all writes; no error return paths exist after writing MSRs or stub bytes.
- Leads produced: none.

## g. Hypercall continuations, preemption, and unbounded work
- Checked `traps.c:1-398`: contains no hypercall handlers, no continuations, and no loops (`show_page_walk` executes a fixed maximum of 4 levels).
- Checked repeated console-logging reachability: `show_registers()` is guest-reachable via `__domain_crash()` (`common/domain.c:1060-1076`), which skips printing if `d->is_shutting_down` and immediately triggers `domain_shutdown(d, SHUTDOWN_crash)`. `show_page_walk()` is guest-reachable via `pv_inject_event()` when `null_trap_bounce(curr, tb)` (`pv/traps.c:86-94`, followed immediately by `create_bounce_frame_bad_bounce_ip` -> `asm_domain_crash_synchronous` at `entry.S:597-599`) or via `domain_crash_page_fault_*` (`entry.S:626`, immediately followed by `asm_domain_crash_synchronous` at `entry.S:644`).
- Leads produced: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked `do_double_fault()` (`traps.c:290`): calls `panic("DOUBLE FAULT -- system shutdown\n")`, reachable only via DPL=0 `#DF` IST gate `entry_DF` (`arch/x86/traps.c:2135`).
- Checked `subarch_percpu_traps_init()` (`traps.c:347,381`): `BUILD_BUG_ON` is compile-time; `ASSERT(offset <= STUB_BUF_SIZE / 2)` (`line 381`) checks a boot/init-time constant (`64 <= STUB_BUF_SIZE / 2` where `STUB_BUF_SIZE >= 128`).
- Checked `show_registers()` (`traps.c:133,142,158`): calls `guest_mode(regs)` (`asm/regs.h:7-17`) whose `ASSERT`s are stripped in release builds (`# CONFIG_DEBUG is not set`) and hold for all stack frames.
- Checked `show_page_walk()` (`traps.c:232,246,260`): dereferencing a forged unmapped directmap address from `map_domain_page(_mfn(mfn))` under release builds (`NDEBUG`, `domain_page.c:71-74`) triggers an unhandled Xen ring-0 `#PF` with no exception-table fixup, entering `do_page_fault()` `fatal:` (`arch/x86/traps.c:1661-1667`) and calling `panic("FATAL PAGE FAULT")`.
- Leads produced: `X43-0031-01`.

## i. Uninitialised data copied to a guest
- Checked all 10 functions (`traps.c:1-398`): none copy data to guest memory or return data to a guest. `crs[1]` / `fault_crs[1]` is left uninitialised in `read_registers()`, `get_hvm_registers()`, `show_registers()`, `vcpu_show_registers()`, and `do_double_fault()`, and is never read by `_show_registers()` (`lines 115-119`).
- Leads produced: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- Checked Qubes `r43` build config (`xen/.config`): `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `# CONFIG_PV32 is not set`.
- Checked `show_registers()` (`traps.c:133-152`) and `vcpu_show_registers()` (`traps.c:180-202`): properly dispatch between HVM/PVH (`is_hvm_vcpu(v)` -> `get_hvm_registers()`), PV (`read_registers()` + `arch_get_cr2()` or `v->arch.pv.*`), and hypervisor contexts.
- Checked `subarch_percpu_traps_init()` (`traps.c:366-379`): configures `MSR_CSTAR` (`cstar_enter`) and `MSR_IA32_SYSENTER_*` (`sysenter_entry`) for 64-bit PV domains running 32-bit compatibility-mode userspace even with `CONFIG_PV32` disabled; `XEN_SYSCALL_MASK` (`asm/processor.h:62-64`) clears `AC|VM|RF|NT|DF|IF|TF`.
- Checked other-vCPU interaction in `show_page_walk()` (`traps.c:207-267`): another vCPU of the same PV64 domain can concurrently modify and retype page-table pages while vCPU 0 walks `CR3` with IRQs enabled.
- Leads produced: `X43-0031-01`.

## k. XSM checks for stub domains and driver domains
- Checked `traps.c:1-398`: no hypercalls, domctls, sysctls, or privileged operations with XSM hooks exist in this chunk (`CONFIG_XSM` is disabled under Qubes defaults).
- Leads produced: none.

## l. Chunk XSA history (`xsa-history.tsv`)
- Checked `XSA-254` (`f9eb74789af7`, partial `cpu_user_regs` frame removal): `_show_registers()` (`traps.c:105-116`) unconditionally prints full GPRs (`rax..r15`) matching full register saves in `entry.S`; no partial-frame omission remains in this chunk.
- Checked `XSA-293` (`eccc170053e4` / `b2dd00574a4f`, PV `%cr4.fsgsbase` handling): `read_registers()` (`traps.c:47-49`) uses `read_fs_base()`, `read_gs_base()`, and `read_gs_shadow()` (`asm/msr.h:190-228`), all of which gate `rdfsbase`/`rdgsbase`/`swapgs` on `read_cr4() & X86_CR4_FSGSBASE` rather than `cpu_has_fsgsbase`.
- Checked `XSA-294` (`329b00e4d49f`, `_toggle_guest_pt()` TLB flush with PCID/shadow mode): `toggle_guest_pt` was moved out of `x86_64/traps.c` to `pv/domain.c` in this tree, and `CONFIG_SHADOW_PAGING` is disabled in Qubes `r43`.
- Leads produced: none.
