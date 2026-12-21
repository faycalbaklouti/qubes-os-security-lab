# Bug-Class Checklist — X44-0088

Chunk: `X44-0088` (`r44`, class G — G03 PV emulation, 28 functions across 7 files: `xen/arch/x86/pv/emulate.c`, `xen/arch/x86/pv/emulate.h`, `xen/arch/x86/pv/gpr_switch.S`, `xen/arch/x86/pv/iret.c`, `xen/arch/x86/pv/misc-hypercalls.c`, `xen/arch/x86/pv/mm.c`, `xen/arch/x86/pv/mm.h`).

Reachability note verification against `scope.tsv`:
- `scope.tsv` classifies all 7 files as class `G` because PV64 stub domains of HVM qubes execute PV hypercalls (`iret`, `set_debugreg`, `get_debugreg`, `fpu_taskswitch`, `stack_switch`, `set_segment_base`), PV page-table/grant/LDT updates (`map_guest_l1e`, `pv_map_ldt_shadow_page`, `pv/mm.h`), and PV trap emulation (`emulate.c`, `emulate.h`, `gpr_switch.S`). That matches the code under Qubes defaults (`CONFIG_PV=y`, `CONFIG_PV32=n`, `CONFIG_SHADOW_PAGING=n`, `CONFIG_XSM=n`), with two nuances:
  1. `compat_iret` (`iret.c:110-229`) and `init_xen_pae_l2_slots` (`mm.c:99-104`) are `#ifdef CONFIG_PV32` and not compiled (`built=no`).
  2. `load_guest_gprs` / `save_guest_gprs` (`gpr_switch.S`) are called only from `io_emul_stub_setup()` when `admin_io_okay()` permits direct hardware port I/O (normally dom0 or a PV domain granted I/O port permissions; a PV64 stub domain has no I/O ports granted by default unless PCI/IOPORT passthrough is configured).
  3. The defect found in `set_debugreg()` (`misc-hypercalls.c:60`) only manifests when `v->domain != current->domain`, which is reachable only via `XEN_DOMCTL_setvcpucontext` (`XSM_PRIV`, dom0 only).

## Per-Class Review

