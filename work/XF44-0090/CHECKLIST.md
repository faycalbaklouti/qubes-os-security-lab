# Bug-Class Checklist — Chunk X44-0090 (`xen/arch/x86/traps.c:1-1478`)

Tree: `r44` (Xen 4.22.0 + 64 Qubes patches; none touch `xen/arch/x86/traps.c`).
Qubes build config checked: `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_PV32=n`, `CONFIG_SHADOW_PAGING=n`, `CONFIG_XSM=n`, `CONFIG_DEBUG=n`, `CONFIG_FRAME_POINTER=n`, `CONFIG_XEN_SHSTK=y`, `CONFIG_XEN_IBT=y`, `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`.

Scope note verification: `scope.tsv` classifies `xen/arch/x86/traps.c` as class `G` with note "PV exception, privileged-op, descriptor and callback handling; the stub domains of HVM qubes are PV64". In lines 1–1478, this is mostly accurate, with two additions: HVM/PVH guests also reach `get_hvm_registers()`, `show_registers()`, `_show_registers()`, `vcpu_show_registers()`, `show_execution_state()`, `vcpu_show_execution_state()`, `show_hvm_stack()` (via `hvm_triple_fault()` / keyhandlers) and `extable_fixup()` / `fixup_exception_return()` (via `x86_emulate()` stub faults and host-side extable faults).

## a. Sizes, counts, and indices from a guest
- Checked `show_page_walk()` (`traps.c:320-380`): `l{4,3,2,1}_table_offset(addr)` masks to 9-bit indices (`0..511`), guarded by `is_canonical_address(addr)` (`traps.c:329`) and `mfn_valid(_mfn(mfn))` before every `map_domain_page()` and `get_gpfn_from_mfn()`.
- Checked `show_code()` (`traps.c:382-450`): returns immediately for `guest_mode(regs)` (`traps.c:387`); `missing_before` (`0..8`) and `missing_after` (`0..16`) come from `rep movsb` remaining byte counts, and loops at `traps.c:426-447` stay strictly within `insns_before[8]` and `insns_after[16]`.
- Checked `compat_show_guest_stack()` (`traps.c:452-515`): unreachable (`CONFIG_PV32=n`), and `show_guest_stack()` (`traps.c:517-588`): `debug_stack_lines` is boot-param integer (default 20), `stack` crosses neither `mask` (`STACK_SIZE` or `PAGE_SIZE`) nor `access_ok()` boundary; `stack_page` checks `(unsigned long)stack < PAGE_SIZE` (`traps.c:554`) to catch `NULL + page_offset` when `do_page_walk()` returns `NULL`.
- Checked `show_hvm_stack()` (`traps.c:590-653`): `bytes` is 2, 4, or 8; `words_per_line` is 4, 8, or 16; loop terminates when `(addr ^ (addr + bytes - 1)) & PAGE_SIZE` or `!(addr & (PAGE_SIZE - 1))`, preventing cross-page wrap or overflow.
- Checked `get_stack_trace_bottom()` (`traps.c:676-691`), `get_shstk_bottom()` (`traps.c:693-704`), `get_stack_dump_bottom()` (`traps.c:706-719`), `_show_trace()` (`traps.c:728-739`), `show_stack()` (`traps.c:839-864`), `show_stack_overflow()` (`traps.c:866-903`): all operate on Xen stack pointers (never guest SPs), using `get_stack_page()` (`0..7`).
- Checked `x86_et_name()` (`traps.c:1041-1054`), `x86_et_other_name()` (`traps.c:1056-1065`), `vector_name()` (`traps.c:1067-1081`): all unsigned inputs bounds-checked against `ARRAY_SIZE(names)` plus non-NULL/non-empty entry checks.
- Checked `do_trap()` (`traps.c:1315-1337`): `trapnr` is restricted to 8 hardware exception vectors `< 32` by callers (`entry.S:921-926`, `entry_from_pv:2366-2374`, `entry_from_xen:2655-2663`), so `1u << trapnr` has no undefined shift.
- Checked `do_general_protection()` (`traps.c:1407-1478`): `uint8_t vector = regs->error_code >> 3` (`traps.c:1444`) is strictly `0..255`, indexing 256-entry `v->arch.pv.trap_ctxt` (`X86_IDT_VECTORS`).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array indexing site in lines 1–1478:
  - `_show_registers()` (`traps.c:204`): `context_names[context]` indexed by 3-value internal enum.
  - `show_page_walk()` (`traps.c:333,345,359,373`): 9-bit page-table offsets from `addr` (inherently bounded to `0..511` by bitmask, no range branch to speculate past).
  - `x86_et_name()` (`traps.c:1053`), `x86_et_other_name()` (`traps.c:1064`), `vector_name()` (`traps.c:1080`): diagnostic string lookups in panic/error paths (`fatal_trap`, `pv_inject_event` null-handler crash, debug `extable_fixup`, `stub_selftest`).
  - `do_general_protection()` (`traps.c:1444-1445`): `uint8_t vector = regs->error_code >> 3; &v->arch.pv.trap_ctxt[vector];` — `uint8_t` truncates to `0..255`, matching the exact 256-element allocation (`xzalloc_array(struct trap_info, X86_IDT_VECTORS)`), with no bounds branch to bypass speculatively.
