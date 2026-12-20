# Bug-Class Checklist — X44-0085

Chunk: `X44-0085` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` `9b0525df4bcc`) | class `G` | 1,421 lines | 42 functions
Files:
- `xen/arch/x86/pv/callback.c:1-489` (14 functions: 8 clean, 6 not-built)
- `xen/arch/x86/pv/descriptor-tables.c:1-346` (9 functions: 7 clean, 2 not-built)
- `xen/arch/x86/pv/domain.c:1-586` (19 functions: 11 clean, 7 unreachable, 1 not-built)

Qubes OS defaults verified in `/srv/lanes/xenwave/trees/r44/xen/.config`:
`CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_HYPFS=y`, `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`, `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`, `CONFIG_SPECULATIVE_HARDEN_LOCK=y`; `CONFIG_PV32`, `CONFIG_PV_LINEAR_PT`, `CONFIG_SHADOW_PAGING`, `CONFIG_XSM`, `CONFIG_DEBUG` are all unset.

## Scope & Reachability Check (`scope.tsv` vs Code)

`scope.tsv` classifies all three files as `G` with reachability note `"PV exception, privileged-op, descriptor and callback handling; the stub domains of HVM qubes are PV64"`.

- **`xen/arch/x86/pv/callback.c`**: Accurate. `xen/include/hypercall-defs.c:231-268` routes `set_trap_table`, `set_callbacks`, `nmi_op`, and `callback_op` only for PV (`pv64` -> `do_*`, `hvm32`/`hvm64` -> `-`). Only PV64 domains (dom0 and HVM PV64 stub domains) reach the 8 built functions; the 6 `compat_*` functions are compiled out (`#ifdef CONFIG_PV32`).
- **`xen/arch/x86/pv/descriptor-tables.c`**: Accurate. `hypercall-defs.c:233,243` routes `set_gdt` and `update_descriptor` only for PV (`pv64` -> `do_*`, `hvm32`/`hvm64` -> `-`). PV64 stub domains also reach `pv_set_gdt` via `VCPUOP_initialise` -> `arch_set_info_guest`, `pv_destroy_ldt` via `MMUEXT_SET_LDT` / `new_guest_cr3`, and `validate_segdesc_page` / `check_descriptor` on `PGT_seg_desc_page` promotion. The 2 `compat_*` functions are compiled out (`#ifdef CONFIG_PV32`).
- **`xen/arch/x86/pv/domain.c`**: Accurate at the file level. PV64 stub domains directly reach `pv_fixup_guest_cr4` and `pv_make_cr4` (via `mov %cr4` emulation in `pv/emul-priv-op.c:844-845` and `VCPUOP_initialise`), plus `toggle_guest_mode`, `_toggle_guest_pt`, and `toggle_guest_pt` (via `do_iret`, `create_bounce_frame`, `load_segments` failsafe, `guest_io_okay`, and `guest_get_eff_kern_l1e`). The remaining functions are boot-only `__init` (`parse_pv`, `opt_pcid_init`, `pge_init`, `xpti_pcid_enabled`), dom0-only (`parse_pcid` gated by `xsm_hypfs_op(XSM_PRIV)`, plus domain/vCPU lifecycle hooks `pv_domain_initialise`/`destroy`, `pv_vcpu_initialise`/`destroy`, `pv_create_gdt_ldt_l1tab`/`destroy`), statically dead under `!CONFIG_PV32` (`setup_compat_l4`, `release_compat_l4`), or compiled out (`switch_compat`). Neither HVM nor PVH guests reach any code in this chunk.

## Bug-Class Pass (a–l)