### a. Sizes, counts, and indices from a guest
- `pv_emul_read_descriptor()` (`emulate.c:17-75`) and `gdt_ldt_desc_ptr()` (`emulate.h:17-24`): checked `sel` width and indexing. All active callers (`emul-priv-op.c:526-535,1374,1453`) pass 16-bit hardware segment selectors (`0..0xffff`), so `sel >> 3` is at most `8191`, staying inside the 64 KiB GDT/LDT per-vCPU area (`GDT_LDT_VCPU_VA_SHIFT = 17` -> 128 KiB split into 64 KiB GDT + 64 KiB LDT). LDT index checked against `v->arch.pv.ldt_ents` (`emulate.c:30`); GDT holes fail via `get_unsafe()`. Limit scaling `((*limit + 1) << 12) - 1` (`emulate.c:50`) operates on `unsigned long` (64-bit) with 20-bit `*limit`, so no overflow. Base reconstruction `(desc.a >> 16) + ((desc.b & 0xff) << 16) + (desc.b & 0xff000000U)` (`emulate.c:46-47`) uses unsigned 32-bit components without sign extension.
- `async_exception_cleanup()` (`iret.c:27-50`): `trap` is derived from Xen-internal `uint8_t async_exception_mask` (only bits 1 and 2 set in `entry.S:125,140`), checked `trap > VCPU_TRAP_LAST` (`iret.c:41`) before indexing `async_exception_state[(t)-1]`.
- `do_set_debugreg()` / `do_get_debugreg()` / `set_debugreg()` (`misc-hypercalls.c:16-31,57-157`): `int reg` converts to `unsigned int reg`; negative values become `>= 0x80000000` and hit `default: return -ENODEV`. `case 0 ... 3` bounds `v->arch.dr[reg]` (`ARRAY_SIZE == 4`). DR6/DR7 reject upper 32 bits via `value != (uint32_t)value` (`misc-hypercalls.c:88,105`). `DR_CONTROL_SHIFT` loop (`i = 16, 20, 24, 28`) shifts by `(i - 16) >> 1` (`0, 2, 4, 6`), matching DR7 enable bits.
- `do_set_segment_base()` (`misc-hypercalls.c:168-266`): `SEGBASE_GS_USER_SEL` truncates `base` to `(uint16_t)base` (`208`) and sets RPL=3 if `sel > 3`.
- `pv_map_ldt_shadow_page()` (`mm.c:51-96`): caller `handle_gdt_ldt_mapping_fault()` masks `offset` to `< 64 KiB` (`traps.c:1540`); `mm.c:67` checks `(offset >> 3) >= curr->arch.pv.ldt_ents` (which is `<= 8192` per `MMUEXT_SET_LDT` in `mm.c:3841`), so `offset >> PAGE_SHIFT` is in `0..15`, matching the 16 `pv_ldt_ptes(curr)` entries. `curr->arch.pv.ldt_base + offset` wraparound is caught by `__addr_ok(linear)` in `guest_get_eff_kern_l1e()` (`mm.h:26`).
- `map_guest_l1e()` (`mm.c:23-44`) and `guest_get_eff_kern_l1e()` (`mm.h:14-34`): `l2_linear_offset(linear)` and `l1_linear_offset(linear)` mask with `VADDR_MASK` (48-bit) after `__addr_ok(linear)` check; `l1_table_offset(linear)` is 9 bits (`0..511`), keeping the returned pointer within the mapped 4 KiB L1 page.
- Leads from class a: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- `pv_emul_read_descriptor()` (`emulate.c:30-36`) and `gdt_ldt_desc_ptr()` (`emulate.h:20-23`): `sel` is a 16-bit selector (`0..0xffff`) indexing into the vCPU's own 64 KiB GDT/LDT window (64 KiB GDT followed by 64 KiB LDT of the same vCPU). Under `CONFIG_SPECULATIVE_HARDEN_ARRAY`, LDT accesses above `ldt_ents` still stay within that same vCPU's 64 KiB LDT shadow mapping (whose unpopulated entries are non-present PTEs) and cannot speculate into another domain's or Xen's data.
- `do_get_debugreg()` (`misc-hypercalls.c:28`): delegates to `x86emul_read_dr()` (`util-xen.c:174`), which uses `array_access_nospec(curr->arch.dr, reg)`.
- `set_debugreg()` (`misc-hypercalls.c:68`): `v->arch.dr[reg] = value` is a write (not a secret-dependent load) inside `case 0 ... 3:` of a switch statement; `write_debugreg()` uses a nested `switch (reg)`.
- `map_guest_l1e()` (`mm.c:30-34`) and `guest_get_eff_kern_l1e()` (`mm.h:26-27`): `__addr_ok(linear)` guards `get_unsafe()` on `__linear_l2_table[l2_linear_offset(linear)]` / `__linear_l1_table[l1_linear_offset(linear)]`. Although `get_unsafe()` uses `UA_DROP` (omitting `guest_access_mask_ptr`, since `__linear_l*_table` itself is inside `LINEAR_PT_VIRT_START` in the Xen range), the `linear` address is masked to 48 bits and indexed within `LINEAR_PT_VIRT_START..LINEAR_PT_VIRT_END`, and `get_page_from_mfn()` -> `mfn_valid()` (`common/pdx.c:52`) applies `evaluate_nospec(invalid)` and `page_lock()` applies `lock_evaluate_nospec()`. Speculative bypassing of `__addr_ok(linear)` could transiently read a Xen L2E/L1E entry inside the linear map, though Xen's own callers (`map_guest_l1e`, `guest_get_eff_kern_l1e`, `ro-page-fault.c:41`) consistently use plain `__addr_ok()` without `evaluate_nospec()` (checked via grep across `xen/arch/x86`).
- `pv_map_ldt_shadow_page()` (`mm.c:90`): `pv_ldt_ptes(curr)[offset >> PAGE_SHIFT]` is a write, and `offset` is masked to 16 bits in `traps.c:1540` (`0..15` index).
- Leads from class b: none.

