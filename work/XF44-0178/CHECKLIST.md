# Bug-Class Checklist — X44-0178

Chunk `X44-0178` (`r44`, class `G`, 900 lines, 10 functions):
- `xen/arch/x86/include/asm/cpufeature.h:1-368` (`cpu_has`, `boot_cpu_has`)
- `xen/arch/x86/include/asm/current.h:1-222` (`get_stack_page`, `get_cpu_info_from_stack`, `get_cpu_info`)
- `xen/arch/x86/include/asm/debugreg.h:1-143` (`x86_bp_width`)
- `xen/arch/x86/include/asm/desc.h:1-167` (`lgdt`, `lidt`, `lldt`, `ltr`)

## a. Sizes, counts, and indices from a guest
- Checked `cpufeature.h:21-23,107-115` (`cpufeat_word`, `cpufeat_bit`, `cpufeat_mask`, `cpu_has`, `boot_cpu_has`): unsigned division/modulo 32; all callers pass static `X86_FEATURE_*`/`X86_BUG_*` constants or build-checked `.altinstructions` entries (`alternative.c:329`, `alternative.h:73`).
- Checked `current.h:35-38,86-102,155-213` (`get_stack_page`, `get_cpu_info_from_stack`, `get_cpu_info`, `SHADOW_STACK_WORK`): unsigned mask/shift `(sp & (STACK_SIZE - 1)) >> PAGE_SHIFT` yields `0..7`; `SHADOW_STACK_WORK` checks `(val - ssp) >> 3` unsigned against `255` (`ja`) before `incsspq %q[val]`.
- Checked `debugreg.h:96,127-141` (`breakpoint_addr_ok`, `x86_bp_width`): sole caller `check_guest_io_breakpoint` (`pv/emul-priv-op.c:342,350`) loops `bp` over `0..3` (shift `18..30`), `& 3` returns `1/2/4/8`; `breakpoint_addr_ok` expands to `__addr_ok` excluding Xen's range and non-canonical addresses.
- Checked `desc.h:47-78,118-163` (`__fixup_guest_selector`, `guest_gate_selector_okay`, `_set_tssldt_desc`, `lgdt`, `lidt`, `lldt`, `ltr`): `check_descriptor` (`pv/descriptor-tables.c:243-244`) passes 16-bit unsigned `cs = a >> 16`; `_set_tssldt_desc` truncates `limit` to 16 bits (`& 0xFFFF`), and all callers bound `limit <= 0xFFFF` (`ldt_ents <= 8192` in `mm.c:3841` and `domain.c:1233`, TSS limit `< 0xFFFF`).
- Leads: none.

