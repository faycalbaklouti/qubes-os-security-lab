VERDICT X43-0027-01: duplicate XSA-551 (CVE-2026-142568; staging 2bd1a40c2a34, stable-4.19 43da705865dd; tracker work/H3-xen-boundary/publish/11327-05-pv-sw-interrupt.md; r44 copy X44-0087-01 in XV-010)
VERDICT X43-0027-02: refuted
VERDICT X43-0027-03: duplicate X44-0087-03 (XV-010, code-note; the function is identical in r43, r44, dev-qubes and staging)
VERDICT X43-0027-04: code-note
VERDICT X43-0028-01: refuted
VERDICT X43-0028-02: duplicate XSA-551 (the pv_ro_page_fault() hunk of staging 2bd1a40c2a34, stable-4.19 43da705865dd)
VERDICT X43-0028-03: code-note
VERDICT X43-0030-01: refuted
VERDICT X43-0031-01: code-note
VERDICT X43-0032-01: duplicate X44-0092-01 (XV-010, code-note; the function is identical in r43)
VERDICT X43-0033-01: duplicate X44-0096-01 (XV-PILOT-C, code-note; map_grant_ref() is identical in r43 and r44)
VERDICT X43-0033-02: duplicate XSA-517 (CVE-2026-79610; staging e0a0823ee0, stable-4.19 6199bad871; r44 copy X44-0096-03)
VERDICT X43-0033-03: code-note
VERDICT X43-0033-04: duplicate X44-0096-02 (XV-PILOT-C, code-note; identical code in r43)
VERDICT X43-0033-05: duplicate tracker 11327-09 (work/H3-xen-boundary/publish/11327-09-gnttab-eperm.md, kit work/XK-e2e2/kits/03-gnttab-eperm; r44 copy X44-0096-04)
VERDICT X43-0034-01: code-note
VERDICT X43-0034-02: needs-lab
VERDICT X43-0035-01: duplicate tracker EXP-U67-01 (work/EXP-U67/finding-01/report.md; reported to security@xenproject.org on 18 Dec 2026, ops/completion-2026-12-12/ACTIONS.md:1069)
VERDICT X43-0035-02: duplicate XSA-520 (staging d543746a48, stable-4.19 3fce8895d9; tracker EXP-U67-D02 in work/EXP-U67/SUMMARY.md:19)
VERDICT X43-0035-03: duplicate upstream c0e548d920 ("xen/gnttab: Fix TOCTOU race in gnttab_set_version()"; in RELEASE-4.22.0 and dev-qubes, not in stable-4.19; not reachable under Qubes defaults)
VERDICT X43-0036-01: duplicate XSA-540 (CVE-2026-142560; staging d2cb35d1b1, stable-4.19 ec3a50438b; r44 copy X44-0099-02)
VERDICT X43-0036-02: code-note
VERDICT X43-0036-03: code-note

# XV-030: second review of the leads of XF43-0027 to XF43-0036

