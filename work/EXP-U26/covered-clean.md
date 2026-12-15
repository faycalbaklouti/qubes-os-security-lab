# EXP-U26 covered-clean list

Every file in the lane brief, with the line ranges read on the shipped tree (Xen `RELEASE-4.19.6` `54ee7c511a` plus the 80 patches of `QubesOS/qubes-vmm-xen` `release4.3` `9a0e6ec`, version 4.19.6-7) and the guard that holds. Upstream comparison: `stable-4.19` `43da705865` and `staging` `fd1959f8f6` (12 Dec 2026). "Live" marks checks that were also exercised on the shipped binary (`lab/13-pvprobe-final/run.log`, `lab/15-perf3bm-baremetal.log`, `lab/17-regress-stock/run.log`).

Result: no security finding. One tracker-only hardening item (`finding-01`, `CONFIG_XENOPROF=n`). Known upstream issues in scope, not repeated: XSA-516, XSA-548, XSA-550, XSA-551 (tracked by EXP-U24), advisory 45 patch `0003`, TCB C-01/C-02, XK-e2e2's vCPU time-area use-after-free.

## Item 1: `xen/arch/x86/pv/` entry files (review notes)

Tree: Xen 4.19.6 + Qubes `release4.3` `9a0e6ec` (80 patches), `src/xen-qubes-4.19.6-7` on aws3. None of these files is changed by the Qubes queue except `ro-page-fault.c` (6 lines from patch `0301`, hardware-domain-only MMIO path). Compared with `stable-4.19` HEAD `43da705865`, only `ro-page-fault.c` differs (XSA-551) among the files below. Line numbers are in the shipped tree.

