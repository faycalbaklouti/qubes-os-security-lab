# Bug-Class Checklist — Chunk X43-0054 (r43)

Files covered:
- `xen/arch/x86/include/asm/cpufeature.h:1-301`
- `xen/arch/x86/include/asm/desc.h:1-243`
- `xen/arch/x86/include/asm/domain.h:1-807`
- `xen/arch/x86/include/asm/invpcid.h:1-67`

## a. Sizes, counts, and indices from a guest
- `cpufeature.h:13-15,46-54`: Checked `cpufeat_word(idx)`, `cpufeat_bit(idx)`, `cpufeat_mask(idx)`, `cpu_has()`, and `boot_cpu_has()`. All callers pass compile-time `X86_FEATURE_*` / `X86_BUG_*` constants (or static `__alt_instructions` entries in `alternative.c:300`) with unsigned division/modulo (`% 32`, `_AC(1, U) << ...`), within `NCAPINTS * 32` bits.
- `desc.h:10-43,50-57,72-77,194-206`: Checked GDT/LDT size and selector macros (`NR_RESERVED_GDT_*`, `LAST_RESERVED_GDT_*`, `TSS_SELECTOR`, `LDT_SELECTOR`, `__fixup_guest_selector`, `guest_gate_selector_okay`, `_set_tssldt_desc`). In `guest_gate_selector_okay(d, sel)`, `pv/descriptor-tables.c:246` passes `unsigned int cs = a >> 16` (`0..0xffff`), rejecting all Xen reserved GDT slots (`>= FIRST_RESERVED_GDT_ENTRY`) except `FLAT_KERNEL_CS` (`0xe033`, DPL 3) / `FLAT_COMPAT_KERNEL_CS`. In `_set_tssldt_desc`, `limit` is truncated to 16 bits (`(u32)(limit) & 0xFFFF`); callers bound LDT entries to `<= 8192` (`mm.c:3844`, `domain.c:1181`), so `ents * 8 - 1 <= 0xffff`, and TSS limit is `sizeof(struct tss64) - 1` (`103`).
- `domain.h:44-46,220-224,508-513,576,612-617,700-703,724-770`:
  - `MAPHASH_HASHFN(pfn)` masks by `MAPHASH_ENTRIES - 1` (`7`), matching `hash[8]`.
  - `paging_domain.preempt.log_dirty` bitfields sum to `40 + 9 + 9 = 58 <= 64` bits.
  - `gdt_ldt_pt_idx(v)` and `pv_gdt_ptes(v)` / `pv_ldt_ptes(v)` use `GDT_LDT_VCPU_SHIFT = 5` (`32` pages/vCPU: 16 GDT + 16 LDT), indexing within the 512-entry L1 table allocated per 16 vCPUs in `pv/domain.c:305-311`.
  - `async_exception_state(t)` indexes `async_exception_state[(t)-1]` (size `VCPU_TRAP_LAST = 2`); `pv/iret.c:31-49` only sets/reads bits `1 << VCPU_TRAP_NMI` (1) and `1 << VCPU_TRAP_MCE` (2), checking `trap > VCPU_TRAP_LAST`.
  - `pv_inject_hw_exception` / `pv_inject_sw_interrupt` pass `unsigned int vector` into `int16_t event.vector`, read as `uint8_t` in `pv_inject_event()` (`pv/traps.c:27,48`) to index the 256-entry `trap_ctxt[]`. All hardware exception callers pass CPU `entry_vector` (`< 32`) or `X86_EXC_*` constants; `pv_emulate_sw_interrupt` (`pv/emul-priv-op.c:1423`) extracts `uint8_t vector = regs->error_code >> 3` (`0..255`).
  - `alloc_vcpu_guest_context()` allocates compile-time constant `sizeof(struct vcpu_guest_context)`.
- `invpcid.h:11-55`: Checked `invpcid()` bitfields (`pcid:12`, `reserved:52`, `addr:64`, total 128 bits) and `type` (`0..3`). All callers pass compile-time constants for `pcid` (`PCID_PV_*`, values `0..3`) and `type` (`X86_INVPCID_*`, values `0..3`). Guest-supplied `addr` reaching `invpcid_flush_one` via `flushtlb.c:219-224` is validated as 48-bit canonical by `is_canonical_address()` (`mm.c:6663`) or `__addr_ok()` (`mm.c:3790,3805`, `pv/mm.c:29` via `map_guest_l1e`), preventing non-canonical `#GP` in `INVPCID`.
- Leads produced: none.