### c. Guest memory double-fetch, TOCTOU, and guest copy helpers
- `pv_emul_read_descriptor()` (`emulate.c:36`): single 8-byte `get_unsafe(desc, pdesc)` read into local `seg_desc_t desc`; all subsequent field decoding uses the private local copy.
- `do_iret()` (`iret.c:58-64`): single `copy_from_guest_pv(&iret_saved, (void __user *)regs->rsp, sizeof(iret_saved))`, which performs `access_ok()` (`copy-guest.c:135`) and copies into stack-local `iret_saved`. No second read from guest memory.
- `compat_iret()` (`iret.c:110-229`): not built (`CONFIG_PV32=n`); uses `__get_guest`/`__put_guest` on 32-bit truncated `regs->rsp` (in PV32, `< 4 GiB` is always `< HYPERVISOR_COMPAT_VIRT_START`).
- `map_guest_l1e()` (`mm.c:34`) and `guest_get_eff_kern_l1e()` (`mm.h:27`): single `get_unsafe()` read into stack-local `l2e`/`l1e`. `map_guest_l1e()` returns a mapped pointer to the L1E, and all 4 callers (`__do_update_va_mapping`, `create_grant_pv_mapping`, `steal_linear_address`, `replace_grant_pv_mapping`) acquire `get_page_from_mfn()` + `page_lock()` + `PGT_l1_page_table` type check before reading or modifying `*pl1e`.
- `pv_map_ldt_shadow_page()` (`mm.c:76-93`): reads `gl1e` once via `guest_get_eff_kern_l1e()`, then passes `l1e_get_pfn(gl1e)` to `get_page_from_gfn()`, `get_page_type(PGT_seg_desc_page)`, and `l1e_from_pfn()` using the same local `gl1e`.
- Leads from class c: none.

### d. Locking, RCU, and teardown/vCPU races
- `pv_get_reg()` / `pv_set_reg()` (`emulate.c:98,118`): assert `v == current || !vcpu_runnable(v)`. Callers `guest_rdmsr`/`guest_wrmsr` run either on `current` or under `domain_pause()` from domctl.
- `pv_map_ldt_shadow_page()` (`mm.c:51-96`): runs only on `current` outside IRQ context (`BUG_ON(in_irq())`, guarded by `fixup_page_fault` at `traps.c:1689`). Only `current` updates `curr->arch.pv.ldt_{base,ents}` via `MMUEXT_SET_LDT`, and `pv_destroy_ldt()` / `vcpu_reset()` require `v == current || !vcpu_cpu_dirty(v)`. Checked whether `pv_map_ldt_shadow_page()` can race with an already-populated `pv_ldt_ptes(curr)[idx]` entry (which would leak a `PGT_seg_desc_page` ref): it is only called on a `#PF` on `LDT_VIRT_START(curr)` when the shadow L1E is not present (verified in `traps.c:1494,1536,1542` and `mm.c:91` uses `__PAGE_HYPERVISOR_RW`, so a present shadow L1E never faults on a supervisor read or write; spurious TLB faults do not occur for not-present-to-present transitions, and `pv_destroy_ldt` flushes local TLB).
- `update_intpte()` (`mm.h:69-99`): all callers (`mod_l1..l4_entry`, `pv/grant_table.c`, `ptwr_emulated_update`) hold `page_lock(page)` on the target page-table frame.
- `do_set_segment_base()` (`misc-hypercalls.c:168-266`): operates solely on `current` with interrupts enabled; `SEGBASE_GS_USER_SEL` temporarily executes `swapgs` around `mov %[sel], %%gs` + `read_gs_base()` + `safe_swapgs`. Checked interrupt safety: interrupts/exceptions arriving during the swapped window are from Ring 0 (Xen), where Xen's IDT entry does NOT execute `swapgs` (Xen does not use `%gs` for per-CPU data; it uses `%rsp` / `GET_STACK_END`), and under FRED `opt_fred` skips `swapgs` completely (`216,255`). Also checked if `do_set_segment_base()` can be preempted by scheduling while swapped: Xen is non-preemptive in hypervisor context, so no context switch occurs between lines 217 and 256.
- Leads from class d: none.