| File (lines read) | What a PV guest controls | Guard that holds |
|---|---|---|
| `pv/hypercall.c` 1-205 | hypercall number and 5 args | generated `call_handlers_pv64` (`build/.../include/xen/hypercall-defs.h:269-309`): number > 63 gives mask 0 and falls to the `switch` default `-ENOSYS`; PV32 dispatch not built; preempted calls rewind RIP by 2 (SYSCALL is the only 64-bit PV hypercall instruction); multicall `iret` forces `mc_exit` (`:113-116`). |
| `pv/callback.c` 1-192, 336-490 (194-338, 385-427, 454-479 are `CONFIG_PV32`, not built) | callback and NMI addresses, trap table entries | every address passes `is_canonical_address()` (`:23`, `:56`, `:365`); `trap_info.vector` is `uint8_t` into the 256-entry `trap_ctxt` (`:370`, allocated with `X86_NR_VECTORS` in `pv/domain.c:344`); `fixup_guest_code_selector` forces RPL (`:368`); loop is preemptible with a continuation (`:374-379`); only `current`'s own state changes. |
| `pv/traps.c` 1-192 | which vector it registered handlers for | `pv_inject_event` indexes `trap_ctxt[uint8_t]` (`:48`); NMI/#MC bounce setup and `pv_raise_nmi` act on the target vCPU only; missing handler only logs via rate-limited `gprintk`. |
| `pv/iret.c` 1-107 (108-228 `CONFIG_PV32`) | the whole iret frame on its stack | frame read with fault-safe `copy_from_guest_pv` (`:58`); CS and SS RPL forced to 3 (`:82`, `:86`); IOPL and VM stripped, IF forced (`:83-84`); user mode needs non-null user page tables (`:69`); non-canonical RIP never reaches SYSRET (`entry.S:208-213`) and `iretq` has an exception-table fixup (`entry.S:244-245`). |
| `pv/descriptor-tables.c` 1-140, 190-349 (141-189 `CONFIG_PV32`) | GDT frame list and count, descriptor contents and address | `entries <= FIRST_RESERVED_GDT_ENTRY` checked before the copy and again in `pv_set_gdt` (`:82`, `:125`); each frame needs `mfn_valid` and an owned `PGT_seg_desc_page` type ref (`:90-92`), dropped on failure (`:110-111`); `check_descriptor` forces DPL to the guest ring, rejects every system descriptor except call gates, forces call-gate DPL to 0 and validates the target selector, and rejects reserved bits (`:191-274`); `update_descriptor` needs 8-byte alignment, a valid descriptor, an owned page and a `seg_desc` or `writable` type ref, so it can't write a live page table (`:301-321`). Call gates used by a 64-bit guest end in a #GP injected back (gate emulation is PV32-only and not built). |
| `pv/misc-hypercalls.c` 1-267 | debug registers, CR0.TS, kernel stack, segment bases | DR0-3 must pass `__addr_ok` (positive half or above Xen's range, `asm/x86_64/uaccess.h:47-49`); DR6/DR7 upper 32 bits rejected, reserved bits adjusted, DR7.GD refused, I/O breakpoints only with the guest's CR4.DE and emulated (`:56-156`); FS/GS bases canonical-checked (`:177-199`); `GS_USER_SEL` loads the selector with RPL 3 and an exception-table fallback to `FLAT_USER_DS32` (`:201-247`); `stack_switch` values are checked when used: `create_bounce_frame` refuses a stack pointer in Xen's range and crashes the domain on any faulting store (`entry.S:516-539`). |
| `pv/domain.c` 1-569 (230-303 `CONFIG_PV32`) | CR4 bits it asks for; XPTI/PCID is host policy | `pv_fixup_guest_cr4` masks to the CPU policy and `PV_CR4_GUEST_MASK` (`:147-166`); `pv_make_cr4` keeps PKE off in PV context so PTE key bits are ignored by hardware (`:185-200`); PCIDE and PGE never both set (`:206-209`); `toggle_guest_mode`/`_toggle_guest_pt` act on `current` only (`:453-558`). |
| `pv/mm.c` 1-115, `pv/mm.h` 1-185 | its own page tables, LDT base/size | `map_guest_l1e` checks `__addr_ok` and reads the L2E with `get_unsafe`, refusing non-present or superpage L2Es (`mm.c:29-38`); lazy LDT mapping checks the offset against `ldt_ents` (`:66`) and takes a fresh owner-checked page ref plus a validated `PGT_seg_desc_page` type ref, so a racing PTE change cannot point it at a foreign or unvalidated page (`:79-87`); `update_intpte`'s release-build `BUG_ON` (`mm.h:93`) only fires if a PTE changes in bits other than A/D between Xen's read and its cmpxchg; every caller holds the page-table page lock (see item 2). |
| `pv/emulate.c` 1-135, `pv/emulate.h` 1-26 | segment selectors in its registers | descriptor reads go through the per-vCPU GDT/LDT window with `get_unsafe`, LDT bounded by `ldt_ents` (`emulate.c:22-31`); `pv_get_reg`/`pv_set_reg` accept only `MSR_SPEC_CTRL`, anything else crashes only the caller (`:86-124`). |
| `pv/emul-inv-op.c` 1-82 | the instruction bytes at RIP | signature and CPUID bytes read with `copy_from_guest_pv`; faults are injected back as #PF; result goes to the caller's own registers (`:24-61`). |
| `pv/ro-page-fault.c` 1-418 | the instruction that faulted, the value written | PTWR runs only under `page_lock()` of an owned page whose type is still `PGT_l1_page_table` (`:277-290`); `page_lock` (`mm.c:2049-2068`) refuses pages that are not validated or have a zero type count, so a no-longer-used L1 page can't be written through this path; writes must be naturally aligned and inside the faulting page (`:85-86`); the new PTE goes through `get_page_from_l1e(nl1e, d, d)` (`:144`) and the old one is dropped after the update (`:211`); cmpxchg failure drops the new ref (`:192-197`); MMIO read-only emulation is hardware-domain only (`:366-367`). Known: `addr_size` is fixed at 64 for PV64 even in a compat code segment (`:346`), fixed by XSA-551 in `stable-4.19` `43da705865` (tracked by EXP-U24, not in 4.19.6-7); here `cpu_policy` is set (`:357`), so the wrong size only confuses the guest's own emulation. |
| `pv/grant_table.c` 1-333 | `host_addr` (linear or PTE machine address), grant flags | the target L1 page must be owned by the caller, locked with `page_lock` and still typed L1 (`:66-97`, `:156-164`, `:232-270`); PTE flags are built from grant flags only, with NX forced (`:19-34`); replace/destroy requires the PTE to still map the granted frame with matching present/RW bits (`:278-287`); a stolen PTE in unmap-and-replace carries its refs and is put back on any error (`:316-319`); the two page locks are taken one after the other, never nested. In release builds a grant PTE carries the refs `map_grant_ref` took, and they're dropped through `put_page_from_l1e`, consistent with `gnttab_release_host_mappings()` being false for PV. |
| `x86_64/entry.S` 196-246, 509-610 (read for the PV exit and bounce paths) | RIP/RSP/flags it returns to | see `iret.c` and `misc-hypercalls.c` rows; bounce frame clears AC, VM, RF, NT, TF and loads `FLAT_KERNEL_CS/SS` (`:586-592`); zero handler IP crashes the domain (`:595-600`). |

Not built in Qubes R4.3, checked: `emul-gate-op.c` (`obj-$(CONFIG_PV32)`), `shim.c` (`obj-$(CONFIG_PV_SHIM)`, `PV_SHIM` depends on `XEN_GUEST`, unset), `trace.c` (`obj-$(CONFIG_TRACEBUFFER)`); `pv_emulate_gate_op`, `compat_iret`, `compat_set_trap_table` are absent from `xen-syms` (`facts/02-build-config.txt`).

Known, not repeated: XSA-551 (PV emulation `addr_size`/`cpu_policy`, `stable-4.19` `43da705865`), XSA-516 (XPTI root table above 5 TiB, `5d6c8688e9`), both tracked by EXP-U24.

## Item 2: PV MMU in `xen/arch/x86/mm.c`, `physdev.c` and the IRQ helpers they call (review notes)

Tree: Xen 4.19.6 + Qubes `release4.3` `9a0e6ec` (`src/xen-qubes-4.19.6-7` on aws3). Qubes patches touching `mm.c`: `0301` (sub-page R/O MMIO, already C-01 in the TCB audit), `0621`/`1018` (PAT), `1200` (`XENMEM_get_mfn_from_pfn`, already C-02), `0507-0509` (XSA-535). `physdev.c` and `irq.c` are unpatched by Qubes.

### Who can touch what (stubdomain view)

- `mmuext_op` refuses any non-PV page owner (`mm.c:3501-3505`), so a stubdomain can't use it on its HVM target at all. All sub-ops except pin/unpin and clear/copy also need `currd == pg_owner`.
- `mmu_update` lets the stubdomain name its target as page owner (foreign L1 entries in its own page tables). Naming the target as page-table owner is refused with `-EOPNOTSUPP` before any XSM or page lookup, because `paging_mode_refcounts()` is true for HAP (HVM/PVH) domains (`mm.c:4090-4092`); this was first misread in source and corrected by the live probe (`lab/13-pvprobe-final/run.log`, `mmu_update(pt_owner=target, raw write) rc=-95`). L2-L4 updates require page owner == page-table owner (`:4150`, `:4159`, `:4168`). `MMU_MACHPHYS_UPDATE` needs `d == pt_owner` and a non-translated owner (`:4221-4231`).
- `update_va_mapping_otherdomain` writes the caller's own L1 page only.
- `get_pg_owner` (`common/page_alloc.c:2685-2712`) hands back `dom_io`/`dom_xen` to anyone; every PV caller then applies `XSM_TARGET` (`mm.c:3507`, `:4103`, `:4239`, `:4488`), which refuses `dom_xen` and other domains for a stubdomain; `dom_io` skips XSM only in `xsm_mmu_update`, and `get_page_from_l1e` then requires `iomem_access_permitted` for both owners for MMIO (`mm.c:887-914`) and refuses RAM because `dom_io` has no rights over the real owner (`mm.c:972-991`).

### Line ranges read and the guard that holds

| Function (shipped lines) | Guard |
|---|---|
| `l1_disallow_mask`, masks (`mm.c:153-182`), `base_disallow_mask` (`:286-291`) | guests may only set P/RW/U/A/D/AVAIL/AVAIL_HIGH/NX; PSE, PAT/PCD/PWT and (L2-L4) G are refused; cache attributes allowed on L1 only for domains with I/O caps or PCI devices |
| linear-PT helpers with `CONFIG_PV_LINEAR_PT` off (`:745-765`) | `get_lN_linear_pagetable` returns 0, so self-maps and recursive maps are refused |
| `get_page_from_l1e` (`:852-1043`) | MMIO: both page owner and PTE owner need `iomem_access_permitted` (`:890-914`), R/O MMIO forced R/O (`:933-953`), cacheable types forced to UC via `XEN_MSR_PAT` (`:955-967`); RAM: real owner must equal the named owner, or the named owner must differ from the PTE owner and hold `XSM_TARGET` over the real owner (`:972-991`); writable mappings take `PGT_writable_page` except foreign mappings of external-paging owners (`:1006-1012`); special pages refuse non-WB (`:1014-1022`); writable WC mappings are tracked non-coherent (`:1029-1031`) |
| Qubes PAT (`asm/processor.h:71-78`, `asm/page.h:332-340`) | Linux PAT layout leaves a single WC encoding (`_PAGE_WC = _PAGE_PWT`, index 1), so the non-coherent tracking above sees every WC mapping; the forced-UC flip lands on index 3 (UC) |
| `get_page_and_type_from_mfn`, `get_page_from_l2e/l3e/l4e` (`:1059-1188`) | disallow masks per level; next-lower page-table type required |
| `put_page_from_l1e..l4e`, `put_pt_page`, `put_data_pages` (`:1194-1319`) | drop exactly what the matching get took (no type ref for foreign writable maps into external-paging owners, `:1239-1243`); self-references skipped |
| `promote_l1_table..l4_table`, `init_xen_l4_slots`, `fill_ro_mpt`/`zap_ro_mpt` (`:1321-1849`) | same as upstream `stable-4.19` (no drift); per-entry validation with preemption state in `nr_validated_ptes`/`partial_flags`; refs of validated entries dropped on failure; Xen L4 slots overwritten after guest slots validate (`:1840-1845`); L1TF-unsafe non-present entries crash the guest itself (shadow paging not built) |
| `demote_l1..l4_table` (`:1851-2003`) | preemptible teardown, same as upstream |
| `page_lock_unsafe`/`page_unlock` (`:2049-2086`) | lock refused for unvalidated or zero-count pages |
| `mod_l1_entry` (`:2156-2260`) | disallow mask; target gfns translated with `get_page_from_gfn`, so MMIO-direct, grant and foreign p2m types return no page (`:2179-2211`); fast path only if frame and all non-whitelisted flags are unchanged, so cache-attribute changes are revalidated (`:2139-2141`, `:2217`); full path through `get_page_from_l1e(nl1e, pt_dom, pg_dom)`, then temporary ref and old entry dropped |
| `mod_l2/l3/l4_entry` (`:2264-2449`) | Xen-private slots refused (`:2276`, `:2400`); disallow masks; RW on PDEs may use the fast path because linear PTs are off (`:2149-2150`) |
| `cleanup_page_mappings`, `put_page`, `get_page`, `get_page_light`, `page_get_owner_and_reference` (`:2465-2607`) | reference wrap and allocation checks; non-coherent pages flushed before free |
| `validate_page`, `devalidate_page`, `_put_final_page_type`, `_put_page_type`, `_get_page_type` (`:2609-3148`) | upstream 4.19 type machinery: "validate locked" state, TLB flush on type change, IOMMU map/unmap on writable transitions, cache flush of non-coherent pages before page-table use |
| `put_old_guest_table`, `vcpu_destroy_pagetables`, `new_guest_cr3` (`:3179-3407`) | preemptible root-table switch; old base dropped via `old_guest_table` on restart |
| `vcpumask_to_pcpumask` (`:3411-3451`) | bounded by `max_vcpus`, guest bitmap read with `copy_from_guest_offset` |
| `do_mmuext_op` (`:3453-3987`) | PV page owner only; `XSM_TARGET`; `SET_LDT` caps entries at 8192 and needs a page-aligned `__addr_ok` base (`:3844-3845`); cache flushes need `cache_flush_permitted()` (I/O caps); `MARK_SUPER` gone |
| `do_mmu_update` (`:3989-4366`) | see above; HAP page-table owners refused (`:4090-4092`); every L1 write under `page_lock` of a still-L1 page (`:4140-4204`); TLB maintenance for linear/root changes (`:4319-4350`) |
| `steal_page` (`:4386-4470`) | refuses translated domains; needs exactly allocation ref + own ref |
| `__do_update_va_mapping`, `do_update_va_mapping(_otherdomain)` (`:4473-4605`) | caller-owned L1 page, `page_lock`, still L1; flush bitmap through `vcpumask_to_pcpumask` |
| `arch_memory_op` (`:4760-4984`) | `XENMEM_set_memory_map` caps at `E820MAX` and needs `XSM_TARGET` (`:4775-4782`); `d->arch.e820` is only returned to the domain itself (`XENMEM_memory_map`) or used by the PVH dom0 builder, so a stubdomain rewriting its target's map can't affect Xen; machine memory map and PoD target `XSM_PRIV`; Qubes `get_mfn_from_pfn` hardware-domain only (`:4715`) |
| `subarch_memory_op` (`x86_64/mm.c:933-1035`) | M2P MFN list is the long-standing PV ABI; compat list refused with PV32 off; sharing counters return 0 (MEM_SHARING off) |
| `paging_invlpg` (`:6661-6674`) | non-canonical addresses dropped |
| per-domain mappings `create/destroy/free_perdomain_mapping(s)` (`:6363-6588`) | see "LDT window" below |
| `physdev.c` `do_physdev_op` (`:165-627`) | EOI/status bounded by `nr_pirqs` (`:181`, `:265`); EOI bitmap page must be own writable page, set once (`:220-246`); `map_pirq`/`unmap_pirq` on another domain need `XSM_DM_PRIV` (`:108`, `:141`); naming itself fails (`XSM_DM_PRIV` needs `d->target`); APIC/`alloc_irq_vector` `XSM_PRIV`; IOPL capped at 3; IO bitmap handle start-checked with 64K port cap; PCI add/remove and `restore_msi` check `XSM_PRIV` in their callees (`passthrough/pci.c:680`, `:850`, `msi.c:1362`); MSI-X prepare, MMCFG, GSI setup `XSM_PRIV`; `dbgp_op` hardware-domain only |
| `irq.c` `create_irq` (`:261-311`), `map_domain_pirq` (`:2163-2290`), `unmap_domain_pirq` (`:2382-2440`), `allocate_pirq`, `allocate_and_map_gsi_pirq`, `allocate_and_map_msi_pirq` (`:2902-3061`) | caller must itself have access to the IRQ (`:2176`); a non-hardware caller can only forward a GSI it holds as its own pirq (`:2966-2976`); MSI IRQ numbers limited to `[nr_irqs_gsi, nr_irqs)` (`:3016`); MSI needs the PCI device assigned to the target (`pci_get_pdev(d, ...)`, `:2240`); `create_irq(..., true)` grants only the caller and records it as creator so the grant is revoked on destroy (`:297-330`) |

Not line-reviewed in this lane: `arch/x86/msi.c` (`pci_enable_msi`, MSI-X table handling, reached from `map_domain_pirq`), `mm.c` Xen page-table management (`map_pages_to_xen`, `modify_xen_mappings`), sub-page R/O MMIO emulation (dom0/HVM paths, C-01), `mmio_ro_emulated_write`/`mmcfg_intercept_write` (hardware domain only in the PV path).

### The LDT window and `_PAGE_AVAIL0` (checked, not a finding)

`pv_map_ldt_shadow_page` (`pv/mm.c:89-92`) copies the guest's whole PTE (plus RW) into Xen's per-vCPU LDT window, including software-available bits (bit 9, `_PAGE_AVAIL0`, is guest-settable: not in `base_disallow_mask`) and cache attributes. In 4.19, `destroy_perdomain_mapping` frees any page whose per-domain L1 entry has `_PAGE_PRESENT|_PAGE_AVAIL0` (`mm.c:6515-6518`). Upstream changed the LDT code in `staging` `1cc1f4d7a0` (14 Jul 2026, "This happens to be benign right now, but is bad form"); it is not in `stable-4.19` or Qubes 4.19.6-7 (`logs/08-upstream-fix-presence.tsv`).

Why it is benign in 4.19.6-7: the only callers of the per-domain teardown for the GDT/LDT window are `pv_vcpu_destroy` (`x86/domain.c:631`) and `pv_domain_destroy` (`:945`), both after `domain_relinquish_resources` has run `pv_destroy_ldt()` for every vCPU (`x86/domain.c:2452`), which empties each LDT entry and drops its refs; `free_perdomain_mappings` only scans L1 tables whose L2E carries `_PAGE_AVAIL0` (`mm.c:6561`), which the GDT/LDT window's L2Es never do (`create_perdomain_mapping` with `pl1tab`, `:6426-6449`). NX: slot 260 is installed with `__PAGE_HYPERVISOR_RW`, which includes NX (`asm/page.h:354-355`, `mm.c:1686-1687`), so the window is never executable whatever the L1 says. Cache attributes only apply to the guest's own seg-desc page and only for domains with I/O caps. Tracker note only.

### Upstream fixes in scope since 4.19 (presence test)

`logs/07-staging-scope-fixes.tsv` lists 50 `staging` commits since June 2024 with `Fixes:` or XSA tags that touch this lane's files; `logs/08-upstream-fix-presence.tsv` dry-runs each against the shipped tree. Missing and relevant: XSA-551 (`2bd1a40c2a34`), XSA-550 (`5bbc5247c3fb`), XSA-516 (`288fb615858e`), all tracked by EXP-U24; `f78ced6adbae` (IOMMU failure path in `_get_page_type`, already in s1; needs a PV domain with IOMMU page-table sync, which a stubdomain is not); `38d07809794e`/`8dbd9966f82f` (sub-page MMIO, C-01); `1cc1f4d7a047` (above, benign). Missing but not applicable: `61c1d7aafc47` (fixes `fcf91ce9de66`, which is not in 4.19: `pv_domain_initialise` still creates the per-domain L3 at domain creation, `pv/domain.c:406-408`), `03878fba4af1` (PV32 only), `163e49e41960` (HVM monitor semantics), `248096b113fe` (boot), `560c51be8f6a` (compat memory UB, EXP-U19/U24 area), `c3e759967a8a`, `3ac41c60e8d2`, `08aacc392d86` (guest-visible behaviour of its own I/O breakpoints only).

## Item 3: xenoprof (review notes)

Tree: Xen 4.19.6 + Qubes `release4.3` `9a0e6ec`; `CONFIG_XENOPROF=y` in Qubes' `config` (line 82). Files: `common/xenoprof.c` 1-977, `common/compat/xenoprof.c` 1-42 (included from `xenoprof.c:964-967`; `compat_xenoprof_op` is compiled but unreachable: `xenoprof_op` is `-` for HVM in `hypercall-defs.c:269` and PV32 isn't built), `arch/x86/oprofile/xenoprof.c` 1-106, `nmi_int.c` 1-483, `backtrace.c` 1-145, `op_model_ppro.c` 1-346; `op_model_athlon.c` (547) and `op_model_p4.c` (721) were skimmed for guest-controlled inputs only (they act during a dom0 profiling session or in the passive hooks, which only VMX calls). Upstream removed xenoprof in `staging` `69e8aaf9cc`; Qubes `main` (4.22) has no xenoprof.