## b. Guest-controlled array indices without array_index_nospec() / evaluate_nospec()
- `cpufeature.h:48`: `info->x86_capability[cpufeat_word(feat)]` — `feat` is never guest-controlled.
- `domain.h:45`: `MAPHASH_HASHFN(pfn)` masks with `& 7` (exact array size 8).
- `domain.h:508-513`: `gdt_ldt_l1tab[gdt_ldt_pt_idx(v)]` uses `v->vcpu_id` (hypervisor-allocated vCPU index, not a raw guest index).
- `domain.h:616`: `async_exception_state[(t)-1]` uses `trap` in `{1, 2}` from hypervisor `async_exception_mask`.
- `desc.h`, `invpcid.h`: no array indexing on guest values.
- Leads produced: none.

## c. Guest memory double fetch and guest_handle_* / copy_*_guest usage
- Checked all 4 headers for guest-memory accesses and handle declarations.
- `domain.h:574,669`: Declares `XEN_GUEST_HANDLE(uint8) iobmp` and `XEN_GUEST_HANDLE(vcpu_time_info_t) time_info_guest`; no dereferences or `copy_*_guest` calls occur inside the four headers.
- `domain.h:700-708`: `alloc_vcpu_guest_context()` callers (`common/domain.c:1698`, `common/domctl.c:613-617`) use checked `copy_from_guest()` into the fresh private `vmalloc()` buffer once before validation and free it on every exit path.
- Leads produced: none.

## d. Locking, RCU, teardown races, and use-after-free
- `desc.h:141-206,221-239`: Checked `_write_gate_lower` (single 64-bit store to `volatile idt_entry_t *`), `_set_gate` and `_set_tssldt_desc` (clear present bit, `smp_wmb()`, rewrite fields, `smp_wmb()`, re-enable present bit), and `lgdt`/`lidt`/`lldt`/`ltr` (`"memory"` clobbers preventing reordering past descriptor writes).
- `domain.h:22-24`: Checked `is_hvm_pv_evtchn_domain(d)` and its callers (`physdev.c:102`, `hvm/irq.c:318`). Note (cross-chunk): `is_hvm_pv_evtchn_domain(d)` accurately checks current `callback_via_type == HVMIRQ_callback_vector || vcpu[0]->arch.hvm.evtchn_upcall_vector`, while `xen/arch/x86/hvm/irq.c:hvm_set_callback_via()` (outside this chunk, already tracked as `X44-0040-04` in `XV-005`) allows switching `callback_via_type` away from vector callbacks after `physdev_hvm_map_pirq()`, causing recursive `d->arch.hvm.irq_lock` re-entry in `hvm_set_callback_irq_level()`. No defect in `domain.h` itself.
- `domain.h:695-696`: Checked the XSA-552 prototype `update_vcpu_time_handle()` added by patch 514 (implementation lives in `xen/arch/x86/domain.c:1585-1608`, outside this chunk).
- `invpcid.h:20-30`: `asm volatile` has `"memory"` clobber, ensuring `desc` initialization completes before `invpcid` executes.
- Leads produced: none.

## e. Reference counts
- Checked all 21 functions and macros in the 4 headers for page, domain, RCU, or grant reference manipulation.
- None of the 4 headers directly acquire or release page, domain, RCU, or grant references.
- `alloc_vcpu_guest_context()` / `free_vcpu_guest_context()` (`domain.h:700-708`): checked all callers (`common/domain.c:1695-1708`, `common/domctl.c:608-634`); every error and success path frees the allocated `vmalloc()` buffer once.
- Leads produced: none.

## f. Error paths leaving state half-updated
- None of the 21 functions have multi-step state mutations with intermediate error returns.
- `_write_gate_lower` performs a single 64-bit write; `_set_gate_lower` and `_update_gate_addr_lower` prepare a local `idt_entry_t` and commit via `_write_gate_lower`; `pv_inject_*` construct a stack-local `struct x86_event` and call `pv_inject_event()`; `invpcid*` prepare a stack-local `desc` and issue a single `invpcid` instruction; `alloc_vcpu_guest_context()` returns `NULL` on failure with no side effects.
- Leads produced: none.