Reviewer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`). The ten reviewed lanes ran only on Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, 42 to 89 assistant messages each, counted from their `out.jsonl`). Source review only: no tests and no test code. I also read two object files the setup lane had already built (`objdump -d` of `grant_table.o` in `build-r43` and `build-r44`), which is reading the shipped code, not running it.

Code read: r43 = `/srv/lanes/xenwave/trees/r43` (Xen 4.19.6 with the qubes-vmm-xen `release4.3` queue, rel 9). Other trees: r44 (`trees/r44`), QubesOS/xen `dev-qubes` 119f9b8f47 (`/srv/qubes-lab/repos/xen`, fetched 21 Dec 05:10Z), and upstream `staging` 4d908c5ec8 (18 Dec), `stable-4.19` f671f965a5 and `stable-4.22` 59e7e39179 from `XEN-WAVE-SETUP-20261219/work/xen.git`. Line numbers are r43 unless a line says otherwise.

## Qubes defaults that decide reach

- Build: `CONFIG_PV=y`, `# CONFIG_PV32 is not set`, `# CONFIG_SHADOW_PAGING is not set`, `# CONFIG_BIGMEM is not set`, `# CONFIG_XSM is not set`, `# CONFIG_DEBUG is not set`, `CONFIG_SPECULATIVE_HARDEN_LOCK=y` (`xen/.config:22-29, 73, 83, 140`). Without `CONFIG_DEBUG`, `NDEBUG` is defined (`xen/include/xen/config.h:92-94`), `ASSERT()` and `ASSERT_UNREACHABLE()` compile to nothing, and `_PAGE_GNTTAB` is 0 (`xen/arch/x86/include/asm/page.h:350-352`).
- Grant tables are v1 only. Qubes patch 1015 sets `GNTTAB_MAX_VERSION` to 1 (`grant_table.c:185-189`). `grant_table_init()` refuses a larger per-domain maximum (1999-2003) and starts every table at version 1 (2026). `gnttab_set_version()` answers `-ENOSYS` to a request for version 2 (3236-3237).
- PV domains: dom0 and the device-model stub domains of HVM qubes. libxl builds a stub domain with one vCPU (`tools/libs/light/libxl_dm.c:2329`) and without PCI devices. A qube a user switches to `virt_mode=pv` is not a default.
- HVM and PVH guests can only use eight grant-table ops; `GNTTABOP_cache_flush`, `GNTTABOP_transfer` and `GNTTABOP_unmap_and_replace` are not among them (`xen/arch/x86/hvm/hypercall.c:41-64`).

## X43-0027-01 | xen/arch/x86/pv/emul-priv-op.c:1418 | software-interrupt emulation decodes with no CPU policy and a zero address size

Code: `pv_emulate_sw_interrupt()` (1414-1450) sets only `.regs` and `.lma` in its context (1418-1421), so `cpu_policy` is NULL and `addr_size` is 0 when `x86_decode_insn()` runs (1433). Its sibling `pv_emulate_privileged_op()` sets both (1345, 1364).

Reach: `do_general_protection()` calls it for an `INT n` from a PV vCPU when `permit_softint()` accepts the DPL the guest put in its own trap table (`traps.c:1295-1305`). Under Qubes defaults: dom0 and the one-vCPU stub domains.

Effect: with a zero address size the fetch address is cut to 32 bits, and the decoder can read through the NULL policy pointer, which crashes Xen. The XSA-551 fix's commit message describes the same crash.

Newer code: fixed upstream by XSA-551 (staging 2bd1a40c2a34, stable-4.19 43da705865dd, stable-4.22 0de4c39a865c). Not in the r43 queue (release4.3 60777e8 ends at `0514-xsa552-4.19-2.patch`), not in r44 (main 9b0525d), and not in dev-qubes 119f9b8f47 (same function at 1442-1478). Staging now sets both fields (staging 1430-1476).

Earlier reports: our tracker note 11327-05 (3 Dec), `work/N1-xen-fresh/qubes-packaging-status.md:16` (the Qubes XSA tracker lists XSA-551 as not affecting Qubes because it is DoS only; a compromised stub domain could still crash the host), and XV-010 for the r44 copy.

## X43-0027-02 | xen/arch/x86/pv/emul-priv-op.c:1029 | MSR read fallback for guests without a #GP handler

Code: when `read_msr()` fails and the vCPU has no #GP handler, it runs `rdmsr_safe(reg, tmp)` on the host and, if that read works, gives the guest 0 and no exception (1028-1036).

