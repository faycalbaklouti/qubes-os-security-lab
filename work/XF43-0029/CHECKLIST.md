# Bug-Class Checklist — X43-0029 (`xen/arch/x86/traps.c:1-1405`, tree `r43`)

Scope note check (`scope.tsv`): `scope.tsv` describes `xen/arch/x86/traps.c` as `G` ("PV exception, privileged-op, descriptor and callback handling; the stub domains of HVM qubes are PV64"). That note is incomplete because HVM and PVH qubes also reach this chunk directly via `guest_rdmsr_xen` (`traps.c:987`), `guest_wrmsr_xen` (`traps.c:1003`), `cpuid_hypervisor_leaves` (`traps.c:1059`), and `hvm_triple_fault` -> `vcpu_show_execution_state` (`traps.c:658`) -> `show_execution_state` (`traps.c:646`), as well as indirectly via Xen-mode emulation-stub faults into `do_trap`, `do_invalid_op`, `do_int3`, `do_general_protection`, `extable_fixup`, and `fixup_exception_return`.

## (a) Sizes, counts, and indices from a guest
- Checked `show_code` (`traps.c:128-194`): fixed local arrays `insns_before[8]` and `insns_after[16]`; `guest_mode(regs)` returns at line 133-134; `missing_before <= 8` and `missing_after <= 16` cannot underflow `ARRAY_SIZE(insns_after) - missing_after`.
- Checked `compat_show_guest_stack` (`traps.c:196-259`, gated by `is_pv_32bit_vcpu(v)` which is constant false with `# CONFIG_PV32 is not set`) and `show_guest_stack` (`traps.c:261-332`): `regs->rsp` validated with `access_ok(stack, sizeof(*stack))` at line 281; boundary test `(((long)stack - 1) ^ ((long)(stack + 1) - 1)) & mask` at line 309 stops before crossing any `STACK_SIZE` (32 KiB) or `PAGE_SIZE` (4 KiB) boundary, including unaligned addresses near `1UL<<47` and wraparound at `0xfffffffffffffff8..0xffffffffffffffff`; iteration count bounded by `debug_stack_lines * stack_words_per_line` (default 80).
- Checked `show_hvm_stack` (`traps.c:334-397`, gated by `v != current && is_hvm_vcpu(v)` in `vcpu_show_execution_state`): `bytes` is 2/4/8, `words_per_line` is 4/8/16, page-straddle and page-wrap checks at lines 373 and 389 keep all reads within one 4 KiB page.
- Checked `get_stack_trace_bottom` (`420-435`), `get_shstk_bottom` (`437-447`), `get_stack_dump_bottom` (`449-462`), `_show_trace` (`471-482`, `487-527`), `show_trace` (`531-578`), `show_stack` (`580-605`), `show_stack_overflow` (`607-644`): operate only on Xen ring-0 SP/SSP after `guest_mode(regs)` filtering; `get_stack_page()` extracts bits 12..14 (`0..7`).
- Checked `vector_name` (`traps.c:749-763`): unsigned `vec` checked with `vec < ARRAY_SIZE(names) && names[vec][0]` at line 762; all strings fit in 4 bytes with NUL.
- Checked `do_trap` (`traps.c:963-985`): `x86_64/entry.S:888-891` restricts `trapnr` to 8 vectors `< 32` before `1u << trapnr` at line 975.
- Checked `guest_rdmsr_xen` (`traps.c:987-1001`) and `guest_wrmsr_xen` (`traps.c:1003-1057`): unsigned 32-bit `idx - base` matches only `case 0` (`idx == base`); `gmfn = val >> PAGE_SHIFT` uses 64-bit `unsigned long` shift; `page_index = val & (PAGE_SIZE - 1)` rejects `> 0` at line 1019.
- Checked `cpuid_hypervisor_leaves` (`traps.c:1059-1190`): unsigned 32-bit `idx = leaf - base`; `limit` clamped to `[2, XEN_CPUID_MAX_NUM_LEAVES]` (5) at lines 1068-1073; `idx > limit` returns at line 1075.
- Checked `do_general_protection` (`traps.c:1261-1333`): `uint8_t vector = regs->error_code >> 3` at line 1298 constrains `vector` to `0..255`, matching `trap_ctxt[256]`.
- Checked `handle_gdt_ldt_mapping_fault` (`traps.c:1377-1405`) and `handle_ldt_mapping_fault` (`traps.c:1336-1375`): `fixup_page_fault` (`traps.c:1555`) guarantees `offset < 512 MiB`, so `vcpu_area = offset >> 17` (`0..4095`) does not truncate `unsigned int`; `offset &= 0xffff` bounds sub-area offset to `0..65535`; `pv_map_ldt_shadow_page` (`pv/mm.c:66`) checks `(offset >> 3) >= curr->arch.pv.ldt_ents`.
- Leads produced: none.