## b. Guest-controlled array indices without nospec
- Checked `cpufeature.h:109` (`info->x86_capability[cpufeat_word(feat)]`): indexed only by compile-time feature constants or static `.altinstructions` entries.
- Checked `current.h`, `debugreg.h`, `desc.h`: no guest-indexed array accesses (`_set_tssldt_desc` uses constant indices `[0]` and `[1]` on Xen's per-CPU GDT).
- Leads: none.

## c. Guest memory access, double fetches, and guest handles
- Checked all 900 lines across all four headers: no guest memory reads/writes, `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` usage.
- Leads: none.

## d. Locking, RCU, teardown races, and use after free
- Checked `cpufeature.h`: reads post-boot immutable `boot_cpu_data` / `current_cpu_data` / `host_cpu_policy`.
- Checked `current.h:86-102`: operates on the local pCPU stack; verified `wait.c:126,197` pins temporary vCPU affinity to the same pCPU so `attr_const` on `get_cpu_info()` cannot return a stale CPU pointer.
- Checked `debugreg.h:69-77,127-141`: local pCPU debug register instructions and pure arithmetic helper.
- Checked `desc.h:118-163`: `_set_tssldt_desc` clears Present (`desc[0].b = desc[1].b = 0`), issues `smp_wmb()`, rewrites base/limit, issues `smp_wmb()`, then enables Present; `lgdt`/`lidt`/`lldt`/`ltr` use `"memory"` clobbers on local pCPU state.
- Leads: none.

## e. Reference counts
- Checked all four headers: no page, domain, RCU, or grant reference-count operations.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked all 10 functions and macros: no error-return paths; `_set_tssldt_desc` (`desc.h:118-130`) keeps the descriptor non-present while updating both halves.
- Leads: none.

## g. Hypercall continuations and preemption
- Checked all four headers: no loops, continuations, or guest-controlled iteration counts.
- Leads: none.

## h. ASSERT-only checks, BUG/BUG_ON, domain_crash, and panic paths
- Checked `cpufeature.h`, `debugreg.h`, `desc.h`: none present.
- Checked `current.h:166-169,186,199-200`: `BUILD_BUG_ON(!ssaj_has_attr_noreturn(fn))` is compile-time; `SHADOW_STACK_WORK` (`CONFIG_XEN_SHSTK=y`) emits an inline `BUG()` (`BUGFRAME_bug`) if more than 255 shadow-stack slots need unwinding (`cmp $255, %[val]; ja`), protecting against `#DF` on CET hardware and not triggerable through `current.h` without an external deep-recursion defect.
- Leads: none.

## i. Uninitialized data copied to a guest
- Checked all four headers: no copies to guest memory; `struct cpuinfo_x86`, `struct cpu_info`, `struct desc_ptr`, and `seg_desc_t` are hypervisor-internal.
- Leads: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Checked against Qubes `xen/.config` (`CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_PV32` unset, `CONFIG_SHADOW_PAGING` unset, `CONFIG_XEN_SHSTK=y`, `CONFIG_XSM` unset).
- Checked `desc.h:23-35,47-77`: `is_pv_32bit_domain(d)` compiles to false under `!CONFIG_PV32`, enforcing RPL 3 and `FLAT_KERNEL_CS` for PV64 stub domains.
- Checked `debugreg.h:90-96,127-141`: `x86_bp_width` is reached only by PV64 stub domains (`pv/emul-priv-op.c:350`), not HVM/PVH guests.
- Checked `current.h:42-84,91-102`: `get_cpu_info` touches only the local pCPU; `get_cpu_current` (`asm/smp.h:76`) passes `stack_base[cpu]` from scheduler code.
- Leads: none.

## k. XSM checks
- Checked all 10 functions and macros: low-level internal helpers and register wrappers; privilege and XSM/dummy-policy boundaries live in their callers (`mm.c`, `pv/descriptor-tables.c`, `pv/emul-priv-op.c`, `traps-setup.c`).
- Leads: none.

## l. Chunk XSA history
- `cpufeature.h` (`XSA-254, 273, 293, 297, 305, 435, 452, 456, 469, 471, 525`): verified existing `cpu_has_*` feature macros are intact in `r44`; post-4.22.0 `XSA-525` (`d44b131ce954`) adds `cpu_has_tsa_fill_no` for `spec_ctrl.c` (upstream backport outside this header's logic).
- `current.h` (`XSA-297, 348, 455, 456`): verified `verw_sel`, `scf`, `switch_stack_and_jump` (`noreturn` check), and `reset_stack_and_call_ind` (`INDIRECT_CALL` with callee-saved `"b"` constraint) are intact in `r44`.
- `debugreg.h` (`XSA-12, 260, 444`): verified `DR_STATUS_RESERVED_ONE` (`0xffff0ff0UL`), `x86_adj_dr6/7_rsvd` declarations, and `breakpoint_addr_ok(a) __addr_ok(a)` are intact in `r44`.
- `desc.h` (`XSA-516`): verified `NR_RESERVED_GDT_PAGES = 1` and `LAST_RESERVED_GDT_BYTE` match; upstream `288fb615858e` only added a comment in `desc.h` (functional change is in `pv/mm.c`/`config.h`).
- Leads: none.
