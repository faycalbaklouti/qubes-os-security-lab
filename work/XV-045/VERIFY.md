# XV-045: second-family check of the leads from XF44-0344 to XF44-0354

VERDICT X44-0344-01: code-note
VERDICT X44-0344-02: code-note
VERDICT X44-0344-03: code-note
VERDICT X44-0344-04: duplicate X44-0369-01 (XF44-0369, vmac.c:722: the same truncated frame-table length passed to vhash_update(), with the release-binary disassembly; no verifier has ruled on it yet; my reading: code-note)
VERDICT X44-0346-01: duplicate XF44-0290 (FINDINGS.md, note on mmconfig_64.c:164-180: the same unlocked disable racing lockless readers, recorded there as dom0 only and not as a lead; my reading: code-note)
VERDICT X44-0348-01: duplicate tracker patches/verified/post-saturation/p1-xen-419/0007-bunzip2-do-not-read-past-the-end-of-the-input-after-.patch (my reading: code-note)
VERDICT X44-0348-02: duplicate tracker patches/verified/post-saturation/p1-xen-419/0009-bunzip2-fix-off-by-one-in-the-selector-MTF-index-che.patch (my reading: code-note)
VERDICT X44-0348-03: duplicate tracker patches/verified/post-saturation/p1-xen-419/0008-bunzip2-bound-run-lengths-before-the-run-counters-ca.patch (my reading: code-note)
VERDICT X44-0349-01: code-note
VERDICT X44-0349-02: code-note
VERDICT X44-0349-03: duplicate upstream cf76c4b8c79f "EFI: refine cfgfile buffer allocation" (in dev-qubes; staging only in the tracker's stable-4.22 comparison of 15 Dec; not in r44; the bug came with df75f77092c1, which r43 does not have; my reading: code-note)
VERDICT X44-0350-01: code-note
VERDICT X44-0350-02: code-note
VERDICT X44-0351-01: refuted
VERDICT X44-0351-02: code-note
VERDICT X44-0352-01: code-note
VERDICT X44-0352-02: duplicate X44-0321-04 (XF44-0321, bzimage.c:129: no decompressor called from bzimage_parse() is told the output buffer size, perform_gunzip() included; XV-042 verdict code-note)
VERDICT X44-0353-01: code-note
VERDICT X44-0353-02: code-note
VERDICT X44-0353-03: duplicate tracker patches/verified/saturation/s1-xen-boot/0009-libelf-clear-elf-xdest_base-on-error-paths-in-elf_lo.patch (my reading: code-note, latent)

## What was checked, and how

I read every lead against r44 (`/srv/lanes/xenwave/trees/r44`, Xen 4.22.0 plus the qubes-vmm-xen `main` queue): the line itself, its callers, the checks before it and the state it touches. Line numbers are r44 unless marked.

Newer code is QubesOS/xen `dev-qubes` HEAD `119f9b8f47a2` (`4.23-dev-636-g119f9b8f47`, lab host). I hashed every lead file in both trees. srat.c, tboot.c, mmconfig-shared.c, mmconfig.h, bunzip2.c, decompress.c, ebmalloc.c, pe.c, the three libelf files, vmac.c and bzimage.c are byte-identical. For the other lead files, the diff (`evidence/devqubes-diff.txt`) leaves every lead location unchanged except `read_section()` (X44-0349-03). r43 has the same code at every lead except X44-0349-03; the r43 lines are given below.

Earlier reports: I searched the tracker (HEAD `6d30ee71f`, 21 Dec 08:05 UTC) and every FINDINGS.md, VERIFY.md and VARIANTS.md under R/ for the functions involved (`evidence/earlier-records.txt`, `evidence/related.txt`). `xsa-history.tsv` lists XSA-273 for srat.c and efi/boot.c (L1TF, other lines) and XSA-55 and XSA-164 for libelf. XSA-164 added the zeroing in `elf_set_xdest()`, which is why X44-0353-03 leaks no stack data. None of the leads is an XSA site.

These facts decide the reach of most leads:

| Fact | Where |
|---|---|
| XSM is off. `XSM_PRIV` means the control domain only; a device-model stub domain passes `XSM_DM_PRIV` and `XSM_TARGET` checks for its target, nothing more | `xen/.config:83`, `xsm/dummy.h:78-105` |
| Release build: `ASSERT()` is compiled out, and `map_domain_page()` has an `NDEBUG` direct-map fast path | `.config:140`, `domain_page.c:71-74` |
| PV64 domains, which include every Qubes stub domain, call `do_physdev_op()` directly. HVM and PVH callers get a short list, and `PHYSDEVOP_pci_device_add` only as hardware domain | `hypercall-defs.c:270`, `hvm/hypercall.c:87-93` |
| `CONFIG_TBOOT=y`, but the tboot code acts only after a tboot launch (`g_tboot_shared`, set from `tboot=`). dom0 always gets `XEN_DOMCTL_CDF_s3_integrity` | `.config:31`, `tboot.c:382-385`, `setup.c:1042` |
| S3 runs only on dom0's `XENPF_enter_acpi_sleep` (`xsm_platform_op(XSM_PRIV)`), as a tasklet on CPU 0 | `platform_hypercall.c:254`, `acpi/power.c:381` |
| bunzip2, gzip, the EFI boot code and the hypervisor's libelf are `.init` code, freed in `init_done()` before any domU exists | `common/Makefile:67`, `gzip/Makefile:1`, `libelf/Makefile:5-6`, `__init` on every efi/boot.c function |
| dom0's libxenguest copy of libelf parses only dom0-owned images under Qubes defaults: VM kernels from dom0, pvgrub2-pvh, hvmloader, the stub-domain kernel. `readnotes` is a dom0 utility the wave leaves out | `tools-selection.tsv:456`, XF44-0354 CLASS.md |
| Qubes UEFI installs boot Xen through GRUB multiboot2. `efi_multiboot2()` calls `efi_exit_boot()` but none of `get_argv()`, `get_parent_handle()`, `read_section()`, `read_file()` or `pe_find_section()`. `efi_start()` runs only for a direct `xen.efi` boot or the optional unified image (qubes-vmm-xen-unified, chainloaded by GRUB) | `efi-boot.h:824-960`, qubes-vmm-xen-unified `25_unified_xen_linux` |

## X44-0344-01 | srat.c:44 | pxm_to_node() indexes pxm2node[] with a stub domain's value and no speculation clamp

What the code does. `PHYSDEVOP_pci_device_add` with `XEN_PCI_DEV_PXM` copies a 32-bit `pxm` from the caller (drivers/pci/physdev.c:39-47). It then calls `pxm_to_node(pxm)` (49) before `pci_add_device()` runs `xsm_resource_plug_pci(XSM_PRIV)` (passthrough/pci.c:683). `pxm_to_node()` checks `pxm < ARRAY_SIZE(pxm2node)` (64 entries of 8 bytes; `CONFIG_NR_NUMA_NODES=64` in the r44 build's `include/config/auto.conf`) and then reads `pxm2node[pxm]` (srat.c:44-45), without `array_index_nospec()`.

Reach. Any PV64 domain, so every Qubes stub domain: `do_physdev_op()` passes unlisted commands to `pci_physdev_op()` with no check of its own (physdev.c:654-656). HVM and PVH guests can't (hvm/hypercall.c:87-93).

Defect and effect. Architecturally the code is correct: the bound check holds, and the call then fails with -EPERM. If the bound check is mispredicted, one 4-byte load at `pxm2node + 8 * pxm` (up to 32 GiB away) is compared with `pxm` itself, and the byte after it with 0xff. The result chooses between returning at once and scanning the 64 in-bounds entries. The node byte that would be returned reaches only a store in `pci_add_device()`, and only past a second check that fails too (pci.c:683-697). No load uses the speculatively read value as an address. The only thing the branch reveals is whether the word at an address equals that address's own index. That is the pattern the other verifier lanes made code-notes (for example X44-0040-04 and X44-0050-04): a missing clamp whose loaded value feeds only a compare.

Correction to the reviewer. The lead calls this a security lead with a high trigger rating and moves `pxm_to_node()` and `node_found()` to G. The reach is real, but there is no effect to rate. Reading the argument before the XSM check is not a defect on its own.

Newer code and r43. Unchanged in dev-qubes: srat.c is byte-identical, and drivers/pci/physdev.c differs only in the reset command's default case. r43 has the same code (srat.c:44, drivers/pci/physdev.c:48).

Earlier reports. XF44-0309 (FINDINGS.md, checklist item b) saw the same unclamped index from the physdev side and judged it not exploitable, for the same reason.

Why code-note. A guest-reachable speculation-hardening gap with no disclosure gadget. `array_index_nospec()` at srat.c:44 would close it.

## X44-0344-02 | tboot.c:158 | update_iommu_mac() walks VT-d tables through superpages and keeps the contiguity-marker bits

What the code does. Before S3 suspend and after resume under tboot, `tboot_gen_domain_integrity()` MACs every page of each domain that has `XEN_DOMCTL_CDF_s3_integrity` (only dom0, setup.c:1042). It then walks that domain's VT-d tables with `update_iommu_mac()` (tboot.c:221-226). The walker uses its own copy of the PTE macros (tboot.c:147-153): its `dma_pte_addr()` keeps bits 12-63, and it recurses into every present entry down to level 1, with no superpage test (170-178). The VT-d driver's macro masks with `PADDR_MASK` (vtd/iommu.h:281), and the driver's walkers stop at superpages (for example the dump walker, vtd/iommu.c:3079).

Defect. The private walker no longer matches the VT-d table format in two ways. First, bits 52-55 of every entry hold contiguity markers (`DMA_PTE_CONTIG_MASK`, vtd/iommu.h:257,269). New intermediate tables are allocated with markers (vtd/iommu.c:382), and `pt_update_contig_markers()` writes a nonzero marker into a present leaf entry, superpage entries included, whenever the following entries are contiguous (pt-contig-markers.h:9-15, 91-98; vtd/iommu.c:2147-2152). Second, a 2 MiB or 1 GiB superpage entry is followed as if it pointed to a lower table. Superpages are on by default whenever the IOMMU reports them (x86/iommu.c:36, vtd/iommu.c:2315-2317). dom0's 1:1 map is mostly contiguous, so present superpage entries with nonzero markers are the normal case.

Effect. For a 2 MiB entry with marker m, the walker calls `map_domain_page()` on an MFN with bits 40-43 set. That MFN is beyond the direct map, so the release fast path doesn't apply (domain_page.c:71-74). The S3 work runs as a tasklet on CPU 0's idle vCPU (acpi/power.c:381), and `pgtable_vcpu` follows `write_ptbase()` (flushtlb.c:153), so `map_domain_page()` falls back to `mfn_to_virt()` of that MFN (domain_page.c:76-78). That address is outside the direct map, and `vmac_update()` faults in Xen with interrupts off (tboot.c:319).

For a 1 GiB entry whose marker is 0, the first 4 KiB of the mapped RAM is read as an L2 table. Every qword in it with bit 0 or 1 set sends the walker to an arbitrary physical page. In the default non-strict dom0 IOMMU mode that RAM can belong to any domain, so a guest could choose those addresses. The trigger is still dom0's S3 request, though, and the data read only goes into the MAC. If the walk survives suspend but reads MMIO or memory that changes, the resume check fails and `tboot_s3_error()` panics (tboot.c:476-498, 515; acpi/power.c:239, 261).

From the code alone, the likely outcome is a Xen crash on S3 suspend for any tboot-launched system whose VT-d hardware has superpages. Qubes' optional Anti Evil Maid launches Xen through tboot on legacy-BIOS Intel machines (qubes-antievilmaid `etc/grub.d/19_linux_xen_tboot`), and its README describes S3 under tboot. So this could hit real AEM users who suspend. A test on an Intel TXT machine would show it: boot through tboot, suspend, and look for a fatal page fault in `vhash_update()` called from `update_iommu_mac()`. The same suspend should complete with `iommu=no-superpages` (drivers/passthrough/iommu.c:103).

Reach. Only dom0 can trigger it (`XENPF_enter_acpi_sleep`, XSM_PRIV), and only after a tboot launch.

Newer code and r43. tboot.c is byte-identical in dev-qubes. r43 has the same walker (tboot.c:148, 173) and the same marker scheme (vtd/iommu.h:257, 269).

Earlier reports. None in the tracker or the lane records (grep for `update_iommu_mac`).

Why code-note. A real and probably fatal defect, but only dom0 can start S3 and only a tboot boot runs the walk. It is a reliability bug for AEM users, not a security issue.

## X44-0344-03 | srat.c:346 | __node_distance() indexes the SLIT with PXMs it never checks against locality_count

What the code does. `__node_distance(a, b)` maps both nodes to their PXMs with `numa_node_to_arch_nid()`, which returns 0 for an unknown node (srat.c:327-337). It then reads `acpi_slit->entry[locality_count * pxm_a + pxm_b]` (346-347). Nothing checks `pxm < locality_count`. `slit_valid()` (110-125) also truncates the 64-bit `locality_count` to a signed int and reads `d * d` entries without checking the table length. `acpi_numa_slit_init()` keeps a copy of `header.length` bytes (137-141).

Reach. The node numbers come from Xen or dom0: `XEN_SYSCTL_numainfo` (sysctl.c:326-333, dom0), the idle scrubber (page_alloc.c:1314) and the boot scrub setup (page_alloc.c:2353-2376). The nodes themselves come from firmware SRAT or from dom0's `XENPF_cpu_hotadd` and `XENPF_mem_hotadd` (`setup_node(pxm)`, smpboot.c:1370, x86_64/mm.c:1220, XSM_PRIV). A PXM at or above `locality_count` needs firmware whose SRAT and SLIT disagree, or dom0 hot-adding with such a PXM. No guest value reaches it.

Effect. A read past the end of the SLIT copy: past its last page it can fault (in the sysctl or the idle scrubber), otherwise it returns a wrong distance (to dom0 through numainfo, or as a different scrub order).

Newer code and r43. srat.c is byte-identical in dev-qubes. r43 is the same (srat.c:113, 337).

Earlier reports. None. `slit_valid` appears only as an index search result in XV-031.

Why code-note. Only firmware or dom0 values reach it.

## X44-0344-04 | tboot.c:282 | the frame-table length passed to vmac_update() is cut to 32 bits

What the code does. `tboot_gen_frametable_integrity()` passes `(eidx - sidx) * PDX_GROUP_COUNT * sizeof(*frame_table)` and `(max_pdx - sidx * PDX_GROUP_COUNT) * sizeof(*frame_table)` to `vmac_update()`, which is `vhash_update()` with an `unsigned int mbytes` (tboot.c:282-288, vmac.h:122, vmac.c:705-707). A frame-table span of 4 GiB or more (512 GiB of RAM without BIGMEM) is cut modulo 2^32. When the first call's length drops below 128, `i = mbytes / 128` is 0, the first-block branch takes it to -1 (vmac.c:722, 731-743), and `while (i--)` (746) runs about 2^32 times over 128-byte blocks.

Reach and effect. Only dom0's S3 under tboot, on a host with at least 512 GiB of RAM in one PDX run. When that run's frame-table length is an exact multiple of 4 GiB, the loop reads far past the frame table and faults. Otherwise part of the frame table is left out of the MAC.

Newer code and r43. Unchanged; r43 is the same (tboot.c:279).

Earlier report. X44-0369-01 (XF44-0369) reports exactly this from the vmac.c side, with the release-binary disassembly. No verifier has ruled on it yet.

## X44-0346-01 | mmconfig-shared.c:478 | MCFG regions are enabled and disabled with no lock against lockless readers

What the code does. `PHYSDEVOP_pci_mmcfg_reserved` checks `xsm_resource_setup_misc(XSM_PRIV)` and calls `pci_mmcfg_reserved()` (physdev.c:527-545). That function enables or disables one MCFG region (mmconfig-shared.c:451-483). Disable stores NULL in `pci_mmcfg_virt[idx].virt` and unmaps the range (mmconfig_64.c:164-180). Enable maps the range and stores its address (136-162). No lock covers either. The readers, `pci_mmcfg_read()` and `pci_mmcfg_write()` through `get_virt()` (mmconfig_64.c:29-46), take no lock either, by design (mmconfig_64.c:4-5).

Defect. Two races. A reader that loaded `virt` before disable stored NULL uses the range after it is unmapped. And enable racing disable on the same index can leave `virt` set over a range that disable has just unmapped.

Reach. Only dom0 calls this (XSM_PRIV). Linux dom0 sends it only with `XEN_PCI_MMCFG_RESERVED` set, which is enable (linux-next drivers/xen/pci.c:274-283), so the disable path isn't used today.

Effect. A fault in a reader on another CPU, if dom0 ever disables a region that is in use.

Newer code and r43. dev-qubes changes only the reader interface and its bound (`pci_sbdf_t`, a `reg + len` check); enable and disable are unchanged. r43 has the same code (mmconfig_64.c:167, mmconfig-shared.c:462-465).

Earlier report. XF44-0290 (FINDINGS.md, notes, the item on mmconfig_64.c:164-180) records the same unlocked disable against lockless readers as dom0 only. It is not a lead there.

## X44-0348-01, -02, -03 | bunzip2.c | three bzip2 decoder bugs that tracker patches already fix

- X44-0348-01 (bunzip2.c:120). After a failed refill, `get_bits()` stores the refill's return value (-1 from `nofill()`) in `inbufCount`. `inbufPos` then never equals `inbufCount` again, so later reads, in `get_bits()` and in the inline reader of `get_next_block()`, skip the `io_error` return and read past the input (117-125, 135). Tracker patch 0007 makes the buffer look empty again after a failed refill.
- X44-0348-02 (bunzip2.c:211). The selector loop rejects `j >= groupCount` before it increments `j`, so `j == groupCount` reaches `mtfSymbol[j]`, one past the initialised entries (206-217). That byte becomes a selector, which indexes the 6-entry `bd->groups[]`. Tracker patch 0009 tightens the check.
- X44-0348-03 (bunzip2.c:422). `t` and `runPos`, both signed int, accumulate RUNA/RUNB symbols without a bound. After about 30 run symbols they overflow, `dbufCount + t >= dbufSize` no longer catches a negative `t`, and `while (t--)` writes far past `dbuf` (405-443). Tracker patch 0008 rejects `runPos > dbufSize`.

Reach. Boot only: `decompress()` calls `bunzip2()` from `bzimage_parse()` during dom0 construction, and bunzip2 is `.init` code (common/Makefile:67). The libxenguest copy is built only for Mini-OS stub domains (tools/libs/guest/Makefile.common:58-66), which Qubes doesn't build.

Effect. Reads and writes past the decoder's buffers at boot, from a malformed dom0 kernel image.

Newer code and r43. bunzip2.c is byte-identical in dev-qubes and in r43.

Earlier reports. The three tracker patches above (p1-xen-419, found with libFuzzer). Each patches exactly the lines of its lead.

## X44-0349-01 | boot.c:364 | get_argv()'s second pass scans with the full buffer size

What the code does. `efi_start()` calls `get_argv()` twice (boot.c:1472-1480): once to count the arguments, then to fill an array allocated as `argc + 1` pointers plus `LoadOptionsSize` bytes. For an `EFI_LOAD_OPTION`, the counting pass skips the header, description and device path, and reduces `size` by that offset (394). The filling pass starts at the same offset (364) but keeps the full `size` that was passed in.

Defect. The scan stops at a NUL or when `size` runs out (407-408). If the load option's optional data has no NUL terminator, the filling pass reads up to `*offset` bytes past the end of `LoadOptions`. It can also find more words there than the counting pass did; each extra word adds a pointer past the `argc + 1` slots (435) and string bytes past the allocation.

Reach. A direct `xen.efi` boot from a firmware boot entry whose optional data is not NUL-terminated. GRUB's chainload of the unified image passes a plain command line (the other branch, 369-376), and multiboot2 boots never call `get_argv()`. Boot time, with firmware or boot-entry data.

Effect. An out-of-bounds read and possibly an overrun of the firmware pool buffer, before ExitBootServices.

Newer code and r43. Unchanged in dev-qubes; r43 is the same (boot.c:332).

Earlier reports. None. EXP-U42 finding-02 is about how `get_argv()` splits `--`, which is a different matter.

Why code-note. Boot only, with trusted firmware data.

## X44-0349-02 | boot.c:517 | get_parent_handle()'s size check wraps for device-path nodes shorter than their header

What the code does. For each file-path node, `get_parent_handle()` checks `BUFFERSIZE < DevicePathNodeLength(dp) - sizeof(*dp) + sizeof(*buffer)`, then copies `DevicePathNodeLength(dp) - sizeof(*dp)` bytes into a static 1 KiB buffer (517-521). The arithmetic is in `size_t`.

Defect. A node length of 2 or 3, shorter than the 4-byte header, makes the checked value 0 or 1. That passes, and `memcpy()` gets `(size_t)-2` or `(size_t)-1`. Lengths 0 and 1 wrap to huge values and fail the check.

Reach. The device path comes from the firmware or loader during a direct `xen.efi` boot; multiboot2 doesn't use it. Boot time.

Effect. A huge copy into `.init.data`, which crashes the boot.

Newer code and r43. Unchanged; r43 is the same (boot.c:465).

Earlier reports. None.

Why code-note. Boot only, with trusted firmware data.

## X44-0349-03 | boot.c:933 | read_section() passes an uninitialised limit to AllocatePages(AllocateMaxAddress)

What the code does. When a built-in config doesn't end in a control character, `read_section()` copies it into pages from `AllocatePages(AllocateMaxAddress, ..., &addr)` with `addr` uninitialised (boot.c:931-944). With AllocateMaxAddress the firmware reads `addr` as the highest acceptable address. The allocation in `read_file()` sets its limit first (878-883).

Reach. A direct EFI boot with a built-in `.config` section. The Qubes unified image's config is `[global]` followed by a newline (qubes-vmm-xen-unified `vmm-xen-unified.spec.in`), so its last byte is a control character and this branch isn't taken there.

Effect. A random allocation failure, or the copy placed at an unexpected address, during boot.

Newer code. dev-qubes has cf76c4b8c79f ("EFI: refine cfgfile buffer allocation", 6 Oct, `Fixes: df75f77092c1`), which switches both cfg allocations to AllocateAnyPages. The tracker's stable-4.22 comparison of 15 Dec lists it as staging only (proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/stable-4.22-comparison-2026-12-15/fixes-new-code.tsv:37). r44 has df75f77092c1 (part of 4.22.0) without the fix; r43 has neither.

## X44-0350-01 | boot.c:1588 | efi_start() frees the config pages before it copies a name that points into them

What the code does. In the chain loop, `name.s`, and `section.s` when it came from `[global] default=`, point into `cfg` (1578, 1585). `free_cfg()` returns cfg's pages to the firmware (1588, 792-800). Only then does `s2w(&name)` read `name.s` (1590, 257-273), and it calls `AllocatePool()` between its `strlen()` and its copy. After the chained file is read into a new allocation, `section.s` still points into the freed pages and is used for every later lookup (1582, 1601, 1620-1672).

Defect. Use after free of firmware pages: of `name.s` on every chain hop, and of `section.s` when the section came from `default=`.

Reach. A direct `xen.efi` boot whose config file uses `chain=`. Neither multiboot2 nor the unified image (no `chain=`) runs this. Boot time, with a trusted config.

Effect. A wrong file name or section, meaning a wrong kernel or options, or a pool overrun if the freed pages are reused before the copy ends.

Newer code and r43. Unchanged; r43 frees in the same order (boot.c:1426-1431).

Earlier reports. None.

Why code-note. Boot only, with a trusted config.

## X44-0350-02 | boot.c:1559 | wstrcpy(tail, L".cfg") can run past get_parent_handle()'s buffer

What the code does. `file_name` points into `get_parent_handle()`'s static `CHAR16 buffer[512]` (451, 545), which holds up to 511 characters and a NUL (517-521). `efi_start()` overwrites the name from its last '.', '-' or '_' with ".cfg", which is 5 CHAR16 including the NUL (1557-1559).

Defect. If that character sits at index 508 to 510, the copy writes 1 to 3 CHAR16 past the buffer, into neighbouring `.init.data`.

Reach. A direct `xen.efi` boot with no built-in config and no `-cfg=`, from an image path of 509 to 511 characters. Boot time.

Effect. 2 to 6 bytes of `.init.data` overwritten.

Newer code and r43. Unchanged; r43 is the same (boot.c:1398).

Earlier reports. None.

Why code-note. Boot only, with trusted firmware data.

## X44-0351-01 | ebmalloc.c:32 | ebmalloc()'s add-then-compare would wrap only for sizes near 2^64

What the code does. `ebmalloc()` adds `ROUNDUP(size, 8)` to `ebmalloc_allocated` and then compares the sum with the 1 MiB pool (ebmalloc.c:28-38).

Why refuted. The sum can wrap only for a `size` within about 1 MiB of 2^64. The callers are `place_string()`, with the lengths of two strings that exist in memory (efi-boot.h:122-132), and `efi_arch_allocate_mmap_buffer()`, with the firmware's memory-map size plus eight descriptors (boot.c:1360-1363, efi-boot.h:224-227), which the firmware then has to fill. For every size a caller can produce, the check works. The file is unchanged in dev-qubes and in r43.

## X44-0351-02 | pe.c:92 | pe_find_section() adds two 32-bit header fields before comparing with the image size

What the code does. `image_size < sect->virtual_size + sect->rva` (pe.c:92) adds two `uint32_t` fields (efi/pe.h:276-287) in 32-bit arithmetic. A sum of 2^32 or more wraps and can pass. The function then returns `image + rva` and `virtual_size` (95-98), which `read_section()` reads and may copy (boot.c:928-944).

Reach. The section table of Xen's own EFI image, read by `efi_start()` (direct boot or the unified image). Whoever builds that image, and signs it for Secure Boot, controls Xen's code anyway.

Effect. An out-of-bounds read of the image at boot.

Newer code and r43. Unchanged in dev-qubes; r43 has the same addition with the older field names (pe.c:146).

Why code-note. Boot only, with the trusted image.

## X44-0352-01 | inflate.c:606 | inflate_codes() accepts a back-reference distance larger than the bytes written

What the code does. Xen's gunzip uses the output buffer as its window, with `WSIZE` set to 2 GiB (gunzip.c:7, 121). `inflate_codes()` computes `d = w - distance` (606) and masks it with `WSIZE - 1` (612), without checking `distance <= w`. zlib rejects such a stream ("invalid distance too far back").

Effect. For `distance > w`, the masked `d` lands within 32 KiB below 2 GiB, and `memcpy()` copies up to 32 KiB from there into the output (613-618). The result is garbage in the kernel image, or a fault if that address isn't mapped.

Reach. Boot only: `perform_gunzip()` is called from `bzimage_parse()`, and gzip is `.init` code (gzip/Makefile:1). It takes a malformed gzip dom0 kernel. No tools copy exists.

Newer code and r43. dev-qubes only adds `process_pending_softirqs()` to `inflate()`; r43 is the same (inflate.c:606).

Earlier reports. None. X44-0321-04 covers the missing output bound, not the distance check.

Why code-note. Boot only, with the trusted dom0 kernel.

## X44-0352-02 | gunzip.c:109 | perform_gunzip() writes without knowing the output size

What the code does. `perform_gunzip()` takes no output size (gunzip.c:109-125). The literal, copy and stored paths only check `w == WSIZE` (inflate.c:576, 624, 681). The buffer is sized from the gzip trailer by `bzimage_headroom()`, and `gunzip()` compares the output length only at the end.

Earlier report. X44-0321-04 (XF44-0321, bzimage.c:129) reports that no decompressor called from `bzimage_parse()` is told the output size, `perform_gunzip()` included. XV-042 made it a code-note.

## X44-0353-01 | libelf-loader.c:323 | elf_load_bsdsyms() places 32-bit symbols using the 64-bit header size

What the code does. For a 32-bit image, `elf_parse_bsdsyms()` reserves 4 + 68 + 3 * 40 = 192 bytes of headers before the symbol table (203-210). The leading 4 is counted twice, since `offsetof(struct elf_sym_header, elf_header.section)` already includes `size`. `elf_load_bsdsyms()` writes 68 + 3 * 40 = 188 bytes of headers (431-456), but places the symbol table at `sizeof(header)`, 260 bytes, which is the size of the 64-bit union layout (323). For 64-bit images both sides come to 264. For 32-bit images the symbol and string tables end 65 to 68 bytes past `bsd_symtab_pend`, which the caller took as the end of the kernel area (`virt_kend`).

Effect. In the hypervisor's dom0 builder, `elf_load_image()` doesn't check the destination size (170-186), so up to 68 bytes land past the reserved area. They stay inside dom0's own memory, or get overwritten by whatever is placed there next. In libxenguest, `elf_memcpy_safe()` refuses the out-of-range write and marks the image broken, so the guest gets a truncated string table.

Reach. A 32-bit ELF kernel with the BSD_SYMTAB note, as BSD guests use. Qubes loads only 64-bit Linux kernels, pvgrub2-pvh, hvmloader and the stub-domain kernel, none of which carries that note, and PV32 is off. The images are dom0's own.

Newer code and r43. The libelf files are byte-identical in dev-qubes and in r43.

Earlier reports. None. The tracker's libelf work (s1b coverage ledger line 78) covers X44-0353-03 and other issues, not this one.

Why code-note. dom0's own images, and the effect stays inside the domain being built.

## X44-0353-02 | libelf-loader.c:44 | elf_init() logs through the structure before zeroing it

What the code does. On a non-ELF image, `elf_init()` calls `elf_err(elf, ...)` (44) before `elf_memset_unchecked(elf, 0, ...)` (48). In a tools build that reaches `elf_call_log_callback()`, which calls `elf->log_callback` when it is non-NULL (116-122).

Reach. In the hypervisor build, `elf_err()` is a printk and doesn't read `elf`. In libxenguest, both loaders call `elf_is_elfbinary()` first (xg_dom_elfloader.c:97-128, 150-158; xg_dom_hvmloader.c:32-65, 90-98), so the branch isn't taken. Only `readnotes` passes an uninitialised stack structure (readnotes.c:182, 260), for a file that dom0's user names.

Effect. An indirect call through stack garbage in `readnotes` when it is given a non-ELF file.

Newer code and r43. Unchanged; r43 is the same.

Earlier reports. None.

Why code-note. A dom0 utility working on dom0's own input.

## X44-0353-03 | libelf-loader.c:386 | elf_load_bsdsyms() leaves its stack buffer registered on five error paths

What the code does. `elf_load_bsdsyms()` registers its stack `header` as an extra writable range (311) and clears the registration at the end (459-460). Its five error returns skip the clear (383-387, 406-410, 417-421, 434-438, 451-456), so `elf->xdest_base` keeps pointing at a dead stack frame while `elf_load_binary()` still returns 0. No caller accesses anything through the structure afterwards (`dom0_construct()`, `pvh_load_kernel()`, the xg_dom loaders), so the effect is latent.

Earlier report. Tracker patch s1-xen-boot/0009 routes the five returns through the clear. It is listed as hygiene in verification/verified-patches/xen-upstream-staging-2026-12-10.md:113.

## Corrections to the reviewers' analysis

- X44-0344-01: the reviewer calls it a security lead with a high trigger rating and moves two functions to G. The reach is right, but the only effect is a speculative compare, so it is a hardening code-note.
- X44-0344-02: the analysis holds, and I would give it more practical weight than the reviewer did. From the code it looks like a crash on almost every S3 suspend under tboot with VT-d superpages, which Anti Evil Maid users can hit. It remains a code-note because only dom0 starts S3.
- X44-0344-04, X44-0346-01, X44-0352-02 and X44-0353-03: the reviewers did not find the earlier records (X44-0369-01, XF44-0290's note, X44-0321-04 and tracker patch s1-xen-boot/0009).
- X44-0351-01: no caller can produce a size near 2^64, so the check is not bypassable.
