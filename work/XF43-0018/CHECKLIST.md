# Bug-Class Checklist — Chunk X43-0018 (`xen/arch/x86/hvm/hvm.c:1471-2871`, tree `r43`)

Each section lists what was checked across all 29 functions in `xen/arch/x86/hvm/hvm.c:1471-2871` and the lead IDs produced.

## a. Sizes, counts, and indices from a guest
- `hvm_load_cpu_msrs` (`hvm.c:1472-1554`): checked `vcpuid < d->max_vcpus` (`1479`), `sizeof(*desc) <= h->size - h->cur` (`1488`), `desc->length + sizeof(*desc) <= h->size - h->cur` (64-bit `size_t` promotion prevents 32-bit wrap, `1495`), `desc->length >= HVM_CPU_MSR_SIZE(1)` (`1502`), and `desc->length == HVM_CPU_MSR_SIZE(ctxt->count)` (`1514`, 64-bit `offsetof` prevents wrap on `uint32_t count`). Dom0-only (`XSM_PRIV`).
- `hvm_mov_to_cr` (`hvm.c:2176-2223`) and `hvm_mov_from_cr` (`hvm.c:2225-2255`): checked `cr` dispatch (`switch` with `default: domain_crash`) and `gpr` indexing via `decode_gpr()` (`x86_emulate.h:730`, masks `modrm &= 15`).
- `hvm_set_cr0` (`hvm.c:2307`): checked upper-32-bit rejection `(u32)value != value` and reserved-bit masking.
- `hvm_set_cr3` (`hvm.c:2442`): checked `value >> currd->arch.cpuid->extd.maxphysaddr` where `maxphysaddr` is clamped to `32..52` (`cpu-policy.c:1039-1043`), avoiding shift UB.
- `hvm_set_cr4` (`hvm.c:2495-2502`): checked `value & ~hvm_cr4_guest_valid_bits(v->domain)`.
- `hvm_vcpu_virtual_to_linear` (`hvm.c:2586-2724`): checked VM86 16-bit limit wrap (`2627-2629`), 64-bit system-segment limit check (`2638-2640`, callers bound `offset` to descriptor/TSS offsets) and canonicality check across `[addr, last_byte]` (`2649-2651`), and 32-bit protected/compat `last_byte` calculation (`2694-2711`, noting Intel 32-bit wraparound behavior is guest-internal only).
- `hvm_map_entry` (`hvm.c:2840`): checked 8-byte page-straddle guard `((va & ~PAGE_MASK) + 8) > PAGE_SIZE` against all 32-bit hardware task-switch callers (`hvm.c:2919,3076,3081`), which dereference 8-byte `struct desc_struct`.
- `hvm_hap_nested_page_fault` (`hvm.c:2024-2026`): checked `gla` passed to `subpage_mmio_write_accept(mfn, gla)` and `hvm_emulate_one_mmio(mfn_x(mfn), gla)`, where `gla` is `~0UL` on AMD SVM (`svm.c:1617`) and when `!q.gla_valid` on Intel VMX (`vmx.c:3824`), and checked Qubes patch 301's callee chain (`mm.c:5179-5206,5243`) for missing `+ offset` and missing `bytes <= MMIO_RO_SUBPAGE_GRAN` upper bound.
- Leads produced: `X43-0018-01`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Audited every array access in lines `1471-2871`:
  - `d->vcpu[vcpuid]` (`hvm.c:1479`, `hvm_load_cpu_msrs`): dom0-only (`XSM_PRIV`).
  - `h->data[h->cur]` and `ctxt->msr[i]` (`hvm.c:1487,1511,1524,1530,1542`): dom0-only (`XSM_PRIV`).
  - `d->arch.hvm.params[HVM_PARAM_TRIPLE_FAULT_REASON]` (`hvm.c:1735`): compile-time constant index.
  - `decode_gpr(..., gpr)` (`hvm.c:2179,2228`): bitmask `modrm &= ARRAY_SIZE(...) - 1` (`x86_emulate.h:730`) serves as nospec bound.
  - `curr->arch.hvm.guest_cr[cr]` in `hvm_mov_from_cr` (`hvm.c:2236`): already uses `array_access_nospec(curr->arch.hvm.guest_cr, cr)`.
  - `v->arch.hvm.guest_cr[cr]` in `hvm_update_cr` (`hvm.c:2293`) and `hvm_set_cr0`/`hvm_set_cr3`/`hvm_set_cr4`/`hvm_vcpu_virtual_to_linear`: compile-time constant indices (`0`, `3`, `4`).
  - `subpage_mmio_write_accept` callee (`mm.c:5212,5219`): `offset = PAGE_OFFSET(gla)` masks index into `0..4095`, `offset / 8` is bounded to `0..511` matching `ro_elems` bitmap size.