### What an unprivileged PV domain (a stubdomain) can do

No profiling session ever runs on Qubes (dom0 would have to start one), so `xenoprof_state` stays `XENOPROF_IDLE` and `xenoprof_primary_profiler` stays NULL.

| Sub-op | Gate | Effect for a stubdomain |
|---|---|---|
| any non-`NONPRIV_OP` | `current->domain == xenoprof_primary_profiler` (`xenoprof.c:719-738`) | `-EPERM` |
| `XENOPROF_init` | NONPRIV | copies a CPU-type string, bounded `strlcpy` to 64 bytes (`nmi_int.c:476-483`); `is_primary` only for the hardware domain (`xenoprof.c:665-669`) |
| `XENOPROF_get_buffer` | NONPRIV | first call allocates the domain's buffer, at most 32 xenheap pages plus small structs (`xenoprof.c:239-326`, cap at `:282-285`), cleared before sharing (`:299-300`, the XSA-313 info-leak fix), shared RW with the domain once (`:183-206`; a second share fails `-EBUSY`); also takes global PMU ownership (`:756-759`) |
| `XENOPROF_enable_virq` | NONPRIV | `xenoprof_reset_buf(current->domain)`: unthrottled `printk` if no buffer (`:165-170`; known, advisory 45 patch `0003`), otherwise zeroes its own head/tail; `set_active` returns `-EPERM` unless dom0 put it on the active list (`:359-377`) |
| `XENOPROF_disable_virq` | NONPRIV | `reset_active` returns `-EPERM` for a domain not on the active list (`:379-402`, `:897-898`), so nothing is unshared or released |