Why this is not a defect: the host value goes into `tmp` and is dropped; the guest always gets 0 (1033). All the guest learns is whether the MSR exists, and it learns that only once: when the read fails, the #GP goes to a vCPU with no handler and `create_bounce_frame` crashes the domain (`xen/arch/x86/x86_64/entry.S:595-599`). The `msr_relaxed` path does the same kind of read (1013). The fallback is deliberate: upstream 6eef0a9926 (Jan Beulich, 12 Mar 2021, "x86/PV: conditionally avoid raising #GP for early guest MSR reads") added it for PV Linux 4.13 and older, which read MSRs before installing a #GP handler. The same fallback is in r44, dev-qubes and staging.

## X43-0027-03 | xen/arch/x86/pv/emul-priv-op.c:193 | I/O bitmap fault reported at the wrong address

Code: `guest_io_okay()` copies two bytes of the guest's I/O bitmap (186). On a partial copy it reports the #PF at `addr + bytes - rc` (193), where `bytes` is the I/O width (1, 2 or 4). The first byte that wasn't copied is `addr + 2 - rc`, so the address is one byte low for 1-byte accesses and two bytes high for 4-byte ones.

Reach: a PV vCPU whose IOPL doesn't allow the port and whose bitmap (`PHYSDEVOP_set_iobitmap`) covers the port but isn't mapped (176-186). Under Qubes defaults: dom0 and the stub domains.

Effect: a wrong CR2 in the #PF injected into the same vCPU. Nothing outside that domain changes.

Newer code: unchanged in r44 (197), dev-qubes (198) and staging (198). No XSA. My reading agrees with XV-010's code-note for X44-0087-03.

## X43-0027-04 | xen/arch/x86/pv/emul-priv-op.c:232 | the 0xcf8 value is read again between the permission check and the access

Code: `pci_cfg_ok()` reads `currd->arch.pci_cf8` several times to decide (232-254). `guest_io_read()` and `guest_io_write()` then read it again to make the access (303, 444). A write to port 0xcf8 from another vCPU of the same domain (436) can change the value in between. So the read-only map, the XSM hook and `pci_conf_write_intercept()` may check a different device or register than the one accessed.

Reach: only the hardware domain; `pci_cfg_ok()` returns false for every other domain (229-230). Under Qubes defaults that is dom0, which is trusted.

Effect: dom0 could get past Xen's own guards on PCI config writes (the read-only map, the MSI and MSI-X intercepts) by racing its own vCPUs. No guest reaches it.

Newer code: the same reads in r44 (228-265), dev-qubes and staging (229-266, renamed to `pci_sbdf_t` only). HVM's own 0xcf8 handling reads the value once (`hvm/io.c:309, 340` with `ACCESS_ONCE`, `hvm/ioreq.c:267`). Earlier reports: none found.

## X43-0028-01 | xen/arch/x86/pv/ro-page-fault.c:162 | PAE upper-half fix-up skips the L1TF check

Code: `ptwr_emulated_update()` clears `_PAGE_PRESENT` in a PAE upper-half write that `get_page_from_l1e()` refused (146-163). It doesn't call `pv_l1tf_check_l1e()` on the result, as the not-present path does (137-141).

Why it can't be reached: the branch needs `is_pv_32bit_domain(d)` (147). With `CONFIG_PV32` unset that function is the constant `false` (`xen/include/xen/sched.h:1135-1142`), so the branch is the `X86EMUL_UNHANDLEABLE` return at 150-152. The code is the same in r44, dev-qubes and staging; it matters only for builds with `CONFIG_PV32=y`.

## X43-0028-02 | xen/arch/x86/pv/ro-page-fault.c:346 | page-table write emulation assumes a 64-bit code segment

Code: `pv_ro_page_fault()` takes `addr_size`, `sp_size` and `lma` from the domain type (346-351) and never reads the CS descriptor. A PV guest kernel running 32-bit code gets its page-table write decoded as 64-bit code.

Reach: a PV guest kernel with writable page tables writing to its own L1 table (`fixup_page_fault()`, `traps.c:1562-1578`). Under Qubes defaults: dom0 and the stub domains.