- Leads produced: none.

## c. Guest memory double fetch and guest handle copies
- Audited all guest memory accesses and handles in lines `1471-2871`:
  - No `copy_from_guest`, `copy_to_guest`, `__copy_*`, or guest-handle dereferences occur directly in this chunk (`hvm_hlt:1726` passes `guest_handle_from_ptr(NULL, void)` to `SCHEDOP_block`, which ignores the argument).
  - `hvm_load_cpu_msrs` (`hvm.c:1472-1554`) operates on a private Xen heap copy allocated in `domctl.c:384-388` (`c.data`).
  - `hvm_map_entry` (`hvm.c:2834-2866`) maps a guest descriptor page via `hvm_map_guest_frame_rw(gfn, 0, writable)`; callers (`hvm.c:2924,3085`) copy the 8-byte descriptor into a local `struct desc_struct` before checking fields.
  - `hvm_hap_nested_page_fault` (`hvm.c:2024-2026`) invokes `hvm_emulate_one_mmio(mfn_x(mfn), gla)`, which re-fetches guest instructions via `hvmemul_insn_fetch` without checking `npfec.gla_valid` / `npfec.kind == npfec_kind_with_gla` in `hvm.c:2025-2026`.
- Leads produced: `X43-0018-01`.

## d. Locking, RCU, teardown races, and use-after-free
- `hvm_assert_evtchn_irq_tasklet` (`hvm.c:1583-1586`) and `hvm_vcpu_destroy` (`hvm.c:1666-1685`): checked `tasklet_kill(&v->arch.hvm.assert_evtchn_irq_tasklet)` (`1679`) runs before `hvm_funcs.vcpu_destroy`, `vlapic_destroy`, `hvm_vcpu_cacheattr_destroy`, and `arch_domain_destroy` inside RCU `complete_domain_destroy`.
- `hvm_vcpu_down` (`hvm.c:1687-1709`): checked `domain_lock(d)` around `for_each_vcpu` and caller `vlapic_init_sipi_one` (`vlapic.c:290-291`) to verify no lock recursion.
- `hvm_hap_nested_page_fault` (`hvm.c:1784-2072`): checked `hostp2m` and `altp2m` gfn lock/unlock balance across all branches (`1858,1871,2014-2019,2037-2040`), including `p2m_altp2m_get_or_propagate` (`altp2m.c:231-297`) and deferred `monitor_traps`/`xfree(req_ptr)` after unlock (`2064-2070`).
- `hvm_shadow_handle_cd` (`hvm.c:2257-2289`), `domain_exit_uc_mode` (`2153-2168`), `hvm_set_uc_mode` (`2170-2174`): checked `uc_lock` pairing and `domain_pause_nosync`/`domain_unpause` balance (shadow-only, unreachable with `CONFIG_SHADOW_PAGING` off).
- `_hvm_map_guest_frame` (`hvm.c:2733-2776`), `hvm_unmap_guest_frame` (`2790-2822`), and `hvm_mapped_guest_frames_mark_dirty` (`2824-2832`):
  - Checked `d->arch.hvm.write_map.lock` and `write_map.list` lifetime.
  - Found dangling `track->page` and leaked `track` entry in `_hvm_map_guest_frame` (`2756-2775`) when `__map_domain_page_global()` returns `NULL` (and `hvm_domain_destroy` never drains `write_map.list`).
  - Found wrong-domain locking and `arch.pv`/`arch.hvm` union type confusion in `hvm_unmap_guest_frame` (`2805-2818`), where `d = page_get_owner(page)` can resolve to a foreign PV domain (`p2m_map_foreign`) or `dom_cow` (`p2m_ram_shared`) instead of the mapping HVM domain.
- Leads produced: `X43-0018-03`, `X43-0018-04`.