## (b) Guest-controlled array indices without speculative hardening
- Checked `do_general_protection` (`traps.c:1299`): `v->arch.pv.trap_ctxt[vector]` uses a `uint8_t` (`0..255`) indexing a 256-entry array (`trap_ctxt[256]`), so every possible value is architecturally and speculatively in bounds.
- Checked `handle_gdt_ldt_mapping_fault` (`traps.c:1395`) -> `handle_ldt_mapping_fault` (`traps.c:1349`) -> `pv_map_ldt_shadow_page` (`pv/mm.c:89`): `offset` is bit-masked with `&= 0xffff`, so `offset >> PAGE_SHIFT` is always `0..15` inside the 16-entry `pv_ldt_ptes(curr)` slice.
- Checked `vector_name` (`traps.c:762`): `names[vec][0]` is bounds-checked (`vec < ARRAY_SIZE(names)`) without `array_index_nospec()`; its only guest-influenced caller (`pv_inject_event`, `pv/traps.c:90`) invokes it only inside `gprintk` when `null_trap_bounce()` triggers domain crash, printing to Xen's console rather than returning data to the guest.
- Checked `show_guest_stack` (`traps.c:281,313`): `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y` causes `__get_guest()` (`asm/uaccess.h:82,176`) to run branchless `guest_access_mask_ptr` in assembly, preventing speculative dereference of Xen VA space.
- Checked `cpuid_hypervisor_leaves` (`traps.c:1078`): uses `switch (idx)` over 0..5 with no array indexing.
- Leads produced: none.