### a. Sizes, counts, indices, overflow, truncation, signedness, off-by-one, missing upper bounds
- **Checked**:
  - `callback.c:17-41,51-130,132-168,429-452`: `cmd` and `type` values use strict switch allowlists returning `-ENOSYS`/`-EINVAL`; `X86_EXC_NMI` (2) is a fixed constant `< X86_IDT_VECTORS` (256).
  - `callback.c:340-383` (`do_set_trap_table`): `cur.vector` is `uint8_t` (0..255), indexing `dst` allocated as `X86_IDT_VECTORS` (256) entries (`pv/domain.c:353`, `BUILD_BUG_ON` at `pv/domain.c:351`). `guest_handle_add_offset(traps, 1)` can wrap `0xfffffffffffffff0 -> NULL` on a guest-chosen pointer at the very top of 64-bit VA space; if preempted at that iteration, the continuation sees a NULL handle and clears only the calling vCPU's own `trap_ctxt` (equivalent to calling `set_trap_table(NULL)` directly, no security impact).
  - `descriptor-tables.c:21-48` (`pv_destroy_ldt`): fixed loop `i < 16` matches the 16-page per-vCPU LDT slot (`1 << (GDT_LDT_VCPU_SHIFT - 1)`).
  - `descriptor-tables.c:50-71` (`pv_destroy_gdt`): fixed loop `i < FIRST_RESERVED_GDT_PAGE` (14) matches `v->arch.pv.gdt_frames[FIRST_RESERVED_GDT_PAGE]`.
  - `descriptor-tables.c:73-139` (`pv_set_gdt`, `do_set_gdt`): `DIV_ROUND_UP(entries, 512)` is computed on unsigned `entries` (wraps if `entries > UINT_MAX - 511`), but both functions check `if ( entries > FIRST_RESERVED_GDT_ENTRY ) return -EINVAL;` (`entries > 7168`) before using `nr_frames`. Thus `nr_frames` is strictly bounded to `0..14 <= ARRAY_SIZE(frames) (16)` and `<= FIRST_RESERVED_GDT_PAGE (14)`.
  - `descriptor-tables.c:188-271` (`check_descriptor`): `cs = a >> 16` (`0..0xffff`), `(cs >> 3) < FIRST_RESERVED_GDT_ENTRY` (7168) cannot overflow; `dpl = (b >> 13) & 3`.
  - `descriptor-tables.c:273-286` (`validate_segdesc_page`): fixed loop `i < 512` (512 * 8 = `PAGE_SIZE`).
  - `descriptor-tables.c:288-336` (`do_update_descriptor`): `IS_ALIGNED(gaddr, sizeof(d))` enforces 8-byte alignment, so `(gaddr & ~PAGE_MASK)` is in `0..4088`, keeping the 8-byte write within the mapped page. `gaddr_to_gfn(gaddr)` shifts right by `PAGE_SHIFT` and is validated by `mfn_valid()` inside `get_page_from_gfn()`.
  - `domain.c:62-73,79-115,314-326,351-354`: `opt_pcid_2_string[][7]` fits `"noxpti\0"` (7 bytes); `gdt_ldt_l1tab` is one 4 KiB page (512 L1 pointers * 16 vCPUs/L1 = 8192 = `MAX_VIRT_CPUS`); `trap_ctxt` allocation has `BUILD_BUG_ON` against `PAGE_SIZE`.
- **Found**: No defects.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- **Checked**:
  - `callback.c:370` (`do_set_trap_table`): `&dst[cur.vector]` uses `uint8_t cur.vector` (0..255) on a 256-entry array with no bounds branch to mispredict.
  - `descriptor-tables.c:125-128` (`do_set_gdt`): `entries > FIRST_RESERVED_GDT_ENTRY` guards `copy_from_guest(frames, frame_list, nr_frames)`, which writes into stack array `frames[16]` (no speculative Xen-memory read leaked to guest; `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y` masks the guest pointer, and `domain_lock()` at line 131 issues an `lfence` via `CONFIG_SPECULATIVE_HARDEN_LOCK=y` before `pv_set_gdt` iterates `frames[i]`).
  - `descriptor-tables.c:302,324` (`do_update_descriptor`): `(gaddr & ~PAGE_MASK)` is bit-masked to `0..4095` within the guest's own page; `get_page_from_gfn` validates ownership.
  - `domain.c:72,112`: `opt_pcid` is boot/dom0-only enum `0..3`.
- **Found**: No missing `array_index_nospec()` / `evaluate_nospec()` gadgets on guest-controlled indices.

### c. Double fetch, use after check without private copy, guest memory copy helpers
- **Checked**:
  - All guest copies in built code use checked `copy_from_guest()` into private stack variables (`callback.c:143,155,356,438`; `descriptor-tables.c:128`). No `__copy_*` calls exist in built code (only in `#ifdef CONFIG_PV32` `compat_set_gdt`, where `guest_handle_okay` precedes it).
  - `callback.c:37` (`register_guest_nmi_callback`) reads `arch_get_nmi_reason(d)` from guest-writable `shared_info` once to decide whether to set `curr->arch.nmi_pending = true`; no TOCTOU hazard.
  - `descriptor-tables.c:273-286` (`validate_segdesc_page`) runs only inside `validate_page()` while `_get_page_type()` holds the exclusive validation lock (`PGT_seg_desc_page | 1`, `!PGT_validated`), after zeroing `PGT_writable_page` refs and flushing stale writable TLBs (`arch/x86/mm.c:3025-3055`).
  - `descriptor-tables.c:288-336` (`do_update_descriptor`) takes `desc` by value into local `seg_desc_t d`, validates/fixes up `d`, then performs a single atomic 8-byte aligned store `ACCESS_ONCE(entry->raw) = d.raw`.