Samples are written only into buffers of profiled (active or passive) domains (`xenoprof_log_event`, `:582-642`), which needs dom0. Even then Xen uses its own copy of `event_size` and bounds-checks head/tail read from the shared page (`:535-544`, `:610-612`), which is the XSA-313 "limit consumption of shared buffer data" fix. With `max_samples <= 0` the clamp and `event_size = 0` make every sample a "corrupted buffer" no-op (`:540-544`).

### Observations (tracker-only, no security impact demonstrated)

1. PMU ownership: `XENOPROF_get_buffer` sets the global `pmu_owner` to `PMU_OWNER_XENOPROF` when free (`xenoprof.c:100-119`, `:756`), and a domain that isn't on the active list can never release it (`disable_virq` returns before `release_pmu_ownership`, `:897-901`). Any PV domain can therefore keep HVM vPMU from being used for the rest of the boot. vPMU is off by default in Qubes (`opt_vpmu_enabled`, `cpu/vpmu.c:33`, `:647`) and upstream marks it "Supported, Not security supported" (`SUPPORT.md:847-851`). DoS of an optional feature only.
2. HVM/PVH-reachable passive-domain MSR path on Intel: `vmx_msr_read_intercept` sends reads of `MSR_P6_EVNTSEL(4..7)` to `default:` because its explicit vPMU cases stop at `EVNTSEL(3)` (`hvm/vmx/vmx.c:3400` vs the write side's `EVNTSEL(7)` at `:3715`); `default:` calls `passive_domain_do_rdmsr` (`:3410`). On CPUs whose arch-perfmon leaf reports more than 4 counters (`nmi_int.c:378-387`, `op_model_ppro.c:297-317`, `OP_MAX_COUNTER` 8), `passive_domain_msr_op_checks` (`nmi_int.c:43-57`) runs `ppro_allocate_msr` for that vCPU: it allocates `num_counters` pairs, sets `vpmu->context` to them and clears the vPMU flags (`op_model_ppro.c:229-240`). With vPMU off (the Qubes default) the array is only used by the passive load/save hooks, the guest reads 0, and it is freed in `vmx_vcpu_destroy` (`vmx.c:681`). With vPMU on it overwrites an existing vPMU context pointer (a leak; vPMU is not security supported). `staging` has the same read/write range asymmetry (`vmx.c:3501` vs `:3812`) but no passive hook (xenoprof removed), so this path exists only in xenoprof builds such as Qubes 4.19.
3. The `printk` in `xenoprof_reset_buf` is advisory 45 patch `0003` (known).

Recommendation already in the tracker (advisory 45, verify-carbon-p1 review): build Qubes R4.3 Xen with `CONFIG_XENOPROF=n`. This lane adds two concrete reasons: the PV surface above, and the HVM/PVH MSR path in observation 2, which the hypercall table alone doesn't show.

### XSA-313 comparison

XSA-313 ("multiple xenoprof issues", in the 4.19.6 base per EXP-U24's table) fixed (a) uncleared buffers shared with unprivileged guests and (b) trust in guest-writable head/tail/size. Both fixes are present in the shipped tree (`xenoprof.c:299-300`, `:535-544`). No new variant found.

## Item 4: vMCE and the `mca` hypercall (review notes)

Tree: Xen 4.19.6 + Qubes `release4.3` `9a0e6ec` (no Qubes patch touches `cpu/mcheck/`). Files: `cpu/mcheck/vmce.c` 1-559 (all), `mce.h` 137-176 (bank MSR classification), `mce_intel.c` 1006-1048 (`vmce_intel_rdmsr/wrmsr`), `mce_amd.c` 260-272 (`vmce_amd_rdmsr/wrmsr`), `mce.c` 1341-1380 (`do_mca` entry and gate), `mctelem.c` entry points (producers and consumers listed below), `x86/msr.c` 144-152 and 466-472 (dispatch into vMCE).

### Guest input: MCE MSRs (HVM, PVH and PV qubes)

`guest_rdmsr`/`guest_wrmsr` send only these MSRs to vMCE: `MSR_P5_MC_ADDR`/`MSR_P5_MC_TYPE` (read side only), `0x179-0x17b` (`MCG_CAP`..`MCG_CTL`), `0x280-0x29f` (`MCx_CTL2(0..31)`), `0x400-0x47f` (`MCx_CTL/STATUS/ADDR/MISC(0..31)`), `0x4d0` (`MCG_EXT_CTL`) (`x86/msr.c:144-152`, `:466-472`); a negative return becomes #GP.

| Function | Guard that holds |
|---|---|
| `vmce_rdmsr` (`vmce.c:171-228`) | per-vCPU lock; `MCG_EXT_CTL` only with `MCG_LMCE_P`, otherwise #GP; bank MSRs only if `mce_bank_msr()` |
| `mce_bank_msr`/`mce_vendor_bank_msr` (`mce.h:137-171`) | bank range bounded by the guest's own `mcg_cap` count; Intel CTL2 range bounded the same way |
| `bank_mce_rdmsr` (`vmce.c:92-164`) | `msr & (-MSR_IA32_MC0_CTL \| 3)` maps the 4 registers of any bank below 256; STATUS/ADDR/MISC read `bank[]` only when `bank < GUEST_MC_BANK_NUM` (2) (`:109`, `:119`, `:129`), which matters because a restored `mcg_cap` count may be up to 255 (`vmce_restore_vcpu`, `:71`) |
| `vmce_wrmsr`/`bank_mce_wrmsr` (`vmce.c:234-350`) | `MCG_CAP` read-only; `MCG_CTL` ignored; `MCG_STATUS` only changes the vCPU's own virtual state; `MCG_EXT_CTL` only with LMCE and only the enable bit (`:335`); STATUS/ADDR/MISC accept only zero, bank bounded (`:248-273`) |
| `vmce_intel_rdmsr/wrmsr` (`mce_intel.c:1006-1048`) | CTL2 index bounded (`bank < GUEST_MC_BANK_NUM`); P5 registers read fixed `bank[1]` fields; an index computed from a P5 MSR underflows and is ignored on write |
| `vmce_amd_rdmsr/wrmsr` (`mce_amd.c:260-272`) | reads 0, writes ignored |

A guest that sets `MCIP` in its own `MCG_STATUS` only makes later vMCE injection into itself fail with `-EBUSY` (`vcpu_fill_mc_msrs`, `vmce.c:437-442`).

### Not guest input

- `vmce_restore_vcpu`/`vmce_load_vcpu_ctxt` (`vmce.c:62-86`, `:365-382`): toolstack restore (dom0); capability bits checked against the supported set, `vcpuid` bounded.
- `vmce_enable_mca_cap` (`:543-559`): `HVM_PARAM_MCA_CAP` from the toolstack or the device model (`XSM_TARGET` on the target, EXP-U19's HVMOP area); only adds `MCG_LMCE_P`, and only if the host supports LMCE.
- `inject_vmce`, `fill_vmsr_data`, `unmmap_broken_page` (`:397-541`): run from the host MCE softirq or dom0's `XEN_MC_inject*`.

### The `mca` hypercall

PV-only in the hypercall table (`hypercall-defs.c:294`). `do_mca` checks `xsm_do_mca(XSM_PRIV)` before it copies anything from the caller (`mce.c:1366-1371`), so a stubdomain or any other unprivileged PV domain gets `-EPERM` without any parsing; the error path only logs through `gdprintk` (compiled out in release builds). `mctelem` entries are produced only by the hardware MCE handlers (`mce.c:325`, `:481`, `mce_intel.c:565`, `amd_nonfatal.c:89`) and consumed only by `do_mca` (`mce.c:1401-1425`), so no guest input reaches `mctelem.c`.

### Upstream

`staging` commits touching `cpu/mcheck/` since 4.19 with `Fixes:` tags (`logs/07-staging-scope-fixes.tsv`): `532988dccc19` (mca_allbanks, present in 4.19.6), `a94c5fd8290a` (vendor reporting, present), `c3e759967a8a` (init with an unsupported vendor, boot-time only, missing but not reachable). Result: clean.

## Item 5: compat paths, multicall and hypercall dispatch (review notes)

Tree: Xen 4.19.6 + Qubes `release4.3` `9a0e6ec` (no Qubes patch touches these files). With `# CONFIG_PV32 is not set`, the compat code is reached only by 32-bit HVM callers (`hvm32` column of `hypercall-defs.c`, e.g. a 32-bit guest kernel or firmware at CPL 0); PV64 callers reach only the legacy wrappers in `arch/x86/compat.c`.

| File (lines read) | Guard that holds |
|---|---|
| `common/multicall.c` 1-135 | nesting refused via `_MCSF_in_multicall` (`:45-49`); list range-checked with `guest_handle_okay` (`:51`); each entry dispatched as an ordinary hypercall (`pv_do_multicall_call`, `pv/hypercall.c:89-117`, or `hvm_do_multicall_call`, `hvm/hypercall.c:193-213`) with all its own checks; `iret` forces `mc_exit`; a sub-call that leaves kernel mode (PV) or CPL 0 (HVM) forces `mc_preempt`; a preempted sub-call's continuation is written back before the outer continuation (`:97-124`); flags reset on every exit (`:117`, `:122`) |
| `common/compat/multicall.c` 1-51 | wraps the same code with the compat entry layout; argument widening only (`:15-20`) |
| `arch/x86/hypercall.c` 1-238 | continuation stores at most 6 args into the multicall entry or the caller's own registers (`:26-100`); bad format crashes only the caller; `hypercall_xlat_continuation` crashes only the caller on bogus values (`:111-214`); `arch_do_multicall_call` picks the PV or HVM table by domain type (`:216-227`) |
| `arch/x86/hvm/hypercall.c` 1-223 | CPL 0 required in protected/long mode except the monitor-gated guest request, vm86 refused (`:109-129`); 64-bit mode uses the native table, other modes the compat table with `hcall_compat` set around the call (`:153-176`); allow-lists for `memory_op`, `grant_table_op`, `physdev_op` (`:22-99`; PCI/MMCFG/dbgp physdev ops hardware-domain only) |
| `common/compat/domain.c` 1-148 (`compat_common_vcpu_op`) | `VCPUOP_initialise` for HVM vCPUs goes to `arch_set_info_hvm_guest` under `domain_lock`, only for vCPUs not yet initialised (`:55-66`); the PV-context branch is PV32-only and unreachable; other sub-ops reuse native code whose structure layouts are pinned by `CHECK_` macros (`:15-37`) or translate into the per-vCPU xlat area (`:119-130`) |
| `common/compat/xlat.c` 1-89 | in-place translators with `BUILD_BUG_ON` size checks; the rest are compile-time layout checks |
| `common/event_2l.c` 1-124 | pending/mask/selector bits live in the guest's own `shared_info` and `vcpu_info`; `is_pending`/`is_masked` bound the port by the 2-level ABI maximum (`:74-89`, the XSA-342 hardening). After an HVM guest switches its shared-info width with high ports already bound, `set_pending` may set bits beyond the compat arrays, but still inside the guest's own shared-info page and `vcpu_info` (bit index < 4096 means byte offset < 512; selector bit < 128 stays inside the 64-byte `vcpu_info`), so only the guest's own state can be affected |
| `arch/x86/compat.c` 1-81 | legacy wrappers copy the outer structure once and pass the inner union to the normal handlers (`:18-26`, `:53-79`); `sched_op_compat` acts on the caller's own domain (`:31-50`; a guest-requested soft reset is the toolstack's decision, and XSA-548's soft-reset fix is tracked by EXP-U24) |
| `arch/x86/x86_64/compat/mm.c` 180-337 (`compat_mmuext_op`, reached from 32-bit HVM) | translates at most `COMPAT_ARG_XLAT_SIZE / sizeof(mmuext_op_t)` entries per pass into the xlat area, rejects `NEW_USER_BASEPTR` (`:180-247`); `do_mmuext_op` then refuses any caller without rights over a PV domain (`-EINVAL` for a non-PV owner, `-EPERM` from `XSM_TARGET`, `mm.c:3501-3512`), so the `BUG_ON`-guarded continuation fix-ups (`:272-298`) are reached only by privileged callers |
| `pv/hypercall.c`, generated `hypercall-defs.h:269-309` | see item 1: number > 63 or unassigned gives `-ENOSYS` |

Known and not repeated: the vCPU time-area use-after-free behind `compat_vcpu_op` (`x86_64/domain.c`) found by lane XK-e2e2 (RFC queued, `XK-e2e2/STATUS.md`); XSA-550 (`compat_memory_op`, EXP-U24); `compat_memory_op`, `compat_grant_table_op`, `compat_dm_op` belong to EXP-U19 and the TCB grant-table audit.

Upstream: `staging` fixes touching these files since 4.19 (`logs/07-staging-scope-fixes.tsv`) are present in 4.19.6 (`11ea49a3fda5`, `d2fe9ab3048d`) or belong to other owners (XSA-550, `560c51be8f6a`). Result: clean.

## Not covered by this lane (stated so nobody reads too much into "clean")

- `arch/x86/msi.c` (`pci_enable_msi`, MSI-X table handling) behind `physdev_op` `map_pirq`; only the permission checks in `arch/x86/irq.c` were read.
- `arch/x86/pv/emul-priv-op.c` (in the TCB audit), `x86_emulate/` (s1b), `hvm/dm.c`, `event_channel.c`, `event_fifo.c`, `memory.c`, `compat/memory.c`, HVMOP (EXP-U19), the Qubes patch queue as such (EXP-U16), XSA completeness (EXP-U24).
- `arch/x86/x86_64/domain.c` `compat_vcpu_op` (XK-e2e2 item), `hvm/domain.c` `arch_set_info_hvm_guest`, and `x86/domain.c` `arch_set_info_guest` beyond the PV checks named in item 1.
- `mm.c` Xen page-table management (`map_pages_to_xen`, `modify_xen_mappings`) and the sub-page R/O MMIO emulation (dom0/HVM paths, C-01).
- `op_model_athlon.c` and `op_model_p4.c` were skimmed for guest-controlled input only.
- Live checks ran on the shipped binary in a nested Qubes OS 4.3.2 lab (KSM on at L0) and, for the no-target probe and the MSR probe, on bare-metal perf3bm (KSM off). They confirm the gates, not the absence of every bug; most of the clean list is source review.