## (c) Double fetch and guest memory access helpers
- Checked all guest memory accesses in `traps.c:1-1405`: no `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls exist in this range.
- Checked `show_guest_stack` (`traps.c:281,313`) and `compat_show_guest_stack` (`traps.c:205,240`): validate starting pointer with `access_ok` / `__compat_access_ok`, stop at `STACK_SIZE`/`PAGE_SIZE` boundary, and read via extable-protected `__get_guest` only for Xen console formatting (never re-read or used in control decisions).
- Checked `show_hvm_stack` (`traps.c:358,379`): validates segment translation via `hvm_vcpu_virtual_to_linear` and reads via `hvm_copy_from_vcpu_linear` into a local variable for console printing only.
- Checked `guest_wrmsr_xen` (`traps.c:1027-1050`): maps a domain-owned `PGT_writable_page` via `__map_domain_page` and writes fixed hypercall stubs via `init_hypercall_page`; does not read guest memory.
- Checked `do_invalid_op` (`traps.c:1206`): `copy_from_unsafe` reads 2 bytes only from `is_active_kernel_text(regs->rip)` in Xen ring-0 mode.
- Leads produced: none.

## (d) Locking, lock ordering, RCU, teardown races, and UAF
- Checked `show_execution_state` (`traps.c:649,655`): `console_lock_recursive_irqsave` and `console_unlock_recursive_irqrestore` are balanced with no early exits.
- Checked `vcpu_show_execution_state` (`traps.c:658-723`): `v == current` bypasses foreign-vCPU locking (`hvm_triple_fault` path); for `v != current` (dom0 debug keys only), `vcpu_pause` -> `vmx_vmcs_enter` (IRQs enabled) -> `console_lock_recursive_irqsave` -> unlocks console before `show_hvm_stack` (so P2M locking runs with IRQs enabled) -> `vmx_vmcs_exit` -> `vcpu_unpause`.
- Checked `fatal_trap` (`traps.c:797-802`) and `nmi_show_execution_state` (`traps.c:729-747`): atomic `cpumask` ops and `smp_wmb()` before `smp_send_nmi_allbutself()` during fatal Xen panic.
- Checked `fixup_exception_return` (`traps.c:835-938`): operates strictly on current CPU's shadow stack; verified that an intervening IRQ during lines 911-920 pushes below `ssp` and restores `SSP = ssp` on `iret`, leaving shifted slots `s[1]..s[5]` intact before `incsspd 2`.
- Checked `guest_wrmsr_xen` (`traps.c:1003-1057`): `get_page_from_gfn` and `get_page_type(PGT_writable_page)` protect against concurrent page freeing and type transitions. Checked transitive call `init_hypercall_page` -> `hvm_init_hypercall_page` -> `hvm_latch_shinfo_size` (`hvm.c:3973`, outside this chunk), which updates `d->arch.has_32bit_shinfo` without a lock; audited all 19 readers of `has_32bit_shinfo` across `xen/` (`event_2l.c`, `domain.c`, `time.c`, `domctl.c`) and confirmed accesses stay within the guest's `shared_info` / `vcpu_info` pages and no release-build crash occurs.
- Checked `handle_gdt_ldt_mapping_fault` (`traps.c:1391`) and `handle_ldt_mapping_fault` (`traps.c:1336-1375`): rejects faults outside `curr->vcpu_id`, and `MMUEXT_SET_LDT` (`mm.c:3854`) only mutates `current` while `vcpu_reset` pauses the vCPU.
- Leads produced: none.

## (e) Reference counts
- Checked `guest_wrmsr_xen` (`traps.c:1027-1051`): `get_page_from_gfn` page ref is released via `put_page(page)` at line 1032 if `get_page_type` fails (on both `p2m_is_paging` retry and exception paths), and via `put_page_and_type(page)` at line 1050 on success after `unmap_domain_page(hypercall_page)`.
- Checked `show_guest_stack` (`traps.c:297,327`) and `compat_show_guest_stack` (`traps.c:222,254`): `do_page_walk` mapping is released by `UNMAP_DOMAIN_PAGE(stack_page)` on normal exit; error return `< PAGE_SIZE` only happens when `do_page_walk` returned `NULL`.
- Checked `handle_ldt_mapping_fault` (`traps.c:1349`) -> `pv_map_ldt_shadow_page` (`pv/mm.c:79-94`): page/type refcounts are dropped on failure (`put_page`) or stored in `pv_ldt_ptes(curr)[slot]` for `pv_destroy_ldt`. Verified an already-present LDT shadow PTE (`_PAGE_PRESENT | _PAGE_RW`, supervisor via L4/L3/L2 `U=0`) cannot re-fault into `handle_ldt_mapping_fault` because callers reject `PFEC_user_mode`, `PFEC_reserved_bit`, and `PFEC_shstk`.
- Leads produced: none.

## (f) Error paths leaving state half-updated
- Checked `guest_wrmsr_xen` (`traps.c:1019-1051`): all checks complete before mapping and writing the hypercall page. Also observed that `guest_wrmsr_xen` does not check `p2m_is_readonly(t)` (`p2m_ram_ro`) or `t == p2m_ioreq_server` and does not call `paging_mark_pfn_dirty(d, _pfn(gmfn))`; verified via `p2m.c:331-363` that `p2m_ram_ro`/`p2m_ram_logdirty`/`p2m_ioreq_server` pages must still be owned by `d` (`get_page(page, d)`), `p2m_grant_map_*` and `p2m_mmio_direct` return `NULL`, and `p2m_ram_shared` fails `get_page_type(PGT_writable_page)`, so this only affects the guest's own RAM pages (same behavior as `viridian.c:enable_hypercall_page` and `domctl.c:XEN_DOMCTL_hypercall_init`).
- Checked `fixup_exception_return` (`traps.c:876-922`): `wrss(fixup, ptr)` precedes `BUG_ON` checks at lines 893/902/908, which immediately panic Xen if violated; normal return updates both shadow and regular stacks atomically relative to `iret`.
- Checked `handle_gdt_ldt_mapping_fault` (`traps.c:1401-1404`): modifies `regs->error_code` before `do_general_protection(regs)` and returns `EXCRET_fault_fixed`; caller `do_page_fault` (`traps.c:1614`) caches `error_code` beforehand.
- Leads produced: none.

## (g) Hypercall continuations, preemption, and unbounded work
- Checked entire range `traps.c:1-1405`: no hypercall continuations exist in this chunk.
- Checked all loops: `show_code` (8 + 15 iterations), `show_guest_stack` / `compat_show_guest_stack` / `show_hvm_stack` / `show_stack` (bounded by `debug_stack_lines * words_per_line` and 1 page/stack), `_show_trace` (bounded by 4 KiB IST or 8 KiB primary Xen stack), `fatal_trap` (10 ms per non-responding CPU during fatal panic), `fixup_exception_return` (bounded by single 4 KiB shadow stack page, <= 512 qwords).
- Leads produced: none.

## (h) `ASSERT()`-only checks and guest-reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- Enumerated every `ASSERT`, `ASSERT_UNREACHABLE`, `BUG`, `BUG_ON`, `panic`, and `fatal_trap` in `traps.c:1-1405`:
  - `traps.c:689` (`vcpu_show_execution_state`): `ASSERT(!in_irq())` on VMX foreign-vCPU path (dom0 debug key, PV64 dom0 does not enter).
  - `traps.c:825` (`fatal_trap`) & `traps.c:832` (`do_unhandled_trap`): `#TS` does not occur in IA-32e mode and reserved IDT gates have DPL=0.
  - `traps.c:893,902,908,931` (`fixup_exception_return`): `BUG_ON`/`BUG()` on CET shadow stack invariants (`primary_shstk` page match and `stub_ra` matching shadow stack return address); `invoke_stub` (`x86_emulate/private.h:708`) always executes `INDIRECT_CALL` from primary shadow stack so normal and shadow return addresses match.
  - `traps.c:970,984` (`do_trap`): `ASSERT(trapnr < 32)` guaranteed by `entry.S:888-891` bitmask; `guest_mode(regs)` returns at line 977 and guests cannot cause `X86_XEC_EXT` on Xen's present IDT/GDT.
  - `traps.c:1188` (`cpuid_hypervisor_leaves`): `ASSERT_UNREACHABLE()` unreachable because `limit <= XEN_CPUID_MAX_NUM_LEAVES` (5) and cases 0..5 cover all `idx <= limit`.
  - `traps.c:1232` (`do_invalid_op`): `guest_mode(regs)` returns at line 1202; Xen emulation-stub `#UD`s are recovered by `extable_fixup` at line 1228.
  - `traps.c:1332` (`do_general_protection`): `guest_mode(regs)` returns at line 1323; Xen emulation-stub `#GP`s are recovered by `extable_fixup` at line 1327; guests cannot set `X86_XEC_EXT`, and `handle_gdt_ldt_mapping_fault` clears `X86_XEC_EXT` at line 1401.