- **Found**: No double-fetch or unchecked guest-copy bugs.

### d. Locking, lock order, RCU, teardown races, UAF
- **Checked**:
  - `callback.c`: all built functions operate exclusively on `current` (`curr->arch.pv.*`, `curr->arch.nmi_pending`). Concurrent inspection by domctl (`arch_get_info_guest`) pauses the vCPU; NMI delivery (`send_guest_trap`) only sets `nmi_pending` and never reads `trap_ctxt` asynchronously.
  - `descriptor-tables.c:131-136` (`do_set_gdt`): serializes `pv_set_gdt` + `flush_tlb_local()` under `domain_lock(curr->domain)`, matching `VCPUOP_initialise` (`common/domain.c:2006`).
  - `descriptor-tables.c:50-71` (`pv_destroy_gdt`): drops `put_page_and_type` at line 66 before writing `zero_l1e` at line 67 (reverse of `pv_destroy_ldt` lines 39/44). Verified safe: `v == current || !vcpu_cpu_dirty(v)`; `pl1e` is strictly per-vCPU (`GDT_VIRT_START(v)`); while `v == current` executes in Xen Ring 0 it never references guest GDT slots `0..13` (only Xen's reserved slot 14); `zero_l1e` (or new GDT PTEs) is written before returning and `do_set_gdt` runs `flush_tlb_local()` (which invokes `invpcid_flush_all_nonglobals()` under PCID) before returning to Ring 3; additionally any other vCPU changing the freed page's type in `_get_page_type` triggers a cross-CPU TLB flush via `d->dirty_cpumask`.
  - `descriptor-tables.c:288-336` (`do_update_descriptor`): concurrent `do_update_descriptor` vs type transitions (`PGT_seg_desc_page` <-> `PGT_writable_page` / `PGT_l*_page_table`) are serialized by atomic `cmpxchg` in `_get_page_type`; concurrent `do_update_descriptor` calls on the same validated `PGT_seg_desc_page` perform atomic aligned 64-bit stores of validated descriptors.
  - `domain.c:418`: `ACCESS_ONCE(opt_pcid)` safely reads runtime-modifiable `opt_pcid` (both writer `parse_pcid` and reader `pv_domain_initialise` are dom0-only).
  - `domain.c:454-566` (`_toggle_guest_pt`, `toggle_guest_mode`): operates strictly on `current` (local CPU state, `v->arch.flags`, `v->arch.cr3`, `MSR_GS_BASE`/`MSR_SHADOW_GS_BASE`, per-CPU `cpu_info->pv_cr3`/`root_pgt_changed`). Ring 0 interrupts under both IDT and FRED (`entry_FRED_R0`/`erets`) do not swap GS or use `pv_cr3` and never schedule before returning to the interrupted Ring 0 instruction.
- **Found**: No locking, RCU, or UAF defects.

### e. Reference counts (`get_page`/`put_page`, type refs, allocations)
- **Checked**:
  - `pv_destroy_ldt` (`descriptor-tables.c:34-45`): drops one `put_page_and_type` per present LDT PTE, matching `pv_map_ldt_shadow_page` (`pv/mm.c:80-88`).
  - `pv_destroy_gdt` (`descriptor-tables.c:63-66`): drops one `put_page_and_type` per present non-`zero_mfn` GDT PTE (`zero_page` cannot be owned by a guest).
  - `pv_set_gdt` (`descriptor-tables.c:85-113`): acquires `get_page_and_type` for `0..nr_frames-1`; `fail:` unwinds `while ( i-- > 0 ) put_page_and_type(...)` cleanly; acquires new refs before calling `pv_destroy_gdt(v)` (safe even when old and new GDTs share MFNs or duplicate an MFN across slots).
  - `do_update_descriptor` (`descriptor-tables.c:302-335`): acquires 1 page ref (`get_page_from_gfn`) and 1 type ref (`get_page_type`); releases type ref at 328 on success and page ref at `out:` (333) on every path after line 302.
  - `pv_vcpu_initialise`/`destroy` and `pv_domain_initialise`/`destroy` (`domain.c:328-446`): `gdt_ldt_l1tab`, `cpuidmasks`, `trap_ctxt`, and perdomain mappings are cleanly unwound on every failure path (`XFREE` and `FREE_XENHEAP_PAGE` are NULL-safe; `destroy_perdomain_mapping` only clears this vCPU's L1 entries without freeing the shared L1 table).
- **Found**: No refcount leaks, underflows, or double-frees.

### f. Error paths leaving state half-updated
- **Checked**:
  - `callback.c:170-192` (`do_set_callbacks`): ignores return values of `register_guest_callback`; non-canonical addresses are rejected without modifying their callback field, while canonical ones update normally (legacy PV ABI, guest-owned state only).
  - `callback.c:340-383` (`do_set_trap_table`): a non-canonical address or `-EFAULT` on entry `k` leaves validated entries `0..k-1` installed in `curr->arch.pv.trap_ctxt` (guest-owned state, all installed entries validated).
  - `descriptor-tables.c:73-114` (`pv_set_gdt`): atomic rollback; old GDT is only destroyed after all new frames pass validation and ref acquisition.
  - `descriptor-tables.c:273-286` (`validate_segdesc_page`): partial in-place fixup of entries `0..k-1` on failure at entry `k` leaves `PGT_validated` unset so the page cannot be used as `PGT_seg_desc_page`.
  - `domain.c:340-378,394-446`: `pv_vcpu_initialise` and `pv_domain_initialise` invoke `pv_vcpu_destroy` and `pv_domain_destroy` respectively on partial failure.
- **Found**: No security-relevant half-updated error states.

### g. Hypercall continuations and preemption
- **Checked**:
  - `callback.c:374-379` (`do_set_trap_table`): checks `hypercall_preempt_check()` on every iteration and emits `hypercall_create_continuation(__HYPERVISOR_set_trap_table, "h", traps)` with advanced handle `traps`. Cannot starve pCPU.
  - `descriptor-tables.c:116-139` (`do_set_gdt`): bounded to `<= 14` frames (`<= 7168` descriptors in `validate_segdesc_page`).
  - `descriptor-tables.c:288-336` (`do_update_descriptor`), `callback.c:132-192,429-452`: O(1) per call (at most 512 descriptors if promoting an unvalidated segdesc page).
- **Found**: No unbounded loops or continuation bugs.

### h. Release-mode missing `ASSERT()`, reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- **Checked**:
  - Zero `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls in all 1,421 lines.
  - All 9 `ASSERT*()` statements (`descriptor-tables.c:27,29,42,43,57,80`; `domain.c:345,436,460,520`) check internal hypervisor invariants (`!in_irq()`, `!vcpu_cpu_dirty`, page type/owner after prior validation, `!is_idle_domain`, internal `opt_pcid` enum, `local_irq_is_enabled()`, `!is_pv_32bit_vcpu`). Specifically verified `ASSERT(local_irq_is_enabled())` at `domain.c:460`: every caller (`do_iret`, `create_bounce_frame`, `load_segments`, `guest_io_okay`, `handle_ldt_mapping_fault` behind `fixup_page_fault`'s `!(regs->eflags & X86_EFLAGS_IF)` gate at `traps.c:1689`) runs with interrupts enabled.
  - All 3 `BUILD_BUG_ON()` statements (`domain.c:161,239,351`) are compile-time checks.
- **Found**: No release-only validation gaps or guest-reachable crash assertions.

### i. Uninitialized data copied to guest
- **Checked**:
  - None of the three files calls `copy_to_guest`, `__copy_to_guest`, or `put_guest`.
  - In `callback.c:356,370`, `do_set_trap_table` copies all 16 bytes of `struct trap_info` (including 4 padding bytes) from the guest into `cur` and then into `dst[cur.vector]`, so no Xen stack bytes enter `trap_ctxt`.
  - `_toggle_guest_pt` (`domain.c:507-512`) only invokes `update_runstate_area` and `update_secondary_system_time` (in `common/domain.c` and `arch/x86/time.c`).
- **Found**: No uninitialized-memory information leaks.

### j. 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- **Checked**:
  - `CONFIG_PV32` is unset in Qubes `.config`: all 9 `#ifdef CONFIG_PV32` functions (`compat_register_guest_callback`, `compat_unregister_guest_callback`, `compat_callback_op`, `compat_set_callbacks`, `compat_set_trap_table`, `compat_nmi_op`, `compat_set_gdt`, `compat_update_descriptor`, `switch_compat`) are not built, and `setup_compat_l4` / `release_compat_l4` are statically dead behind constant-false `is_pv_32bit_*()`.
  - HVM and PVH guests cannot reach any hypercall or execution path in these three files; only PV64 guests (dom0 and HVM stub domains) do.
  - Other vCPUs: all guest-reachable paths in `callback.c`, `do_set_gdt`, `do_update_descriptor`, `pv_fixup_guest_cr4`, `pv_make_cr4`, and `toggle_guest_*` act only on `current` (except `pv_set_gdt` from `VCPUOP_initialise`, which acts on an uninitialized down vCPU under `domain_lock`).
- **Found**: No compat, mode-confusion, or cross-vCPU bugs.

### k. XSM checks (stub domain / driver domain privilege boundaries)
- **Checked**:
  - Every guest-reachable hypercall in `callback.c` and `descriptor-tables.c` operates strictly on `current` / `current->domain` with no foreign-domain argument.
  - `register_guest_nmi_callback` (`callback.c:17-41`) allows any PV64 guest (not only dom0, despite the stale comment in `public/nmi.h:39`), but only modifies `current->arch.pv.trap_ctxt[X86_EXC_NMI]` and can only self-assert `current->arch.nmi_pending` on its own vCPU 0 from its own `shared_info->arch.nmi_reason`; hardware NMIs are still routed only to `hardware_domain`.
  - `parse_pcid` (`domain.c:79-115`) is reachable at runtime only via `do_hypfs_op`, which enforces `xsm_hypfs_op(XSM_PRIV)` (`common/hypfs.c:687`, dom0-only under dummy XSM).
  - `pv_domain_initialise`/`destroy` and `pv_vcpu_initialise`/`destroy` are reachable only via dom0 `DOMCTL` (`xsm_domctl`).
- **Found**: No missing XSM checks or privilege escalations.

### l. Chunk's own XSA history (`xsa-history.tsv`)
- **Checked**:
  - `xen/arch/x86/pv/callback.c`: no XSA history (`-`).
  - `xen/arch/x86/pv/descriptor-tables.c`: no XSA history (`-`). (Checked `check_descriptor` against classic PV descriptor/gate escape classes: Ring 3 DPL forced on all `S=1` segments, call-gate DPL forced to 0 preventing CPL-3 hardware invocation plus `guest_gate_selector_okay` blocking Xen-private GDT selectors and reserved bits checked, all other `S=0` types except harmless type 0 rejected; `do_update_descriptor` requires 8-byte alignment, domain ownership, and `PGT_seg_desc_page`/`PGT_writable_page` type ref.)
  - `xen/arch/x86/pv/domain.c`: `XSA-243`, `XSA-254`, `XSA-273`, `XSA-293`, `XSA-294`, `XSA-348`, `XSA-438`, `XSA-494`, `XSA-534`.
    - `XSA-293` (PV CR4 leaks): verified `pv_fixup_guest_cr4` and `pv_make_cr4` enforce strict disjoint allowlists (`PV_CR4_GUEST_MASK` / `PV_CR4_GUEST_VISIBLE_MASK`) and derive hardware CR4 from `mmu_cr4_features` (preserving `VMXE`, `FRED`, `CET`, `SMAP`, `SMEP`, `UMIP`, clearing `PKE`, keeping `PCIDE` and `PGE` mutually exclusive).
    - `XSA-294` / `XSA-438` / `XSA-494` (shadow-mode CR3 flush, deferred `old_shadow` release, `pgtable_vcpu` tracking on shadow failure in `_toggle_guest_pt` and `toggle_guest_mode`): all fixes are present in `r44` (`domain.c:479-504,564`) and `CONFIG_SHADOW_PAGING` is disabled in Qubes.
    - `XSA-243` / `XSA-254` / `XSA-273` / `XSA-348`: fixes intact; `pv_domain_initialise` ordering vs `spec_ctrl_init_domain` verified (`arch/x86/domain.c:875` sets `d->arch.pv.xpti` before line 914 calls `pv_domain_initialise`).
    - `XSA-534` (CVE-2026-142561, XPTI per-domain mapcache exposure on Intel hosts with RAM > 5 TiB without `CONFIG_BIGMEM`): known public XSA already documented in `/srv/qubes-lab/tracker/advisories/02-outside-threat-model-worth-fixing/82-LOW-OPTIN-UPSTREAM-xen-xsa-534-and-xsa-540-non-default-hosts.md`; the `root_pgt` mapping of `perdomain_l3_pg` occurs in `paravirt_ctxt_switch_to` (`xen/arch/x86/domain.c:2018`, outside this chunk). Checked `pv/domain.c` for any other XPTI/FRED/PCID leak or desync (`toggle_guest_mode` FRED GS swap and `pv_cr3`/`root_pgt_changed` update): verified consistent with `load_segments`, `save_segments`, `do_set_segment_base`, and `entry-fred.S`.
- **Found**: No new variants or incomplete fixes in this chunk.