Effect: the emulator may run a different instruction than the one the guest executed. Every write still goes through `ptwr_emulated_update()`, which allows only aligned writes inside the faulting page (85-91) and validates the new entry (144). `cpu_policy` is set here (357), so this hunk doesn't reach the NULL pointer of X43-0027-01. The effect stays in the guest.

Newer code: staging reads the descriptor, refuses L together with D/B and takes the sizes from it (staging 416-496). r44 and dev-qubes still have the r43 code. XSA-551's commit message names this function ("pv_ro_page_fault() assumes PV64 domains are always running in a 64bit code segment").

## X43-0028-03 | xen/arch/x86/pv/ro-page-fault.c:54 | zero-length instruction fetch accepts any branch target

Code: the emulator checks a near branch target with `insn_fetch(ip, NULL, 0)` (`jmp_rel`, `x86_emulate/x86_emulate.c:313-324`, used by near CALL at 2535-2543). `ptwr_emulated_insn_fetch()` hands this to `copy_from_guest_pv()`, which returns 0 for a zero length at any address (`usercopy.c:132-140`; `memset(NULL, 0, 0)` writes nothing). So the hook says OKAY even for a non-canonical target. The privileged-op hook refuses `bytes == 0` (`emul-priv-op.c:1290-1291`).

Reach: a PV guest kernel whose CALL pushes its return address into its own read-only L1 table. Under Qubes defaults: dom0 and the stub domains.

Effect: the emulated CALL makes the push (validated by `ptwr_emulated_update()`) and sets RIP to the non-canonical target, where hardware raises #GP before pushing. The guest then takes the #GP when Xen returns to it (the `iretq` fault is handled through the pre-exception table, `x86_64/entry.S:244-245`). A PV guest can already return to any RIP with `HYPERVISOR_iret` (`pv/iret.c:81`), so no new Xen state is reached. Only the guest's own fault semantics are wrong.

Newer code: unchanged in r44 (51-64), dev-qubes and staging. No XSA. Earlier reports: none (XF44-0089 listed the r44 copy as clean).

## X43-0030-01 | xen/arch/x86/traps.c:1460 | spurious-fault page walk and a TLB flush inside map_domain_page()

Code: `spurious_page_fault()` walks the current page tables with interrupts off (1531-1533). The protection is that a type change of a page-table page must IPI this CPU (`mm.c:3056-3069` uses `FLUSH_NO_ASSIST` for such pages), and the IPI waits while interrupts are off. The lead says `map_domain_page()` in the walk (1451, 1460, 1471, 1482) can run `flush_tlb_local()`, which moves this CPU's flush clock forward so that `tlbflush_filter()` drops it from the IPI mask.

Why it can't be reached in the Qubes build: that flush is in the mapcache path (`domain_page.c:102-111` and the wrap handling after 114). In a release build `map_domain_page()` returns the directmap address for every frame up to `PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))` (`domain_page.c:71-74`), which is 5 TiB of physical address with `CONFIG_BIGMEM` unset (`asm/config.h:233-236`). `mapcache_domain_init()` doesn't set up a mapcache at all unless memory hotplug is reported or RAM goes past that limit (`domain_page.c:233-236`). The race also needs a second vCPU of the same PV domain to retype the table, and stub domains have one vCPU. Debug builds and hosts with RAM above 5 TiB do use the mapcache; the lead's reasoning would need a closer look there. In r44, dev-qubes and staging the walk differs only in `l*e_read()` instead of `l*e_read_atomic()`.

## X43-0031-01 | xen/arch/x86/x86_64/traps.c:207 | diagnostic page walk reads tables another vCPU can rewrite

Code: `show_page_walk()` (207-267) walks the current CR3 with `map_domain_page()`, with interrupts on and no page references. Each level's frame comes from the entry read one level up (222, 234, 248, 262); the only check is `mfn_valid()`.