- Leads produced: none.

## (i) Uninitialized data copied to a guest
- Checked `cpuid_hypervisor_leaves` (`traps.c:1059-1190`): caller `guest_cpuid` (`cpuid.c:41`) initializes `*res = EMPTY_LEAF` before dispatch; all populated fields are deterministic integers/flags.
- Checked `guest_rdmsr_xen` (`traps.c:987-1001`): sets `*val = 0` on `case 0` and returns `X86EMUL_EXCEPTION` otherwise.
- Checked `guest_wrmsr_xen` (`traps.c:1047`): `init_hypercall_page` (`domain.c:189`) calls `memset(ptr, 0xcc, PAGE_SIZE)` before writing stubs, leaving zero uninitialized bytes in the page.
- No struct copies to guest memory exist in `traps.c:1-1405`.
- Leads produced: none.

## (j) 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Checked `CONFIG_PV32` (unset in Qubes `xen/.config`): `compat_show_guest_stack` (`traps.c:196-259`) and the `is_pv_32bit_vcpu(v)` branch in `do_general_protection` (`traps.c:1307-1311`) compile to dead code.
- Checked `CONFIG_COMPAT=y` (used for 32-bit HVM hypercalls): `guest_wrmsr_xen` -> `init_hypercall_page` -> `hvm_latch_shinfo_size` (`hvm.c:3973`) was traced across all `has_32bit_shinfo` consumers; no Xen OOB or release-build crash occurs.
- Checked PV vs HVM/PVH separation: `show_guest_stack` filters `is_hvm_vcpu(v)` at line 269; `handle_ldt_mapping_fault` checks `is_pv_vcpu(curr)` at line 1345; `handle_gdt_ldt_mapping_fault` checks `vcpu_area != curr->vcpu_id` at line 1391; `guest_rdmsr_xen`/`guest_wrmsr_xen`/`cpuid_hypervisor_leaves` consistently shift MSR/CPUID bases for Viridian domains (`0x40000100`/`0x40000200`).
- Leads produced: none.

