# Bug-Class Checklist — Chunk X44-0036 (`xen/arch/x86/hvm/hvm.c:1487-2977`)

Reviewed tree: `r44` (`/srv/lanes/xenwave/trees/r44/xen/arch/x86/hvm/hvm.c:1487-2977`, 27 functions, 1,491 lines).
Qubes OS configuration checked: `/srv/lanes/xenwave/trees/r44/xen/.config` (`CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_XSM=n`, `CONFIG_SHADOW_PAGING=n`, `CONFIG_PV32=n`, `CONFIG_MEM_PAGING=n`, `CONFIG_MEM_SHARING=n`, `CONFIG_HVM_FEP=n`, `CONFIG_DEBUG=n`, `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`). Nested virtualization, vPMU, altp2m, and vm_event are off under Qubes defaults (`templates/libvirt/xen.xml` explicitly disables `vmx` and `svm`).

## (a) Sizes, counts, and indices from a guest
- Checked `hvm_load_cpu_msrs` (`1488-1577`, unreachable — dom0 `XEN_DOMCTL_sethvmcontext` only): checked `vcpuid >= d->max_vcpus`, `sizeof(*desc) > h->size - h->cur`, `desc->length + sizeof(*desc) > h->size - h->cur` (note: in 64-bit, `sizeof(*desc)` is `size_t` so `desc->length + sizeof(*desc)` widens to 64-bit and cannot overflow `uint32_t`), `desc->length < HVM_CPU_MSR_SIZE(1)`, and `desc->length != HVM_CPU_MSR_SIZE(ctxt->count)`.
- Checked `hvm_mov_to_cr` (`2177-2224`) and `hvm_mov_from_cr` (`2226-2256`): `gpr` is masked by `decode_gpr()` (`x86_emulate.h:720`, `modrm &= ARRAY_SIZE(cpu_user_regs_gpr_offsets) - 1`), and `cr` is dispatched through a `switch` allowing only `0, 3, 4, 8` (write) and `0, 2, 3, 4, 8` (read), crashing only the caller domain on `default`.
- Checked `hvm_set_cr0` (`2265-2404`): checks `(u32)value != value` (`2276`), masks `HVM_CR0_GUEST_RESERVED_BITS` (`2284`), enforces `ET=1`, `PG => PE`, `CET => WP`, `LME+PG => PAE`, and `64-bit/PCIDE !PG` rules. However, `CR0.CD` and `CR0.NW` are not rejected or stripped from hardware `GUEST_CR0`/`VMCB._cr0` — see **LEAD X44-0036-01**.
- Checked `hvm_set_cr3` (`2406-2461`): `value >> currd->arch.cpuid->extd.maxphysaddr` (`2413`); `maxphysaddr` is clamped to `[32, domain_max_paddr_bits]` (`cpu-policy.c:1031-1035`), so shift count is always `< 64`.
- Checked `hvm_set_cr4` (`2463-2557`): checks `value & ~hvm_cr4_guest_valid_bits(v->domain)` (`2470`) plus PAE/LMA, CET/WP, and PCIDE/LMA/CR3[11:0] checks.
- Checked `hvm_vcpu_virtual_to_linear` (`2559-2697`): checked `offset`, `bytes`, `last_byte` arithmetic across real mode (`2593`), VM86 mode (`2599-2602`: `last_byte = (uint32_t)offset + bytes - !!bytes`, `max(offset, last_byte) >> 16`), 64-bit mode (`2611-2624`: system segment limit check `offset + bytes - !!bytes > reg->limit`, canonicality check on `(long)addr < 0 ? addr : last_byte`), and protected/compatibility mode (`2636-2685`: 32-bit base+offset truncation, grows-down 16/32-bit upper limit wrap check, normal limit and AMD wrap check). Callers cap `bytes` (e.g. `hvmemul_virtual_to_linear` caps `reps <= 4096`).
- Checked `hvm_map_entry` (`2807-2839`): checks `((va & ~PAGE_MASK) + 8) > PAGE_SIZE` (`2813`) before mapping a single 4 KB frame and returning `v + (va & ~PAGE_MASK)`.
- Checked `task_switch_load_seg` (`2846-2977`): checks `((sel & 0xfff8) + 7) > desctab.limit` (`2889`); since `sel` is `uint16_t`, `(sel & 0xfff8) + 7` is at most `0xffff` and cannot overflow.
- Leads produced: **LEAD X44-0036-01**.