Reach: `pv_inject_event()` calls it when a PV vCPU takes a #PF it has no handler for (`pv/traps.c:86-94`). The other callers (`traps.c:791, 1663`) are on the way to a panic anyway. For the walk to read guest-chosen data, another vCPU of the same domain must unhook a table, retype it writable and fill it while this CPU is between two reads. The retype's flush IPI is answered at once because interrupts are on. Under Qubes defaults the only PV domain with more than one vCPU is dom0; stub domains have one vCPU.

Effect if reached (a PV guest with two vCPUs, which Qubes has only when a user picks `virt_mode=pv`, and any upstream PV guest): Xen reads entries from frames the guest names and passes them to `printk()`. Above the prebuilt range the directmap maps only E820 RAM (`setup.c:1511-1630`), so a frame that is `mfn_valid()` but not RAM can fault in Xen and panic the host. A test for upstream would look for a "FATAL PAGE FAULT" at a directmap address with `show_page_walk()` in the call trace, triggered from a 2-vCPU PV guest.

Newer code: the function moved into `traps.c` (r44, and dev-qubes 320-380) with the same body and is still called from `pv_inject_event()` (dev-qubes `pv/traps.c:97`). No XSA (`xsa-history.tsv` lists XSA-254, 293 and 294 for this file). Earlier reports: none.

## X43-0032-01 | xen/arch/x86/hvm/grant_table.c:29 | failed grant p2m insert can leave the entry in place

Code: `create_grant_p2m_mapping()` returns `GNTST_general_error` when `p2m_add_page()` fails (29-32). `p2m_add_page()` doesn't remove a grant entry that `p2m_set_entry()` wrote before failing; its clean-up skips grant types (`mm/p2m.c:753-780`).

Reach: every HVM or PVH `GNTMAP_host_map`, but the failure after the leaf write needs an IOMMU map or IOTLB flush failure (`p2m-ept.c:970-983`) or an altp2m failure (994-999). altp2m isn't active in Qubes (`altp2m.c:570-571` returns 0), and IOMMU failures crash any domain that isn't the hardware domain (`drivers/passthrough/iommu.c:369-370, 502-503`).

Effect: a stale grant entry only in a domain that is being crashed. The code is the same in r44, dev-qubes and staging, and my reading agrees with XV-010's code-note for X44-0092-01.

## X43-0033-01 | xen/common/grant_table.c:1361 | undo path recomputes a status pointer with the old v2 layout

Code: for reserved refs, `undo_out` sets `status = &shah->flags` (1359-1362), where `shah` was computed earlier for v2. After a v2 to v1 switch that address is the flags of entry `2 * ref`.

Reach: needs grant tables v2, which this build refuses (patch 1015). Effect: wrong `GTF_reading`/`GTF_writing` bits in the granting domain's own table. Still present in dev-qubes and staging. XV-PILOT-C's code-note for X44-0096-01 covers the same code.

## X43-0033-02 | xen/common/grant_table.c:1351 | undo path misses a v2 to v1 to v2 change

Code: the test at 1351-1352 compares only the version with whether `status` points into `shah`, so after a v2 to v1 to v2 change `status` still points into a freed status frame. This is XSA-517, fixed by e0a0823ee0 (staging) and 6199bad871 (stable-4.19). RELEASE-4.19.6 and the r43 queue lack it; dev-qubes has it.

Reach: v2 only, refused by patch 1015. XV-PILOT-C records that the Qubes XSA tracker lists XSA-517 as not affecting Qubes.

## X43-0033-03 | xen/common/grant_table.c:967 | grant search loop starts at a guest-supplied index with no speculation barrier

Code: `grant_map_exists()` starts at `*cur_ref`, the continuation value the guest controls through the `GNTTABOP_cache_flush` command word, and calls `active_entry_acquire(rgt, ref)` (965-969). The loop bound keeps `ref` below `nr_grant_entries()`, but a mispredicted loop entry can compute `rgt->active[ref / ACGNT_PER_PAGE]` for a `ref` of up to about 2^20, past the end of the array.