## e. Reference counts on normal and error paths
- `hvm_hap_nested_page_fault` (`hvm.c:1858-2040`): verified every branch after `get_gfn_type_access(hostp2m, ...)` and `p2m_altp2m_get_or_propagate` releases both locks via `out_put_gfn:` or lines `2014-2017` before `goto out`.
- `hvm_set_cr0` (`hvm.c:2364,2413`) and `hvm_set_cr3` (`hvm.c:2472,2476`): verified `get_page_from_gfn`/`put_page` pairing on shadow-mode `guest_table` transitions (unreachable with `CONFIG_SHADOW_PAGING` off).
- `_hvm_map_guest_frame` (`hvm.c:2741,2762,2773`) and `hvm_unmap_guest_frame` (`hvm.c:2821`): verified `check_get_page_from_gfn` takes one page reference released by `put_page` on failure or unmap; on `!map` at `2772-2773`, `put_page(page)` drops the reference while leaving `track->page` live in `d->arch.hvm.write_map.list`.
- Leads produced: `X43-0018-03`, `X43-0018-04`.

## f. Error paths leaving state half-updated
- `hvm_vcpu_initialise` (`hvm.c:1588-1664`): checked all error labels `fail1`..`fail6` against init steps (`1598-1636`); every allocated resource is torn down on failure.
- `hvm_set_efer` (`hvm.c:2088-2150`): checked `cs.l` clearing (`2129-2133`) occurs after all error returns (`2096-2110`).
- `hvm_set_cr0` (`hvm.c:2298-2435`): checked `EFER_LMA` update (`2356-2357`) precedes only the shadow-mode `domain_crash` error path (`2369`).
- `hvm_set_cr4` (`hvm.c:2492-2584`): noted `hvm_update_cr(v, 4, value)` (`2546`) and `paging_update_paging_modes(v)` (`2559`) execute before the XSA-220 `CR4.PKE` `handle_xsetbv()` call (`2567-2576`), so a `handle_xsetbv` failure would return `X86EMUL_EXCEPTION` with `CR4.PKE` already committed; traced `cpu-policy.c:195-224` and `gen-cpuid.py:259` confirming `p->feat.pku` always implies `p->basic.xsave` and `X86_XCR0_PKRU` in `xcr0_max` under Qubes CPU policies (so `handle_xsetbv` failure is not guest-triggerable under Qubes defaults).
- `_hvm_map_guest_frame` (`hvm.c:2756-2775`): `track` is inserted into `d->arch.hvm.write_map.list` before `__map_domain_page_global(page)` succeeds and is not removed or freed when `!map`.
- `hvm_hap_nested_page_fault` (`hvm.c:2024-2030`): when `hvm_emulate_one_mmio` returns `X86EMUL_EXCEPTION` after injecting an exception and writing back state (`emulate.c:2911-2915`), line `2026` checks `== X86EMUL_OKAY` and falls through to `rc = 0`, crashing the domain.
- Leads produced: `X43-0018-01`, `X43-0018-03`.

## g. Hypercall continuations, preemption, and unbounded work
- Audited all loops in lines `1471-2871`:
  - `hvm_load_cpu_msrs` (`hvm.c:1523,1528`): loops bounded by `ctxt->count` validated against `desc->length`, dom0-only.
  - `hvm_vcpu_down` (`hvm.c:1698`) and `domain_exit_uc_mode` (`hvm.c:2158`): `for_each_vcpu` bounded by `d->max_vcpus` (`<= HVM_MAX_VCPUS`).
  - `hvm_unmap_guest_frame` (`hvm.c:2810`) and `hvm_mapped_guest_frames_mark_dirty` (`hvm.c:2829`): list walk over `d->arch.hvm.write_map.list` (empty without nested HVM; normally bounded by per-vCPU nested VMCS/VMCB count, though leaked entries from `X43-0018-03`/`X43-0018-04` accumulate until domain teardown).