## (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array indexing site in lines `1487-2977`:
  - `hvm_load_cpu_msrs` (`1495`, `1503`, `1527`, `1540-1571`): unreachable (dom0-only `XEN_DOMCTL_sethvmcontext`).
  - `hvm_triple_fault` (`1758`): constant index `HVM_PARAM_TRIPLE_FAULT_REASON`.
  - `hvm_mov_from_cr` (`2237`): uses `array_access_nospec(curr->arch.hvm.guest_cr, cr)` for guest-controlled `cr` in `{0, 2, 3, 4}`.
  - `hvm_mov_to_cr` (`2180`) and `hvm_mov_from_cr` (`2229`): `decode_gpr()` (`x86_emulate.h:720`) masks `modrm &= ARRAY_SIZE(cpu_user_regs_gpr_offsets) - 1`, which serves as the array-bounds masking stand-in.
  - `hvm_update_cr` (`2260`): `cr` is always constant `0` (`hvm.c:2394`) or `4` (`hvm.c:2519`).
  - `hvm_set_cr0`, `hvm_set_cr3`, `hvm_set_cr4`, `hvm_vcpu_virtual_to_linear`: all `guest_cr[0]`, `guest_cr[3]`, `guest_cr[4]` indices are compile-time constants.
- Leads produced: none.