Reach: only through `GNTTABOP_cache_flush` on a frame owned by another domain (`_cache_flush()`, 3625-3629), which HVM and PVH guests can't call. Under Qubes defaults: dom0 and the stub domains.

Effect: a speculative load of one pointer from beyond the array. `spin_lock()` ends with `block_lock_speculation()` (`xen/include/xen/spinlock.h:241-245`), an lfence with `CONFIG_SPECULATIVE_HARDEN_LOCK=y`, so the reads of `act->pin`, `act->domid` and `act->mfn` can't run on the wrong path. What is left is a hardening gap.

Newer code: x86 no longer implements the op in r44 and dev-qubes (upstream 5642a6055c, "x86/gnttab: do not implement GNTTABOP_cache_flush", in RELEASE-4.22.0). Backporting that commit to r43 would remove this path along with X43-0035-01 and X43-0035-02.

## X43-0033-04 | xen/common/grant_table.c:1339 | undo path ignores a failed host-mapping removal

Code: `undo_out` ignores the result of `replace_grant_host_mapping()` (1339) and then drops the type and general references (1343-1347).

Reach: `host_map_created` is true at `undo_out` only when the IOMMU block fails (1246-1315). That block runs only for `ld != rd` with `gnttab_need_iommu_mapping(ld)`, that is, a PV domain with IOMMU mappings. Under Qubes defaults only dom0 qualifies.

Effect: page references can end up below the number of mappings. Only dom0 reaches it. The code is identical in r44, dev-qubes and staging. XV-PILOT-C's code-note for X44-0096-02 covers it.

## X43-0033-05 | xen/common/grant_table.c:515 | -EPERM for MMIO frames hits ASSERT_UNREACHABLE()

Code: `check_get_page_from_gfn()` returns `-EPERM` for `p2m_mmio_direct` (`memory.c:1949-1956`). The switch in `get_paged_frame()` has no case for it (506-520) and reaches `ASSERT_UNREACHABLE()` before returning `GNTST_bad_page`.

Effect: an assertion only in debug builds. The Qubes release build returns the correct `GNTST_bad_page`. Same in r44, dev-qubes and staging. Tracker item 11327-09 already records this, and its sibling in `hvmemul_acquire_page()` is V-PILOT-01 (see V-030-04).

## X43-0034-01 | xen/common/grant_table.c:1467 | map->ref read twice, only the second copy checked

Code: `unmap_common()` reads `map->ref` twice with plain loads (1467-1468). Only the second copy, `ref`, is bounds-checked (1478) and compared again under the active-entry lock (1502-1503). `unmap_common_complete()` later uses the first copy, `op->ref`, to find the active and shared entries (1626-1631). If the two reads differed, that function would touch an entry nobody checked.

Why only a code note: the compiled code reads the field once. In the r43 build (gcc 14.3.1 with the package flags), `grant_table.o` loads `map->ref` into `%r15d` at `unmap_common.constprop.0+0xe7` (0x17b7), stores that register to `op->ref` at 0x17bb, and uses the same register for the bounds check (0x17c7) and the re-check under the lock (0x1829). The r44 build does the same (0x1a47). In the shipped hypervisors `op->ref` therefore always equals the checked `ref`. Another compiler could emit two loads; reading the field once into the local would remove that dependence.

Reach: any guest that unmaps a grant. Newer code: the two reads are still in dev-qubes and staging. XV-011 also called the r44 copy (X44-0097-01) a code-note, but that verdict came from the Gemini fallback, so this is the first reading by another model family.

## X43-0034-02 | xen/common/grant_table.c:1448 | unmap returns two bytes of old hypervisor stack as its status