## g. Hypercall continuations and preemption
- None of the 21 functions contain loops, unbounded work, or continuation logic.
- `alloc_vcpu_guest_context()` (`domain.h:700`) is called from `VCPUOP_initialise` (`default_initialise_vcpu`) and `XEN_DOMCTL_setvcpucontext`; allocation is a single fixed-size `vmalloc(sizeof(struct vcpu_guest_context))` (~5 KB) freed before returning (and `XEN_DOMCTL_setvcpucontext` frees `c.nat` at `domctl.c:634` even when `arch_set_info_guest` returns `-ERESTART`).
- Leads produced: none.

## h. ASSERT()-only checks, BUG(), BUG_ON(), domain_crash(), and panic() paths
- `desc.h:144`: `_write_gate_lower()` has `ASSERT(gate->b == new->b)` (compiled out in release build `CONFIG_DEBUG=n`). Only built caller is `_set_gate_lower()` from `play_dead()` (`domain.c:116`), where `idte.b` is initialized directly from `gate->b` (`desc.h:168`), so the invariant holds unconditionally and is unreachable by guests.
- `domain.h:720`: `pv_inject_event()` stub has `ASSERT_UNREACHABLE()`, in the `#else` branch of `#ifdef CONFIG_PV`, not compiled because `CONFIG_PV=y`.
- Checked `pv_inject_event()` invariants (`pv/traps.c:31-45`) as called from `pv_inject_{hw_exception,DB,page_fault,sw_interrupt}`: `pv_inject_DB`, `pv_inject_page_fault`, and `pv_inject_sw_interrupt` hardcode matching `vector`, `type`, and `error_code` (`X86_EVENT_NO_EC` for `#DB` and SW interrupts). `pv_inject_hw_exception` callers pass matching `X86_EVENT_NO_EC` or hardware/emulated error codes for exceptions with error codes (`#GP`, `#NP`, `#TS`, `#SS`).
- `invpcid.h:22`: `INVPCID` raises `#GP(0)` (host crash) if `type > 3`, `desc.reserved != 0`, `type == 0` with non-canonical `addr`, or `CR4.PCIDE == 0` with `pcid != 0`. Verified all four conditions across every built caller: `type` is constant `0..3` (zero-extended into `%q[type]`), `desc.reserved` is zeroed by designated initializer, `addr` is canonical-checked (`is_canonical_address` / `__addr_ok`), and `invpcid_flush_one` (`flushtlb.c:219-224`) only runs when `read_cr4() & X86_CR4_PCIDE` is set (`invpcid_flush_all` and `invpcid_flush_all_nonglobals` use `pcid = 0`).
- Leads produced: none.

## i. Uninitialized data copied to a guest
- `domain.h:700-703`: `alloc_vcpu_guest_context()` uses `vmalloc()` (uninitialized), NOT `vzalloc()`. Verified every caller: `default_initialise_vcpu()` (`common/domain.c:1695`) and `XEN_DOMCTL_setvcpucontext` (`common/domctl.c:608`) only copy FROM guest into `ctxt` and never copy `ctxt` back to the guest (`XEN_DOMCTL_getvcpucontext` at `common/domctl.c:792` uses `xzalloc()` instead).
- `domain.h:724-770`: `pv_inject_{hw_exception,DB,page_fault,sw_interrupt}` use designated initializers so all remaining struct fields (including `insn_len` and union members) are zero-initialized; the struct is consumed internally by `pv_inject_event()` and never copied raw to a guest.
- `invpcid.h:18`: `desc = { .pcid = pcid, .addr = addr }` zero-initializes `reserved:52` and is only read by the CPU `invpcid` instruction.
- Leads produced: none.

## j. 32-bit compat translation; PV vs HVM vs PVH differences; other vCPUs' state
- `CONFIG_PV32` is unset (`# CONFIG_PV32 is not set`) and `CONFIG_SHADOW_PAGING` is unset (`# CONFIG_SHADOW_PAGING is not set`) in Qubes r43 `xen/.config`; `CONFIG_COMPAT=y` is enabled (for compat HVM hypercalls).
- `desc.h:47-57,72-77`: With `CONFIG_PV32=n`, `is_pv_32bit_domain(d)` is always false, so `GUEST_KERNEL_RPL(d)` is always 3 and `guest_gate_selector_okay` allows only guest GDT slots `< FIRST_RESERVED_GDT_ENTRY`, `FLAT_KERNEL_CS`, or LDT selectors.
- `domain.h:533-539`: Union of `syscall_callback_eip` (PV64) with `{event_callback_cs, failsafe_callback_cs}` (PV32); all accesses to `event_callback_cs`/`failsafe_callback_cs` are gated on `is_pv_32bit_domain` / `#ifdef CONFIG_PV32` (`pv/callback.c:194`, `domain.c:1171,1315`, `domctl.c:1470`).
- `domain.h:700-708,724-770`: `alloc_vcpu_guest_context` / `free_vcpu_guest_context` via `VCPUOP_initialise` and all `pv_inject_*` functions are PV-only (`arch_initialise_vcpu` handles HVM/PVH with a stack-local `struct vcpu_hvm_context` at `arch/x86/domain.c:1533-1544`), so only PV64 stub domains reach them under Qubes defaults; HVM/PVH guests do not.
- `domain.h:772-789`: `arch_vm_assist_valid_mask(d)` restricts HVM/PVH guests to `VMASST_TYPE_runstate_update_flag` only, while PV64 gets `PV64_VM_ASSIST_MASK`.
- Leads produced: none.