## (c) Guest memory read twice (double fetch), unchecked guest handles, `copy_*_guest`
- Checked all guest-memory accesses in the chunk: there are no `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls in `hvm.c:1487-2977`.
- Checked `task_switch_load_seg` (`2892-2954`): maps the guest descriptor via `hvm_map_entry` and copies `*pdesc` into local `desc` (`2897`), performs all descriptor checks on the local copy `desc`, and atomically sets the Accessed bit (`0x100`) with `cmpxchg(&pdesc->b, desc.b, desc.b | 0x100)` (`2951`), looping on mismatch so the checks are re-run against the freshly fetched `desc`. No TOCTOU security bypass occurs because the validated local copy `desc` is what is loaded into `segr` (`2959-2968`), and `desc.b` is matched in `cmpxchg`. However, the retry loop itself has no bound or preemption — see class (g) and **LEAD X44-0036-02**.
- Leads produced: none (double-fetch/TOCTOU safe; retry-loop preemption tracked under (g)).

## (d) Locking, lock order, RCU, races with vCPU/domain teardown, use-after-free
- Checked `hvm_assert_evtchn_irq_tasklet` (`1606-1609`), `hvm_vcpu_initialise` (`1611-1687`), and `hvm_vcpu_destroy` (`1689-1708`): `tasklet_kill(&v->arch.hvm.assert_evtchn_irq_tasklet)` runs at `1702` before `hvm_funcs.vcpu_destroy` (`1703`) and `vlapic_destroy` (`1705`), and `hvm_vcpu_destroy` runs from `complete_domain_destroy` after RCU grace period.
- Checked `hvm_vcpu_down` (`1710-1732`): acquires `domain_lock(d)` around `for_each_vcpu` online scan (`1720-1724`) and releases before `domain_shutdown(d, SHUTDOWN_poweroff)` (`1730`). Note: `vlapic_init_sipi_one` (`vlapic.c:288`) calls `hvm_vcpu_down` without holding `domain_lock` (it acquires `domain_lock` on line `289` afterward), so no lock recursion/inversion occurs.
- Checked `hvm_hap_nested_page_fault` (`1807-2097`): acquires host p2m gfn lock (`1882`), optionally altp2m gfn lock (`1895`, nested order `p2m` -> `altp2m_list` -> `altp2m`), unlocks `p2m` before `p2m_change_type_one` (`2042-2045`) to preserve lock order, releases both locks at `out_put_gfn` (`2057-2060`), and executes delayed `p2m_mem_paging_populate` / `vm_event` / `monitor_traps` only after `out:` with all p2m locks dropped. Checked `handle_mmio_with_translation` called while holding host p2m lock (`2002`): p2m write lock is recursive (`mm-locks.h:251`), and `handle_mmio` does not take locks out of order before `p2m`.
- Checked `_hvm_map_guest_frame` (`2706-2749`), `hvm_unmap_guest_frame` (`2763-2795`), and `hvm_mapped_guest_frames_mark_dirty` (`2797-2805`): `d->arch.hvm.write_map.lock` protects all `write_map.list` mutations and traversals. Under Qubes defaults (`nestedhvm` off), `permanent` is always `0` so `write_map.list` is never used. (In `_hvm_map_guest_frame:2739-2746`, if `permanent=1` and `__map_domain_page_global` fails, `track` is left on `write_map.list` after `put_page(page)` — a latent UAF/leak only reachable when nested virtualization is enabled and `vmap` fails; unreachable under Qubes defaults and with `NDEBUG` directmap optimization at `domain_page.c:304`.)
- Leads produced: none.

## (e) Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, `get_gfn`/`put_gfn`, grant map counts)
- Checked `hvm_hap_nested_page_fault` (`1807-2097`): every early exit before `get_gfn_type_access` (`1882`) jumps to `return` or `goto out`; every path after `1882` goes through `out_put_gfn` (`2057-2060`) or unlocks both `p2m` and `hostp2m` explicitly at `2042-2047` before `goto out`.
- Checked `hvm_set_cr0` (`2329-2347`, `2380-2384`) and `hvm_set_cr3` (`2436-2451`): `get_page_from_gfn` / `put_page` balance on `v->arch.guest_table` is only active under `paging_mode_shadow(d)` (`CONFIG_SHADOW_PAGING=n` in Qubes); inspected anyway and refcount pairing is balanced (`get_page` on PG 0->1 or CR3 change, `put_page` on old CR3 or PG 1->0).
- Checked `_hvm_map_guest_frame` (`2706-2749`) and `hvm_unmap_guest_frame` (`2763-2795`): `check_get_page_from_gfn` takes one page ref, released on error paths (`2735`, `2746`) or in `hvm_unmap_guest_frame` (`2794`).
- Checked `hvm_map_entry` (`2807-2839`), `hvm_unmap_entry` (`2841-2844`), and `task_switch_load_seg` (`2892-2976`): every non-NULL `pdesc` from `hvm_map_entry` is unmapped and `put_page`'d via `hvm_unmap_entry(pdesc)` on both normal (`2957`) and `fault:` (`2973`) paths.
- Leads produced: none.

## (f) Error paths that leave state half-updated
- Checked `hvm_vcpu_initialise` (`1611-1687`, unreachable dom0-only): verified `fail1`-`fail6` unwind labels; all teardown helpers (`viridian_vcpu_deinit`, `nestedhvm_vcpu_destroy`, `hvmemul_cache_destroy`, etc.) handle partial init safely.
- Checked `hvm_set_efer` (`2113-2175`): all error checks (`2120`, `2129`) precede any state mutation (`cs.l` clear at `2156`, `guest_efer` update at `2171`).
- Checked `hvm_set_cr0` (`2265-2404`): all `#GP` returns occur before `guest_efer`/`guest_cr[0]` mutation; shadow-mode `bad_cr3` (`2338`) crashes the domain.
- Checked `hvm_set_cr4` (`2463-2557`): lines `2540-2554` force `XCR0.PKRU` after `hvm_update_cr(v, 4, value)` (`2519`). If `handle_xsetbv(0, get_xcr0() | X86_XCR0_PKRU)` fails, it returns `X86EMUL_EXCEPTION` leaving `CR4.PKE` set in `guest_cr[4]`/`hw_cr[4]` while injecting `#GP`. Checked whether a guest can trigger that failure: `X86_CR4_PKE` is only allowed when `p->feat.pku` is set (`hvm.c:1017`), `gen-cpuid.py:263` makes `PKU` depend on `XSAVE`, and `recalculate_xstate` (`cpu-policy.c:217-218`) unconditionally adds `X86_XCR0_PKRU` to `xcr0_max` whenever `p->feat.pku` is set, while `get_xcr0()` is always a valid subset of `xcr0_max` with `X86_XCR0_X87` set. Thus `handle_xsetbv` cannot fail unless hardware itself rejects an advertised feature (which crashes the domain inside `handle_xsetbv`).
- Checked `_hvm_map_guest_frame` (`2729-2747`): on `permanent=1` with `writable && *writable`, `track` is inserted into `d->arch.hvm.write_map.list` before `__map_domain_page_global(page)` (`2744`) is checked; if `__map_domain_page_global` fails, `put_page(page)` is called without removing/freeing `track`. Unreachable under Qubes defaults because `permanent=1` is only passed by nested VMX/SVM (`vvmx.c:1790`, `nestedsvm.c:37`) and Qubes disables nested virtualization.
- Checked `task_switch_load_seg` (`2846-2977`): `hvm_set_segment_register` is called only after all validation succeeds; error path jumps to `fault:` cleanly unmapping `pdesc` and injecting the exception.
- Leads produced: none (latent error-path quirks noted above are unreachable under Qubes defaults).