### e. Reference counts and error-path leaks/underflows
- `pv_map_ldt_shadow_page()` (`mm.c:80-95`): acquires page ref via `get_page_from_gfn()` (`80`) and type ref `PGT_seg_desc_page` via `get_page_type()` (`84`). On `get_page_type()` failure, calls `put_page(page)` (`86`). On success, ownership of both refs transfers to `pv_ldt_ptes(curr)[offset >> PAGE_SHIFT]`, later released by `pv_destroy_ldt()` (`descriptor-tables.c:44`, `put_page_and_type(page)`). No ref leak or underflow.
- `map_guest_l1e()` (`mm.c:23-44`): takes no page ref itself (returns a `map_domain_page` mapping); all 4 callers unconditionally `unmap_domain_page(pl1e)` on both success and error paths and acquire/release `get_page_from_mfn()`/`put_page()` cleanly.
- No other functions in X44-0088 manipulate page, domain, RCU, or grant reference counts.
- Leads from class e: none.

### f. Error paths leaving state half-updated
- `set_debugreg()` (`misc-hypercalls.c:57-157`): validates all constraints (`breakpoint_addr_ok`, upper 32 bits, `CR4.DE`, `DR_GENERAL_DETECT`, and every `DR_IO` slot against `CR4.DE`) before mutating `v->arch.pv.dr7_emul`, `v->arch.dr7`, or calling `activate_debugregs()` / `write_debugreg()`.
- `do_iret()` (`iret.c:52-107`): checks `copy_from_guest_pv()` and `pagetable_is_null(guest_table_user)` before mutating `regs` or calling `toggle_guest_mode()`. On error, crashes the domain.
- `do_set_segment_base()` (`misc-hypercalls.c:168-266`): checks `is_canonical_address(base)` before writing FS/GS bases; in `SEGBASE_GS_USER_SEL`, extable fixup resets `%gs` to `FLAT_USER_DS32` then `0` before updating `gs_base_user` and swapping GS back.
- `pv_map_ldt_shadow_page()` (`mm.c:51-96`): writes `pl1e` only after all validation and ref acquisition succeed.
- Leads from class f: none.

### g. Hypercall continuations and preemption
- Checked all 6 hypercall handlers in the chunk (`do_iret`, `do_set_debugreg`, `do_get_debugreg`, `do_fpu_taskswitch`, `do_stack_switch`, `do_set_segment_base`): all are O(1) bounded operations without loops over guest-controlled counts and do not create continuations.
- Checked `update_intpte()` (`mm.h:80-96`): the `for ( ; ; )` cmpxchg loop only retries when hardware changes `_PAGE_ACCESSED` or `_PAGE_DIRTY` (monotonically 0->1, at most 3 retries) while `page_lock()` prevents concurrent software PTE updates.
- Checked `async_exception_cleanup()` (`iret.c:37-40`): loops from `1` to `VCPU_TRAP_LAST` (`2`), O(1).
- Checked `set_debugreg()` (`misc-hypercalls.c:122-130`): loops 4 times (`i = 16, 20, 24, 28`).
- Leads from class g: none.