Code: `gnttab_unmap_grant_ref()` keeps `common[GNTTAB_UNMAP_BATCH_SIZE]` on its stack with no initialiser (1703). `unmap_grant_ref()` fills in the inputs and `done`, `new_addr`, `rd` and `mfn`, but not `status` (1682-1690). It then copies `common->status` into `op->status` (1693), and the caller copies that to guest memory (1716). When `rcu_lock_domain_by_id(map->domid)` fails, `unmap_common()` calls `domain_crash(ld)` and returns without setting `status` (1444-1450). In the r43 binary that path tail-calls `__domain_crash` with no store to the status field (`unmap_common.constprop.0.cold+0x33c` to `+0x36b`). `gnttab_unmap_and_replace()` has the same path (1759, 1781), see V-030-03.

Reach: the granting domain must be gone while the mapping domain still has a live maptrack entry for it. A dying domain stays in the domain hash while any of its pages is allocated, because the first assigned page takes a domain reference and the last freed page drops it (`page_alloc.c:2417-2418, 2543, 2572`). A grant mapping holds a page reference, so only a mapper that can drop that reference itself gets here. A PV domain can: when it overwrites the PTE of its grant mapping, `put_page_from_l1e()` drops the reference as for any page, because the grant-PTE check is compiled out when `_PAGE_GNTTAB` is 0 (`mm.c:1224-1243`). Under Qubes defaults this needs a compromised stub domain, a cooperating domain that grants it a page and then shuts down, and a third domain that maps the stub domain's hypercall buffer to read the result, since the crashed stub domain never runs again. HVM and PVH mappers can't drop the reference, so they never reach this path.

Effect: two bytes of stale hypervisor stack go into the crashing domain's memory per run. What they hold depends on what ran on that CPU before.

What a lab test should observe: preset the status field of the unmap operation in the stub domain's buffer to a sentinel such as 0x7fff. Unmap a handle whose granting domain is already destroyed. The hypervisor log shows "Could not find domain", the stub domain is crashed, and a third domain that maps that buffer page reads a status value that is neither the sentinel nor any `GNTST_*` code.

Newer code: unchanged in r44 and dev-qubes. The r44 `unmap_common()` differs only in `int16_t rc;` with no initialiser; `rc` isn't the copied field. This is the same defect as X44-0097-03, which XV-011 also judged needs-lab but only on Gemini 4 Carbon. This lane is the cross-family confirmation, and one lab test on r43 (for example perf3bm, 4.19.6) covers both trees. Earlier reports: none; EXP-U67 listed the unmap path as clean (`work/EXP-U67/covered-clean.md:74`). Priority looks low: three cooperating domains and one stub-domain crash per two bytes.

## X43-0035-01 | xen/common/grant_table.c:3640 | cache flush runs past the end of the page

Code: `_cache_flush()` adds the guest's offset to the mapped page (3639-3640). The x86 helpers turn any length up to 4096 into order 0 (`asm/flushtlb.h:188-199`), `flush_area_local()` makes that a 4096-byte `cache_flush()` (`flushtlb.c:238-253`), and `cache_flush()` starts at the unaligned pointer (273-302). So with a non-zero offset, CLFLUSH runs into the next directmap page, which isn't mapped when the frame is the last one of an E820 RAM range above the prebuilt directmap (`setup.c:1604-1623`).

Reach: PV guests only; under Qubes defaults dom0 and the stub domains. Effect: a page fault in Xen with no fixup, so the host crashes, when the guest's frame sits below an unmapped page.

Newer code: x86 has not implemented the op since upstream 5642a6055c (in RELEASE-4.22.0 and dev-qubes); stable-4.19 and r43 still do. My reading matches tracker report EXP-U67-01.

## X43-0035-02 | xen/common/grant_table.c:3619 | page reference leaked on the no-grant-table error path

Code: `page_get_owner_and_reference()` takes a reference (3618). The `-EPERM` return for an owner without a grant table doesn't drop it (3619-3623). dev-qubes and staging add `if ( owner ) put_page(page);` there (XSA-520: staging d543746a48, stable-4.19 3fce8895d9). Reach: PV guests naming a frame of `dom_io` or `dom_xen`. Effect: one leaked page reference per call. r43 lacks the stable-4.19 fix. EXP-U67-D02 records that the Qubes XSA tracker rates XSA-520 as not affecting Qubes.