## (g) Hypercall continuations and preemption
- No hypercall handlers or continuations reside in `hvm.c:1487-2977` (only VM exit and internal HVM helpers, plus dom0 save/restore callback `hvm_load_cpu_msrs`).
- Checked all loops in the chunk (`1539`, `1544`, `1721`, `2783`, `2802`, `2896-2951`):
  - `1539`, `1544`: `hvm_load_cpu_msrs` (dom0-only).
  - `1721`: `for_each_vcpu` in `hvm_vcpu_down`, bounded by `d->max_vcpus`.
  - `2783`, `2802`: `write_map.list` traversal (empty under Qubes defaults; nested virt only).
  - `2896-2951`: `task_switch_load_seg` `do { ... } while (!(desc.b & 0x100) && writable && cmpxchg(&pdesc->b, desc.b, desc.b | 0x100) != desc.b)` has no iteration bound and no `X86EMUL_RETRY`/softirq preemption point, unlike `protmode_load_seg()` in `x86_emulate.c:1023-1044` — see **LEAD X44-0036-02**.
- Leads produced: **LEAD X44-0036-02**.

## (h) `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- No `BUG()`, `BUG_ON()`, `ASSERT_UNREACHABLE()`, or `panic()` exist directly in `hvm.c:1487-2977`.
- Checked all `ASSERT()` calls (compiled out in Qubes release build `CONFIG_DEBUG=n`):
  - `hvm_inject_event` (`1774-1778`): `ASSERT(vector == event->vector)` and `has_ec` / `event->error_code` consistency. Noted that a compromised stub domain calling `XEN_DMOP_inject_event` (`dm.c:302-323`) can pass arbitrary `type`/`vector`/`error_code` (not validated in `dm.c`), which would hit these `ASSERT`s only on debug builds; on Qubes release builds (`CONFIG_DEBUG=n`), these `ASSERT`s compile out and `vmx_inject_event`/`svm_inject_event` mask the fields via `MASK_INSR` / bitfields so an invalid combination only causes a VM-entry failure (`domain_crash(curr->domain)`) on the stub domain's own target HVM guest (which the stub domain already controls via `XEN_DMOP_remote_shutdown`).
  - `hvm_hap_nested_page_fault` (`2018`): `ASSERT(p2m_is_hostp2m(p2m))` inside `#ifdef CONFIG_MEM_SHARING` (disabled).
  - `hvm_set_cr0`/`hvm_set_cr3`/`hvm_set_cr4` (`2296`, `2423`, `2507`): `ASSERT(v->arch.vm_event)` guarded by `may_defer &= vm_event_is_enabled(v)`.
  - `hvm_vcpu_virtual_to_linear` (`2574`, `2582`, `2585`): caller invariants verified (`hvmemul_virtual_to_linear` handles `x86_seg_sys`/`x86_seg_none` before calling `hvm_virtual_to_linear_addr`).