- No hypercall continuation handlers reside in this chunk.
- Leads produced: none (list growth under error/foreign-page conditions is a consequence of `X43-0018-03` and `X43-0018-04`).

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Audited all 15 occurrences in lines `1471-2871`:
  - `hvm_inject_event` (`hvm.c:1751,1753,1755`): `ASSERT(vector == event->vector)`, `ASSERT(event->error_code != X86_EVENT_NO_EC)`, `ASSERT(event->error_code == X86_EVENT_NO_EC)` — reachable by a stub domain via unvalidated `XEN_DMOP_inject_event` (`dm.c:301-322`) -> `hvm_do_resume` (`hvm.c:534`). Compiled out in release builds (`# CONFIG_DEBUG is not set`), leaving no runtime validation before VMCS/VMCB injection.
  - `hvm_hap_nested_page_fault` (`hvm.c:1990`): `ASSERT(p2m_is_hostp2m(p2m))` inside `#ifdef CONFIG_MEM_SHARING` (not built).
  - `hvm_hap_nested_page_fault` (`hvm.c:2024-2030`): returning `0` causes `ept_handle_violation` (`vmx.c:3856`) / `svm_do_nested_pgfault` (`svm.c:1656`) to call `domain_crash(d)` on AMD SVM or `X86EMUL_EXCEPTION` for `subpage_mmio_write_accept` writes, and callee `subpage_mmio_write_emulate` (`mm.c:5204`) hits `ASSERT_UNREACHABLE()` on naturally aligned `>8`-byte SSE/AVX writes.
  - `hvm_mov_to_cr` (`2221`), `hvm_mov_from_cr` (`2253`), `hvm_set_cr0` (`2369`), `hvm_set_cr3` (`2488`), `hvm_map_entry` (`2864`): `domain_crash` on invalid CR number / shadow CR3 / cross-page or unmapped task-switch descriptor (affects only `current->domain`).
  - `hvm_set_cr0` (`2327`), `hvm_set_cr3` (`2452`), `hvm_set_cr4` (`2534`): `ASSERT(v->arch.vm_event)` guarded by `write_ctrlreg_enabled` (only set by dom0 monitor setup after allocating `v->arch.vm_event`).
  - `hvm_vcpu_virtual_to_linear` (`2601,2609,2612`): caller invariants on `v`, `seg`, and `access_type` verified at all call sites.
- Leads produced: `X43-0018-01`, `X43-0018-02`.

## i. Uninitialised data copied to a guest
- Checked every path writing back to guest registers or guest memory in lines `1471-2871`:
  - `hvm_mov_from_cr` (`hvm.c:2228,2246`): `val` initialized to `0`, overwritten by `guest_cr[cr]` or `vlapic_get_reg(..., APIC_TASKPRI)` masked to bits 7:4 shifted right 4, then stored to `*reg`.
  - `hvm_vcpu_virtual_to_linear` (`hvm.c:2722`): `*linear_addr = addr` always initialized from `offset` (`2596`).
  - No structs or stack buffers are copied to guest memory in this chunk.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and cross-vCPU state
- Checked Intel VMX vs AMD SVM differences:
  - `hvm_hap_nested_page_fault` (`hvm.c:2025-2026`): VMX passes `gla` (valid only when `npfec.gla_valid && npfec.kind == npfec_kind_with_gla`), whereas SVM (`svm.c:1617`) unconditionally passes `gla = ~0UL`, breaking `subpage_mmio_write_accept(mfn, gla)` and `hvm_emulate_one_mmio(mfn_x(mfn), gla)`.
  - `hvm_inject_event` (`hvm.c:1744-1782`): both VMX (`vmx_inject_event`) and SVM (`svm_inject_event`) assume caller-validated `struct x86_event` fields and enforce extra invariants only with `ASSERT()`.
  - `hvm_set_cr0` (`hvm.c:2315-2323`): does not check `CR0.NW && !CR0.CD`, which VMX masks out in `GUEST_CR0` while SVM VMCB rejects with `VMEXIT_INVALID` (`domain_crash` of caller domain only).
- Checked 32-bit/compat/VM86/real/64-bit modes in `hvm_vcpu_virtual_to_linear` (`hvm.c:2614-2712`), `hvm_set_efer` (`2112-2134`), `hvm_set_cr0` (`2345-2416`), `hvm_set_cr4` (`2504-2529`), and `hvm_map_entry` (`2834-2866`).
- Checked cross-vCPU / cross-domain interactions: `hvm_vcpu_down` (`for_each_vcpu` under `domain_lock`), `hvm_inject_event` (stubdom targeting HVM vCPU via `XEN_DMOP_inject_event`), and `hvm_unmap_guest_frame` (deriving `d` from `page_get_owner(page)` across foreign PV/HVM domains).
- Leads produced: `X43-0018-01`, `X43-0018-02`, `X43-0018-04`.