## k. XSM checks (stub domain and driver domain privilege boundaries)
- None of the 4 headers perform privileged operations directly without upstream XSM checks in callers:
  - `alloc_vcpu_guest_context` via `XEN_DOMCTL_setvcpucontext` is gated by `xsm_domctl(XSM_OTHER, d, op)` (`common/domctl.c:568`); via `VCPUOP_initialise` it operates only on `current->domain`'s own uninitialized vCPU (`common/domain.c:1853-1861`).
  - `lgdt`/`lldt`/`invpcid*`/`pv_inject_*` operate strictly on the calling vCPU's/domain's own descriptor tables, TLB entries, or exception bounce state.
  - `is_hvm_pv_evtchn_domain` in `physdev_map_pirq` (`physdev.c:96-106`) applies only when `d == current->domain && is_hvm_domain(d) && has_pirq(d)` (self-only; stub domains acting on a target hit `xsm_map_domain_pirq(XSM_DM_PRIV, d)` at line 108).
- Leads produced: none.

## l. Chunk's own XSA history
- `cpufeature.h` (XSA-254, 273, 293, 297, 305, 435, 452, 456, 469, 471, 525): All historical XSA commits in this header only added `cpu_has_*` feature/mitigation macros (most recently Qubes patch `0506` / XSA-525 adding `cpu_has_tsa_fill_no` at line 230 for AMD Zen5 TSA-Fill). Verified `cpufeature.h:230`, `cpufeatureset.h:377`, and `spec_ctrl.c:544,1632-1652`: `X86_FEATURE_TSA_FILL_NO` is synthesized only for AMD family `< 0x1a` (Zen4 and older) when not virtualized, and `/*A` exposes it to guests only when set on host. No missing or inverted feature macro found in `cpufeature.h`.
- `desc.h` (XSA-516): XSA-516 (`288fb615858e`, `x86/pv: map each vCPU's root page table in its per-domain area`, >5 TiB RAM XPTI directmap truncation) only updated a block comment in `desc.h:6-18` documenting GDT page 15 reuse; the actual code fix lives in `entry.S` / `pv/domain.c` / `mm.c` / `config.h` (note: `r43` 4.19.6-9 does not include XSA-516, as checked in `meta/r43/patches.tsv` and `grep PV_EFF_ROOT_PT_PAGE`, though `desc.h` itself has no buggy code for it). Checked `desc.h` GDT/LDT constants and selector validation macros (`guest_gate_selector_okay`, `__fixup_guest_selector`) for analogous boundary errors; none found.
- `domain.h` (XSA-45, 67, 77, 97, 173, 240, 267, 273, 293, 299, 348, 397, 404, 407, 455, 494, 534, 552): Historical XSAs touching `domain.h` added or updated struct fields (`scf`, `pv.xpti`, `pv.pcid`, `pv.check_l1tf`, `time_guest_area`, `old_guest_table_partial`, etc.) or prototypes (Qubes patch `0514` / XSA-552 added the `update_vcpu_time_handle()` declaration at lines 695-696). Checked `struct arch_domain`, `struct pv_domain`, `struct pv_vcpu`, `struct arch_vcpu`, and the 7 inline helpers in `domain.h` for similar races, missing fields, or uninitialized context leaks; none found in `domain.h`.
- `invpcid.h`: No historical XSAs. Checked all 5 inline functions for `#GP`-triggering operand bugs (non-canonical `addr`, non-zero reserved bits, `type > 3`, `pcid != 0` without `CR4.PCIDE`); none found.
- Leads produced: none.