- Checked all `domain_crash()` calls (`2222`, `2254`, `2338`, `2459`, `2837`): all crash only `curr->domain` (the faulting guest itself), never another domain or the host.
- Leads produced: none.

## (i) Uninitialised data copied to a guest
- Checked all functions writing to guest registers or guest memory:
  - `hvm_mov_from_cr` (`2229`, `2247`): `val` is initialized to `0` and set to full 64-bit `guest_cr[cr]` or 4-bit TPR value before writing `*reg = val`.
  - `task_switch_load_seg` (`2858-2874`, `2959-2968`): initializes all fields of `segr` (`sel`, `base`, `limit`, `attr`, or `memset(&segr, 0, sizeof(segr))`) before `hvm_set_segment_register`. No stack structs are copied to guest memory.
- Leads produced: none.

## (j) 32-bit compat translation; PV/HVM/PVH differences; other vCPUs' state
- Checked `setup_compat_arg_xlat` / `free_compat_arg_xlat` in `hvm_vcpu_initialise` (`1643`, `1676`) and `hvm_vcpu_destroy` (`1700`): properly balanced on error and destroy paths.
- Checked HVM vs PVH differences:
  - Both HVM and PVH domains have `X86_EMU_LAPIC` enforced at domain creation (`arch/x86/domain.c:784-790`), so `vcpu_vlapic(curr)->regs` is always allocated when `hvm_mov_to_cr`/`hvm_mov_from_cr` handle CR8 (`2207`, `2240`).
  - Both HVM and PVH reach `hvm_set_cr0` (`2265`), `hvm_set_cr3` (`2406`), `hvm_set_cr4` (`2463`), `hvm_hap_nested_page_fault` (`1807`), and `task_switch_load_seg` (`2846`, if the guest switches to 32-bit protected mode).
  - Driver domains (`sys-net`, `sys-usb`) are HVM domains with PCI passthrough (`is_iommu_enabled(d) && has_arch_pdevs(d)`), which additionally enter `hvm_funcs.handle_cd` (`vmx_handle_cd`) on every `CR0.CD` toggle (`hvm.c:2387-2392`), executing `wbinvd()` (`vmx.c:1512`) even when `iommu_snoop` is true — see **LEAD X44-0036-01**.
- Checked cross-vCPU state: `hvm_vcpu_down` (`1721`) iterates `d->vcpu` under `domain_lock(d)`; `hvm_vcpu_virtual_to_linear` (`2574`) asserts `v == current || !vcpu_runnable(v)`.
- Leads produced: **LEAD X44-0036-01** (HVM/PVH and driver-domain path difference in `hvm_set_cr0`).

## (k) XSM checks for stub domains and driver domains
- Checked every entry point into `hvm.c:1487-2977`:
  - `hvm_load_cpu_msrs`, `hvm_vcpu_initialise`, `hvm_mapped_guest_frames_mark_dirty`: reached via `do_domctl` which enforces `xsm_domctl(XSM_PRIV, d, op)` (`common/domctl.c:550`), allowing only `is_control_domain(src)` (dom0) under dummy XSM.
  - `hvm_inject_event` via `XEN_DMOP_inject_event`: gated by `xsm_dm_op(XSM_DM_PRIV, d)` (`dm.c:363`), allowing only dom0 or the target HVM domain's own stub domain (`src->target == target`).
  - VM-exit handlers (`hvm_hlt`, `hvm_triple_fault`, `hvm_hap_nested_page_fault`, `hvm_handle_xsetbv`, `hvm_set_efer`, `hvm_mov_to_cr`, `hvm_mov_from_cr`, `hvm_set_cr0/3/4`, `task_switch_load_seg`): act only on `current` / `current->domain` (except host-wide physical cache effects via `CR0.CD`/`wbinvd` in **LEAD X44-0036-01**).