## k. XSM checks for stub domains and driver domains
- Audited every privileged entry reaching this chunk under Qubes defaults (XSM off -> dummy policy in `xen/include/xsm/dummy.h`):
  - `hvm_load_cpu_msrs`: `XEN_DOMCTL_sethvmcontext` -> `xsm_domctl` -> `XSM_PRIV` (dom0 only).
  - `hvm_vcpu_initialise`: `XEN_DOMCTL_max_vcpus` -> `xsm_domctl` -> `XSM_PRIV` (dom0 only).
  - `hvm_mapped_guest_frames_mark_dirty`: `XEN_DOMCTL_shadow_op` -> `xsm_domctl` -> `XSM_PRIV` (dom0 only).
  - `hvm_triple_fault`: stubdom (`XSM_TARGET`) can set `HVM_PARAM_TRIPLE_FAULT_REASON`, bounded `<= SHUTDOWN_MAX` (`hvm.c:4334`), affecting only its target domain.
  - `hvm_inject_event`: stubdom (`XSM_DM_PRIV`) reaches `hvm_inject_event` via `XEN_DMOP_inject_event` (`dm.c:301,522`) -> `hvm_do_resume` (`hvm.c:534`) with unvalidated event fields.
  - `hvm_hap_nested_page_fault` (`hvm.c:2024-2026`): Qubes patch 301 relaxes the `is_hardware_domain(currd)` gate to `is_hardware_domain(currd) || subpage_mmio_write_accept(mfn, gla)` so non-hardware HVM driver domains (e.g. `sys-usb` with passed-through xHCI controller) reach `hvm_emulate_one_mmio` -> `mmio_ro_emulated_write` -> `subpage_mmio_write_emulate`.
  - `hvm_set_cr0` (`hvm.c:2418-2423`): `handle_cd` gated by `is_iommu_enabled(d)` and `iomem_caps`/`ioport_caps`/`has_arch_pdevs(d)` (driver domains already allowed `wbinvd`).
- Leads produced: `X43-0018-01`, `X43-0018-02`.

## l. Chunk XSA history (`xsa-history.tsv`)
- Checked all 29 XSAs listed for `xen/arch/x86/hvm/hvm.c` in `xsa-history.tsv` and mapped the commits that touched functions in lines `1471-2871`:
  - **XSA-60 (`1c84d04673`)** — `hvm_set_uc_mode` / `hvm_shadow_handle_cd` (`hvm.c:2170,2257`): shadow-only path; HAP (`vmx_handle_cd`) uses PAT=UC and local `wbinvd()` instead of global `flush_all(FLUSH_CACHE)`. Complete under Qubes defaults (`CONFIG_SHADOW_PAGING` off).
  - **XSA-191 (`04beafa8e6`)** — `hvm_vcpu_virtual_to_linear` (`hvm.c:2586`): non-present segment checks (`!reg->p`) verified at lines `2639` (long-mode system segments) and `2666` (protected/compat mode). Complete.
  - **XSA-220 (`de20bb6c4f`)** — `hvm_set_cr4` (`hvm.c:2567-2581`): forces `X86_XCR0_PKRU` into `xcr0_accum` when guest sets `CR4.PKE`. Checked ordering against sibling MPX fix (`msr.c:512-526`): `hvm_set_cr4` commits `hvm_update_cr(v, 4, value)` before `handle_xsetbv()`, though under Qubes default CPU policies `p->feat.pku` always implies `X86_XCR0_PKRU` in `xcr0_max` (`cpu-policy.c:217`).
  - **XSA-304 (`59e89cdabc`)** and **altp2m order fix (`ced5685208`)** — `hvm_hap_nested_page_fault` (`hvm.c:1871-1877,1919-1935`): verified superpage shattering on `page_order > 0 && npfec.insn_fetch && npfec.present && !violation` uses the 4K-adjusted `mfn` under the held `p2m` lock and crashes only the faulting domain on allocation error. Complete.
  - Other XSAs on `hvm.c` (XSA-27, 28, 34, 35, 45, 63, 76, 77, 89, 92, 97, 108, 116, 166, 173, 192, 222, 238, 262, 273, 305, 320, 336, 463, 491) touched regions outside lines `1471-2871` (`do_hvm_op`, `hvm_msr_*`, `hvm_domain_*`, `hvm_task_switch`, `hvm_wait_for_io`, etc.).
- Leads produced: none new from prior XSA regressions (Qubes-added patch 301 at `hvm.c:2024-2026` is covered by `X43-0018-01`).