- Leads produced: none.

## c. Guest memory double fetch and guest-handle copy safety
- Checked `show_guest_stack()` (`traps.c:537-581`) and `compat_show_guest_stack()` (`traps.c:461-508`): each stack slot is read once into local `addr` via `__get_guest()` (after `access_ok()` and with `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS` pointer masking) or once from `do_page_walk()` mapping, then printed to console only; no security decision depends on re-fetched guest memory.
- Checked `show_hvm_stack()` (`traps.c:635-642`): copies each word once via `hvm_copy_from_vcpu_linear(&val, addr, bytes, v, pfec)` and prints it.
- Checked `show_code()` (`traps.c:387-419`), `show_trace()` (`traps.c:796-803`), `do_invalid_op()` (`traps.c:1353`): operate only when `!guest_mode(regs)` on hypervisor addresses with extable protection (`_ASM_EXTABLE` or `copy_from_unsafe()`).
- No `copy_from_guest` / `copy_to_guest` / `guest_handle_okay` calls exist in lines 1–1478.
- Leads produced: none.

## d. Locking, RCU, and teardown races
- Checked `show_execution_state()` (`traps.c:905-915`): acquires/releases `console_lock_recursive_irqsave()` symmetrically.
- Checked `vcpu_show_execution_state()` (`traps.c:917-978`): for `v != current`, calls `vcpu_pause(v)` before inspecting state; on VMX HVM, calls `vmx_vmcs_enter(v)` before disabling IRQs in `console_lock_recursive_irqsave()`; unlocks console before `show_hvm_stack()` (which acquires P2M locks requiring IRQs enabled); symmetrically calls `vmx_vmcs_exit(v)` and `vcpu_unpause(v)`. Non-current path is only invoked by dom0 debug keyhandlers (`keyhandler.c:219,249`), while HVM guest triple-fault (`hvm.c:1763`) always passes `v == current`.
- Checked `show_execution_state_nmi()` (`traps.c:1004-1039`) and `nmi_show_execution_state()` (`traps.c:984-1002`): global `show_state_mask` / `opt_show_all` are only written during host panic (`fatal_trap`) or CPU bring-up failure (`__cpu_up`), not guest-triggerable concurrently.
- Checked `do_double_fault()` (`traps.c:1088`): `console_force_unlock()` runs only right before `panic()`.
- Checked `fixup_exception_return()` (`traps.c:1187-1290`): runs on current CPU's shadow stack while handling a synchronous exception on that CPU; no cross-CPU locking needed.
- Leads produced: none.