- Leads produced: none (no missing `xsm_*` check).

## (l) Chunk's own XSA history re-check
Checked every XSA from `xsa-history.tsv` whose fix touched lines within `1487-2977` (or closely adjacent code in `hvm.c`):
- **XSA-60 (`1c84d04673`, `62652c00ef`, `fce79f8ce9`, `6afff051a2`) — `CR0.CD` handling (`hvm_set_cr0:2387-2394`)**: XSA-60 replaced the buggy `vmx_set_uc_mode` EPT walk with `vmx_handle_cd` (PAT-to-UC + `wbinvd()`). Re-checking the fix revealed that: (1) `hvm_set_cr0` still passes `X86_CR0_CD` (and `X86_CR0_NW`) straight into `v->arch.hvm.guest_cr[0]` and thence unmodified into `VMCS GUEST_CR0` (`vmx.c:1768-1770`) and `VMCB._cr0` (`svm.c:126-129`) for **every** HVM/PVH guest (not just passthrough guests); (2) `hvm_set_cr0` does not reject the architecturally illegal `CR0.CD=0, CR0.NW=1` combination; and (3) for passthrough domains on Intel VMX, `hvm_set_cr0:2387-2392` calls `vmx_handle_cd` (`wbinvd()` at `vmx.c:1512`) without checking `!iommu_snoop` (unlike `vmx_wbinvd_intercept` at `vmx.c:3865` and the 2025 `memory_type_changed` fix `2d779cabdd`). Recorded as **LEAD X44-0036-01**.
- **XSA-191 (`04beafa8e6`) & XSA-192 (`93aa42b85a`) — non-present segments & LDTR VM86 attrs in `task_switch_load_seg` (`2846-2977`)**: verified `desctab.p` check (`2885`), `eflags` passed as `0` for `x86_seg_ldtr` (`3149`), and `desc.b & _SEGMENT_P` check (`2944`). Fixes are intact; only the 2007 unbounded `cmpxchg` retry loop remains (**LEAD X44-0036-02**).
- **XSA-220 (`de20bb6c4f`) — PKRU context-switch leak in `hvm_set_cr4` (`2540-2554`)**: verified `X86_CR4_PKE` forces `X86_XCR0_PKRU` into `v->arch.xcr0_accum` on first enable, and `vmx_update_guest_cr` keeps `X86_CR4_PKE` in `cr4_host_mask` (`vmx.c:1834`) while SVM traps all CR4 writes (`vmcb.c:80`). Fix is complete.
- **XSA-304 (`59e89cdabc`) — CVE-2018-12207 EPT superpage shattering in `hvm_hap_nested_page_fault` (`1949-1960`)**: verified `page_order > 0 && npfec.insn_fetch && npfec.present && !violation` shatters the superpage to 4K via `p2m_set_entry` and returns `rc = !res` (crashing only the domain on `-ENOMEM`). Also verified `CONFIG_CMDLINE` in Qubes sets `ept=exec-sp` (which sets `exec_sp=true` by default on Qubes; check whether `ept=exec-sp` is intentional per Qubes policy — it is configured in `xen/.config`). Fix is intact.
- **XSA-27/35/45/63/76/77/89/92/97/108/116/166/173/336/491**: these touched other regions of `hvm.c` outside `1487-2977` (hypercall/HVMOP loops, `hvm_copy_*`, `hvm_domain_destroy`, `vpt`, `g2m_ioport`, `x2apic` MSRs); verified no analogous defects exist in `1487-2977`.
- Leads produced: **LEAD X44-0036-01**, **LEAD X44-0036-02**.