### h. `ASSERT()`-only checks and guest-reachable `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()`
- `emulate.c:60,64`: `BUG_ON(...)` in `pv_emul_read_descriptor()` is inside `#ifndef NDEBUG` (compiled out in release builds; Qubes sets `# CONFIG_DEBUG is not set`, which defines `NDEBUG`). Even in debug builds it cross-checks decoded AR/limit against hardware `larl`/`lsll`.
- `emulate.c:98,118`: `ASSERT(v == current || !vcpu_runnable(v))` in `pv_get_reg()` / `pv_set_reg()`; callers enforce this invariant. `domain_crash(d)` at `108,129` crashes only the calling domain on unreachable `default:` register numbers (filtered by `guest_rdmsr`/`guest_wrmsr`).
- `iret.c:43`: `ASSERT_UNREACHABLE()` in `async_exception_cleanup()` has safe release fallback `return;`, and is unreachable because `entry.S` only sets bits 1 and 2.
- `iret.c:105`: `domain_crash(v->domain)` in `do_iret()` only crashes the calling guest on faulting guest stack or null `guest_table_user`.
- `mm.c:27-28`, `mm.h:20-21`: `ASSERT(!paging_mode_translate(...))` and `ASSERT(!paging_mode_external(...))`; only PV domains reach these paths (`is_pv_domain` enforced by callers).
- `mm.c:59`: `BUG_ON(in_irq())` in `pv_map_ldt_shadow_page()`; `fixup_page_fault()` (`traps.c:1689`) returns 0 immediately when `in_irq() || !(regs->eflags & X86_EFLAGS_IF)`, so a guest cannot reach `BUG_ON(in_irq())`.
- `mm.c:69`: `ASSERT_UNREACHABLE(); return false;` in `pv_map_ldt_shadow_page()` has safe release fallback.
- `mm.h:93`: `BUG_ON((t ^ old) & ~(_PAGE_ACCESSED|_PAGE_DIRTY))` in `update_intpte()` is only reachable if a PTE changes in non-A/D bits without holding `page_lock()`. Verified all callers hold `page_lock()` on the target PT page, so a guest cannot trigger this `BUG_ON`.
- Leads from class h: none.

### i. Uninitialised data copied to a guest
- `do_get_debugreg()` (`misc-hypercalls.c:24-30`): `union { unsigned long val; long ret; } u;` is uninitialized on stack, but `u.ret` is only returned when `x86emul_read_dr()` returns `X86EMUL_OKAY`, in which case `*val` is written on every `X86EMUL_OKAY` path (`util-xen.c:174,183,192`); otherwise `-ENODEV` is returned.
- `do_iret()` (`iret.c:102`): returns `iret_saved.rax` only after `copy_from_guest_pv()` succeeds (`== 0`).
- No other function in the chunk copies structures to guest memory.
- Leads from class i: none.