## e. Reference counts and mapping leaks
- Checked `show_page_walk()` (`traps.c:332-375`): every `map_domain_page()` at L4, L3, L2, L1 is immediately paired with `unmap_domain_page()` before any early return or next-level mapping.
- Checked `show_guest_stack()` (`traps.c:553-583`) and `compat_show_guest_stack()` (`traps.c:478-510`): `do_page_walk()` returns either `NULL` (early return before loop, nothing mapped) or a `map_domain_page()` pointer with page offset (`>= PAGE_SIZE`), which is unconditionally unmapped via `UNMAP_DOMAIN_PAGE(stack_page)` after the loop (all error exits inside the loop `break`, not `return`).
- No `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, or grant map calls exist in lines 1–1478.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `fixup_exception_return()` (`traps.c:1187-1290`):
  - Under `CONFIG_XEN_SHSTK=y`, `wrss(fixup, ptr)` writes the shadow stack only after matching `ptr[0] == regs->rip && ptr[1] == regs->cs` (`traps.c:1222`). Under FRED, however, the hardware shadow-stack CS slot contains the full 64-bit augmented CS (`regs->csx`, with `sl` in bits 17:16 and `wfe` in bit 18), not 16-bit `regs->cs`. Whenever `regs->fred_cs.sl != 0` or `regs->fred_cs.wfe != 0`, the loop fails to match the frame and executes `BUG()` at `traps.c:1283` instead of fixing up the exception return.
  - Also verified `stub_ra` shifting (`traps.c:1245-1274`): updates `ptr[2]` (`%cs`), `ptr[1]` (`%rip`), `ptr[0]` (`SSP + 8`), shifts newer entries, and executes `incsspd 2`, keeping both regular and shadow stacks synchronized before `regs->rip = fixup`.
- Checked `do_invalid_op()` (`traps.c:1339-1379`): `BUGFRAME_run_fn` and `BUGFRAME_warn` advance `eip` past 1-byte UDB (`0xd6`) via `fixup_exception_return()`; invalid/non-UDB faults fall through to `extable_fixup()` then `fatal_trap()`.
- Checked `show_code()` (`traps.c:390-419`): `cld` is placed at label `2:` (the extable fixup target) so DF is always cleared even on fault, and `clac()` executes unconditionally after both blocks.
- Leads produced: `LEAD X44-0090-01`.

## g. Hypercall continuations and preemption
- No hypercall handlers or continuations live in `traps.c:1-1478`.
- Checked all loops in lines 1–1478 for unbounded guest-controlled work:
  - `show_guest_stack()` (`traps.c:563`): capped at `debug_stack_lines * 4` (default 80 iterations).
  - `show_hvm_stack()` (`traps.c:625`): capped at `debug_stack_lines * words_per_line` (at most 320 iterations, further capped to 1 page).
  - `show_execution_state_nmi()` (`traps.c:1025`): capped at 10 ms per responding CPU (host panic/boot only).
  - `fixup_exception_return()` (`traps.c:1200`): bounded by single shadow stack page/slot (`<= 512` words for primary, `<= 128` words for IST).
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked every `ASSERT()`, `BUG()`, `BUG_ON()`, `panic()`, and `fatal_trap()` call in lines 1–1478:
  - `cpu_regs_fred_info()` (`traps.c:97`): `ASSERT(read_cr4() & X86_CR4_FRED)` — callers (`entry_from_pv`, `entry_from_xen`, `handle_eretu_event`) are installed only when `opt_fred` enabled `CR4.FRED`.
  - `vcpu_show_execution_state()` (`traps.c:947`): `ASSERT(!in_irq())` — non-current callers are keyhandlers running in softirq/tasklet context, not hardirq.
  - `do_double_fault()` (`traps.c:1104`): `panic()` on host `#DF`.
  - `fatal_trap()` (`traps.c:1165,1171,1177`): `panic()` on fatal hypervisor traps.
  - `do_trap()` (`traps.c:1322`): `ASSERT(trapnr < 32)` — callers only dispatch 8 vectors `< 32`; `X86_XEC_EXT` goes to `fatal_trap()` (`traps.c:1319`), unreachable from ring-3 guest code.
  - `do_general_protection()` (`traps.c:1413`): `X86_XEC_EXT` goes to `fatal_trap()`, unreachable from guest code (hardware only sets EXT during external event/exception delivery).
  - `fixup_exception_return()` (`traps.c:1245,1254,1260,1283`): `BUG()` at `traps.c:1283` is reached whenever an extable/WARN/ERETU fixup runs under FRED + `CONFIG_XEN_SHSTK=y` with `regs->fred_cs.sl != 0` or `regs->fred_cs.wfe != 0` because `ptr[1] == regs->cs` (`traps.c:1222`) compares 64-bit shadow-stack augmented CS against 16-bit `regs->cs`.
- Leads produced: `LEAD X44-0090-01`.