## X43-0035-03 | xen/common/grant_table.c:3240 | version compared before taking the write lock

Code: `gnttab_set_version()` compares `gt->gt_version` with the request before `grant_write_lock()` (3240-3243) and doesn't compare again under the lock, so two concurrent requests for the same new version both run the switch.

Reach under Qubes defaults: none. Tables start at version 1 (2026) and version 2 is refused with `-ENOSYS` (3236-3237), so every request returns before the lock.

Newer code: upstream c0e548d920 (22 May 2026) moves the check under the lock. It is in RELEASE-4.22.0 (r44 3225-3229) and dev-qubes, not in stable-4.19 or r43.

## X43-0036-01 | xen/common/grant_table.c:4296 | status-frame numbers returned without page references

Code: for the status table, `gnttab_acquire_resource()` collects frame numbers (4295-4296) and drops the lock (4302) without taking references. The caller maps them afterwards (`memory.c:1341-1362`), so a concurrent v2 to v1 switch could free them first.

Reach: the status case needs `gt_version == 2` (4268-4270), which patch 1015 rules out. Newer code: XSA-540 keeps v2 status frames for the domain's lifetime (staging d2cb35d1b1, stable-4.19 ec3a50438b, stable-4.22 2dcc2b95c1), which closes the window. It is in neither Qubes queue.

## X43-0036-02 | xen/common/grant_table.c:4296 | resource frame index not clamped for speculation

Code: the loop reads `vaddrs[frame + i]` with no `array_index_nospec()` (4295-4296). The bounds come from `gnttab_get_shared_frame_mfn()` on `final_frame` and the `if ( rc ) goto out` at 4292. `acquire_resource()` only keeps `frame + nr_frames` within 32 bits (`memory.c:1275-1277`), so on a mispredicted `rc` check `frame` can be far past the `shared_raw` array.

Reach: `XENMEM_acquire_resource` needs `XSM_DM_PRIV` over the target (`memory.c:1283`): dom0 or the target's stub domain.

Effect in r43: the speculatively loaded pointer only goes through `virt_to_mfn()`, which in 4.19 is arithmetic with global masks (`x86_64/page.h:37-49`, `xen/include/xen/pdx.h:192-196`), and is stored to `mfn_list` on the stack. No load depends on it, so there is nothing to time. That makes it a hardening gap.

Other tree: r44 differs. Its build uses `CONFIG_PDX_OFFSET_COMPRESSION=y` (`build-r44/xen/.config:75`), where `virt_to_mfn()` indexes `pdx_pfn_lookup[]` with bits of the value (r44 `pdx.h:239-243`). That is a dependent load, which supports the needs-lab verdict XV-011 gave X44-0099-01 on Gemini 4 Carbon. dev-qubes and staging are unchanged.

## X43-0036-03 | xen/common/grant_table.c:4324 | grant frame index cut to 32 bits

Code: `gnttab_map_frame_begin()` takes `idx` as `unsigned long` (4308) but passes it to `gnttab_get_status_frame_mfn()` and `gnttab_get_shared_frame_mfn()`, which take `unsigned int` (4151, 4191). `XENMEM_add_to_physmap` with `XENMAPSPACE_grant_table` passes the guest's 64-bit index unchanged (`mm/p2m.c:2008-2012`). So the high bits are dropped, and an index such as 2^32 + 3 maps grant frame 3 instead of failing.

Reach: any HVM or PVH guest (this is how it maps its grant table), and a stub domain on its target. Effect: the domain gets one of its own grant frames, the same one it gets by asking for the truncated index. Nothing outside the domain changes. Same in r44, dev-qubes and staging.