### j. 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs
- `CONFIG_PV32` is disabled in Qubes Xen config (`# CONFIG_PV32 is not set`), compiling out `compat_iret()` (`iret.c:110-229`) and `init_xen_pae_l2_slots()` (`mm.c:99-104`). `do_set_segment_base()` explicitly returns `-ENOSYS` for PV32 (`misc-hypercalls.c:173`). `unadjust_guest_l3e()` (`mm.h:152-160`) is a no-op for PV64.
- PV vs HVM/PVH: all hypercalls in this chunk (`iret`, `set_debugreg`, `get_debugreg`, `fpu_taskswitch`, `stack_switch`, `set_segment_base`) have `-` in `hvm32`/`hvm64` columns of `xen/include/hypercall-defs.c`, so HVM and PVH domains cannot call them. Only PV64 domains (e.g., stub domains and PV dom0) reach them.
- **State of other vCPUs (`v != current`):** Checked every function taking `struct vcpu *v`.
  - `pv_emul_read_descriptor()` (`emulate.c:17`): takes `const struct vcpu *v`, calls `gdt_ldt_desc_ptr(sel)` which uses `current`. All callers pass `current` (in `emul-priv-op.c:535,1374,1453`).
  - `pv_get_reg()` / `pv_set_reg()` (`emulate.c:93,113`): use `v->arch.msrs` and `v->domain` consistently.
  - `set_debugreg()` (`misc-hypercalls.c:57-157`): **DEFECT FOUND (`LEAD X44-0088-01`)**. Line 60 initializes `const struct cpu_policy *p = curr->domain->arch.cpu_policy;` instead of `v->domain->arch.cpu_policy`. When called on another domain's vCPU via `arch_set_info_guest()` (`domain.c:1426-1428`, reachable from `XEN_DOMCTL_setvcpucontext`), `x86_adj_dr6_rsvd(p, value)` (line 91) and `x86_adj_dr7_rsvd(p, value)` (line 108) sanitize DR6/DR7 reserved bits using the caller's (`current->domain`, i.e., dom0's) `cpu_policy` rather than the target PV domain `v->domain`'s `cpu_policy`.
  - `paging_write_guest_entry()`, `paging_cmpxchg_guest_entry()`, `update_intpte()` (`mm.h:36-99`): use `v->domain` consistently.
- Leads from class j: `X44-0088-01`.

### k. XSM checks
- All 6 PV hypercalls (`iret`, `set_debugreg`, `get_debugreg`, `fpu_taskswitch`, `stack_switch`, `set_segment_base`) operate strictly on `current` vCPU state (virtual CPU registers, CR0.TS, kernel stack pointer, FS/GS bases, DR0-7 of `current`) and do not access other domains or privileged host resources; no XSM check is expected or missing.
- `load_guest_gprs` / `save_guest_gprs` are gated by `admin_io_okay()` (`ioports_access_permitted(currd, ...)`) in `emul-priv-op.c:378,486`.
- `XEN_DOMCTL_setvcpucontext` calling `arch_set_info_guest()` -> `set_debugreg()` is gated by `xsm_domctl(XSM_PRIV, d, op)` (`common/domctl.c:550`).
- Leads from class k: none.

### l. Chunk's own XSA history re-check
- **XSA-243** (`824785e469f4`, `pv/mm.c`, `pv/mm.h`): reverted premature factoring of `init_guest_l4_table` out of `arch/x86/mm.c` so post-XSA-243 L4 initialization stayed in common code. Checked `pv/mm.c` and `pv/mm.h`: `adjust_guest_l4e()` (`mm.h:162-182`) only adds `_PAGE_ACCESSED | _PAGE_USER` to present guest L4 entries after `mm.c` enforces `is_guest_l4_slot()` and `L4_DISALLOW_MASK`. No recurrence in this chunk.
- **XSA-298** (`93021cbe880a`, `pv/emulate.c`, `pv/mm.c`): missing LDT limit check during emulation triggered `ASSERT` or promoted arbitrary pages to `PGT_seg_desc_page` in `pv_map_ldt_shadow_page()`. Re-checked both sites: `emulate.c:30` checks `((sel & 4) && (sel >> 3) >= v->arch.pv.ldt_ents)` before `gdt_ldt_desc_ptr(sel)`, and `mm.c:67-71` checks `if ( unlikely((offset >> 3) >= curr->arch.pv.ldt_ents) ) { ASSERT_UNREACHABLE(); return false; }`. Checked for off-by-one: `ldt_ents` is entry count (`0..8192`), valid entry indices are `0 .. ldt_ents - 1`, so `>= ldt_ents` is exact; when `ldt_ents == 0`, any `offset >> 3 >= 0` is rejected. Fix is complete.
- **XSA-444** (`dc9d9aa62dde`, `pv/misc-hypercalls.c`): `set_debugreg()` used `access_ok()` instead of `breakpoint_addr_ok()` (`__addr_ok()`), permitting AMD DBEXT breakpoints over the compat XLAT area / adjacent Xen data. Re-checked `misc-hypercalls.c:65`: uses `breakpoint_addr_ok(value)` (macro `__addr_ok(a)` in `asm/debugreg.h:96`), rejecting `[1UL<<47, HYPERVISOR_VIRT_END)` including `PERDOMAIN_VIRT_START` and all Xen VA space. `PERDOMAIN_ALT_VIRT_START` (`PML4_ADDR(4)`) is only populated for PV32 domains (`CONFIG_PV32=n` in Qubes). Fix is complete for X44-0088.
- **XSA-469** (`afcb4a06c740`, `pv/gpr_switch.S`): replaced raw `ret` with `RET` (`jmp __x86_return_thunk` when `CONFIG_RETURN_THUNK` is enabled) to mitigate Indirect Target Selection (ITS) on returns. Re-checked `gpr_switch.S:29,51`: both `load_guest_gprs` and `save_guest_gprs` use `RET`, and `meta/r44/build/asm-functions.tsv` confirms `__x86_return_thunk` was compiled into the r44 build. Fix is complete.
- Leads from class l: none.