## i. Uninitialised data copied to a guest
- No structures are copied to guest memory in `traps.c:1-1478` (all diagnostic helpers print to Xen's hypervisor console; trap handlers only write `regs->rip`, `curr->arch.gdbsx_vcpu_event`, or call `pv_inject_*` / `pv_emulate_*`).
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; state of other vCPUs
- `CONFIG_PV32` is disabled in Qubes `r44` (`# CONFIG_PV32 is not set`), making `is_pv_32bit_domain()` / `is_pv_32bit_vcpu()` compile-time `false`: `compat_show_guest_stack()` (`traps.c:452-515`) and `pv_emulate_gate_op()` (`traps.c:1453-1457`) are unreachable.
- Checked PV vs HVM/PVH register and stack inspection (`show_registers`, `vcpu_show_registers`, `show_guest_stack`, `show_hvm_stack`, `vcpu_show_execution_state`): cleanly branched on `is_hvm_vcpu(v)` with appropriate VMCS/CR/segment handling.
- Checked FRED vs IDT differences in `read_registers()` (`traps.c:136`), `fatal_trap()` (`traps.c:1145`), and `fixup_exception_return()` (`traps.c:1222`): `read_registers()` and `fatal_trap()` account for FRED (`X86_CR4_FRED`), whereas `fixup_exception_return()` missed FRED's 64-bit augmented CS on the shadow stack (still present in upstream Xen 4.23-unstable `HEAD` after commit `08b7d5cfb2` replaced the loop with `BUG_ON(ptr[1] != regs->rip || ptr[2] != regs->cs)`).
- Leads produced: `LEAD X44-0090-01`.

## k. XSM checks
- No privileged hypercall/domctl/sysctl operations exist in `traps.c:1-1478` (Qubes also sets `CONFIG_XSM=n`, using dummy policy). `do_int3()` checks `curr->domain->debugger_attached` (`traps.c:1396`), which only dom0 can set via gdbsx domctl.
- Leads produced: none.

## l. Chunk XSA history check
Reviewed all 15 XSAs in `xsa-history.tsv` for `xen/arch/x86/traps.c`:
- **XSA-7 (`73db9f65daca`)**, **XSA-45 (`e2e6b7b627fe`)**, **XSA-54 (`365c95f7de78`)**, **XSA-67 (`0771faba1637`)**, **XSA-193 (`f3fa3abf3e61`)**: touched PV callback setup, CR3 switching, `XSETBV`, `OUTS`, and FS/GS base MSRs — all moved out of `traps.c` into `xen/arch/x86/pv/*` or outside lines 1–1478.
- **XSA-254**, **XSA-273**, **XSA-293**, **XSA-298**, **XSA-305**, **XSA-320**: speculative execution / XPTI / PV privilege / MMIO / L1TF / MDS mitigations in entry/PV/CPU paths; checked guest-access hardening (`__get_guest` masks pointers under `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS`) and `tss_page` page-alignment comment at `traps.c:80-84` (still intact).
- **XSA-260 (`75d6828bc214`)**, **XSA-265 (`17bf51297220`)**, **XSA-444 (`5d54282f984b`)**: `#DB` / DR handling (outside lines 1–1478; `handle_DB` starts later in `traps.c`).
- **XSA-451 (`91f5f7a91549`)**: directly touched `fixup_exception_return()` (`traps.c:1187-1290`), adding stub shadow-stack unwinding (`stub_ra`, `BUG_ON` checks, `wrss` shifting, and `incsspd`). Re-audited the entire XSA-451 fix and surrounding shadow-stack frame matching:
  - The XSA-451 stub recovery itself (`traps.c:1230-1274`) properly validates `primary_shstk`, `stub_ra`, and shifts `ptr[1]` (full 64-bit `%cs`/`csx` slot) to `ptr[2]` without truncating upper bits.
  - However, the surrounding shadow-stack frame matcher at `traps.c:1222` (`ptr[0] == regs->rip && ptr[1] == regs->cs`) was written for IDT mode (where the shadow-stack CS slot is zero-extended 16-bit CS) and was never updated when FRED support was added, creating a mismatch whenever FRED sets augmented CS bits (`sl` or `wfe`) in the shadow-stack frame.
- Leads produced: `LEAD X44-0090-01`.