## (k) XSM checks for stub domains and driver domains
- Checked all 29 functions in `traps.c:1-1405`: none implement privileged dom0/toolstack or cross-domain operations requiring an `xsm_*` hook.
- Checked `guest_wrmsr_xen` (`traps.c:1027-1029`) for PV64 stub domains and HVM driver domains (`sys-net`, `sys-usb`): `get_page_from_gfn` + `get_page_type(PGT_writable_page)` denies MMIO (`p2m_mmio_direct` / `dom_io`), grant-mapped pages (`p2m_grant_map_*`), and foreign pages owned by another domain for PV64 stub domains (`get_page(page, d)` checks owner == `d`).
- Leads produced: none.

## (l) Chunk XSA history (`xsa-history.tsv`)
- Reviewed all 15 historical XSAs listed in `xsa-history.tsv` for `xen/arch/x86/traps.c`:
  - **XSA-451 (`91f5f7a91549`)** in `fixup_exception_return` (`traps.c:835-938`) and `extable_fixup` (`traps.c:940-961`): verified the shadow-stack stub-return-address pop on both primary shadow stack (shift + `incsspd 2`) and IST shadow stack (`ptr[-1] + 8`), `wrss`/`rdssp` inline-asm constraints (`asm/shstk.h`), `do_invalid_op` passing `stub_ra = 0`, and nested IRQ safety. Fix is complete in `r43`.
  - **XSA-7 (`73db9f65daca`)** (non-canonical callback addresses; now in `pv/callback.c`): checked canonical checks in our chunk (`handle_ldt_mapping_fault` line 1362 `is_canonical_address(curr->arch.pv.ldt_base + offset)` and `pv/mm.h:26` `__addr_ok`).
  - **XSA-45, XSA-54, XSA-67, XSA-193**: historical privileged-op / `new_guest_cr3` / XSETBV / OUTS / FSGSBASE fixes now live outside `traps.c` (`pv/emul-priv-op.c`, `msr.c`, `mm.c`); `do_general_protection` only dispatches to `pv_emulate_privileged_op` when `error_code == 0`.
  - **XSA-254, XSA-260, XSA-265, XSA-273, XSA-293, XSA-298, XSA-305, XSA-320, XSA-444**: `#DB`/XPTI/L1TF/MDS/DR-masking fixes live in `traps.c:1406-2311` (chunk X43-0030) or `entry.S`/`pv/`; verified our chunk's speculative-hardening (`__get_guest` uses `guest_access_mask_ptr`, `trap_ctxt[uint8_t]`, `offset &= 0xffff`) and trap-handling boundaries.
  - Also checked `do_general_protection` (`traps.c:1303`) against upstream `INT $imm8` length fix (`a934a600c4`): `r43` already calls `pv_emulate_sw_interrupt(regs)`.
- Leads produced: none.
