VERDICT X44-0366-01: code-note
VERDICT X44-0366-02: code-note
VERDICT X44-0369-01: duplicate X44-0344-04 (XF44-0344 reported the same truncation at the caller, tboot.c:282, 14 minutes earlier; no verifier verdict on it yet; my reading: code-note)
VERDICT X44-0370-01: code-note
VERDICT X44-0370-02: code-note
VERDICT X44-0370-03: code-note
VERDICT X44-0370-04: code-note
VERDICT X44-0371-01: code-note
VERDICT X44-0372-01: code-note
VERDICT X44-0374-01: code-note

# XV-047: second review of the leads in X44-0365 to X44-0374

Ten leads came from six of the ten finder lanes: XF44-0366 (2), XF44-0369 (1), XF44-0370 (4), XF44-0371 (1), XF44-0372 (1) and XF44-0374 (1). XF44-0365, XF44-0367, XF44-0368 and XF44-0373 noted none. All ten chunks are BOOT class: Xen's zstd decoder, the AES and VMAC code used by tboot, ACPI APEI (ERST, HEST) and ACPI table parsing.

I read each line in r44 (`/srv/lanes/xenwave/trees/r44`), together with its callers and the checks before it. I compared each file with r43 and with dev-qubes at 119f9b8f47 (`ssh aws`, `/srv/qubes-lab/repos/xen`), and checked linux-next (3d13cb0c61) where the code came from Linux. Line numbers are r44 unless stated otherwise.

None of the ten is reachable with a value that a guest, a stub domain or a driver domain chooses. Every one is a real defect in the code. They fire only on data from the dom0 kernel image or the platform firmware, or during a dom0-initiated S3 under tboot. That makes nine code-notes and one duplicate. Every lead file is byte-identical in dev-qubes, except erst.c and mce-apei.c. There dev-qubes only removes the `#ifndef NDEBUG` dead code (c6bd6cd2db "x86/apei: Fully remove dead code"), which none of the leads uses. No XSA touches these files except hest.c: XSA-59's fix added it (xsa-history.tsv), and its later commits don't change the parse order.

## X44-0366-01 | xen/common/zstd/huf_decompress.c:273 | the 4-stream single-symbol Huffman decoder writes past dstSize when dstSize is 1, 2 or 5

**What the code does.** `HUF_decompress4X2_usingDTable_internal()` cuts the output into four segments of `segmentSize = (dstSize + 3) / 4` bytes and derives `opStart2`, `opStart3` and `opStart4` from it (270-273). It checks `cSrcSize < 10` (247) and the jump table (282), but never `dstSize`. For dstSize 1, 2 and 5, three segments are longer than the buffer, so `opStart4` lies past `oend`, and for dstSize 1 `opStart3` does too. The main loop doesn't run (`op4 < oend - 7` is false, 307). The corruption checks at 328-333 compare the stream pointers with each other, not with `oend`. The tail calls then decode stream 2 up to `opStart3` and stream 3 up to `opStart4` (338-339). So stream 3 writes `dst[2]` for dstSize 2 and `dst[5]` for dstSize 5, and for dstSize 1 streams 2 and 3 write `dst[1]` and `dst[2]`. Stream 4 writes nothing, because its start is already past `oend` (HUF_decodeStreamX2() loops only while `p < pEnd`, 178-191).

**Reach.** Only the `set_repeat` branch of `ZSTD_decodeLiteralsBlock()` passes an unchecked size (decompress.c:493-495). It takes `litSize` from the block header (up to 128 KiB, 487) and only requires `litCSize + lhSize <= srcSize` (489). The other 4-stream entry, `HUF_decompress4X_hufOnly_wksp()`, requires `cSrcSize < dstSize` (927). Together with the `cSrcSize >= 10` check, that makes its output at least 11 bytes. In the hypervisor, zstd serves one caller: `decompress()` (common/decompress.c:35), called only by `bzimage_parse()` (bzimage.c:130) while dom0's kernel is built (pv/dom0_build.c:429, hvm/dom0_build.c:667). The input is the dom0 kernel that the boot loader handed to Xen. libxenguest builds its own copy of this decoder only for MiniOS (tools/libs/guest/Makefile.common:58-66). dom0's domain builder uses the system libzstd (xg_dom_bzimageloader.c:548). So no domain ever supplies input to this code.

**Effect.** The destination is `dctx->litBuffer`, declared `BYTE litBuffer[ZSTD_BLOCKSIZE_ABSOLUTEMAX + WILDCOPY_OVERLENGTH]` (decompress.c:97), which is 131,080 bytes. The one or two extra bytes, at offsets 1 to 5, stay inside that array. On success the caller zeroes 8 bytes from `litBuffer + litSize` (508). On failure the frame is rejected. So the write breaks the function's `dstSize` contract but never leaves the object, and nothing reads the extra bytes.

**Newer code.** dev-qubes and r43 have the identical file (the same sha256 as r44). Upstream zstd later added `if (dstSize < 6) return ERROR(corruption_detected); /* stream 4-split doesn't work */`. Linux's copy has it in both 4-stream decoders (linux-next lib/zstd/decompress/huf_decompress.c:606 and 1387, from 65d1f5507ed2c "zstd: Import upstream v1.5.7"). Xen's copy is older and lacks it.

**Earlier reports.** None in the tracker, in earlier-reviews.tsv or in the other lane records under R.

**Verdict: code-note.** The function contract is broken, but only a trusted dom0 kernel image reaches it, at boot, and the stray bytes stay inside `litBuffer`. The upstream guard is the obvious fix.

## X44-0366-02 | xen/common/zstd/huf_decompress.c:733 | the 4-stream double-symbol Huffman decoder has the same gap

**What the code does.** `HUF_decompress4X4_usingDTable_internal()` computes the same segment pointers (730-733). Its only checks are `cSrcSize < 10` (707) and the jump table (742). For dstSize 1, stream 2 runs from `dst + 1` to `dst + 2`: HUF_decodeStreamX4() skips both loops and writes one byte with `HUF_decodeLastSymbolX4()` (647-648), at `dst[1]`. Stream 3 writes `dst[2]` the same way. For dstSize 2, stream 3 writes `dst[2]`. For dstSize 5, stream 3 runs from `dst + 4` to `dst + 6`, and the two-byte loop at 644-645 writes `dst[4]` and `dst[5]`. For the other sizes, the stream pointers stay below `oend` even in the main loop. A stream can run at most twice as fast as stream 4, and the loop stops once `op4` reaches `oend - 7` (767).

**Reach, effect, newer code.** The same as X44-0366-01: it is reached through `HUF_decompress4X_usingDTable()` (849-854) from the same `set_repeat` branch, the bytes stay inside `litBuffer`, and the file is identical in dev-qubes and r43. The Linux check at huf_decompress.c:1387 covers this decoder, which zstd now calls X2.

**Earlier reports.** None.

**Verdict: code-note.**

## X44-0369-01 | xen/crypto/vmac.c:722 | vhash_update() turns a zero block count into -1 on its first call, and tboot passes it truncated 64-bit lengths

**What the code does.** `vhash_update()` takes `unsigned int mbytes` and requires a positive multiple of 128 (vmac.h:119, vmac.c:706 and 722). On the first call after `vmac_set_key()`, it hashes one 128-byte block before looking at the count, then decrements the count (731-743). So a count of 0 becomes -1, and `while (i--)` at 746 walks forward in 128-byte steps until it faults.

`tboot_gen_frametable_integrity()` passes frame-table spans as 64-bit products: `(eidx - sidx) * PDX_GROUP_COUNT * sizeof(*frame_table)` and `(max_pdx - sidx * PDX_GROUP_COUNT) * sizeof(*frame_table)` (tboot.c:282-288). The parameter truncates them to 32 bits. `PDX_GROUP_COUNT` is `(1 << PDX_GROUP_SHIFT) / 32 = 65,536` pages (pdx.h:112, `PDX_GROUP_SHIFT` is `L2_PAGETABLE_SHIFT` at mm.h:338), and `struct page_info` is 32 bytes without CONFIG_BIGMEM. So 2 MiB of frame table describes 256 MiB of RAM, and a range of exactly 512 GiB of RAM is 4 GiB of frame table, which truncates to 0. If that range starts at PDX 0, it is the first call, and Xen reads past the populated frame table into the next unpopulated group (`eidx` is the first invalid group, tboot.c:278) and takes a page fault. Longer ranges silently drop whole 4 GiB pieces from the MAC.

One detail neither lead mentions: the last call's length is a multiple of 32, not of 128, and `vhash_update()` ignores `mbytes % 128` (722). So unless `max_pdx - sidx * 65536` is a multiple of 4, the last one to three `page_info` entries of the last range are never MACed. This holds even without truncation.

**Reach.** The path starts with dom0's `XENPF_enter_acpi_sleep` (XSM_PRIV) for S3, and goes through `acpi_enter_sleep_state()` to `tboot_shutdown(TB_SHUTDOWN_S3)` (power.c:448, tboot.c:322-357). It runs only when Xen was launched through tboot (Intel TXT), which a default Qubes install doesn't do, and it needs a range of 512 GiB of RAM or more. No guest value is involved. The three other `vmac_update()` calls in tboot.c all pass PAGE_SIZE (168, 216, 260).

**Effect.** A host crash when entering S3 (or on resume, from `tboot_s3_resume()`) on that memory layout; otherwise an incomplete S3 integrity MAC.

**Newer code.** dev-qubes has the same vmac.c and tboot.c (the same sha256 as r44). r43 has the same `vhash_update()` body (only `*m` instead of `m[]`) and the same caller apart from one cast.

**Earlier reports.** XF44-0344 reported the same defect at the caller, as X44-0344-04 (tboot.c:282; its FINDINGS.md was written at 07:58:53Z, and XF44-0369's at 08:12:42Z). No XV lane has a verdict on X44-0344-04 yet.

**Verdict: duplicate X44-0344-04.** My reading is code-note, the same as both finders'. A tracker note should name both sites and the remainder issue above.

## X44-0370-01 | xen/drivers/acpi/apei/apei-io.c:235 | apei_read_mem() and apei_write_mem() look up a register's mapping with its width in bits as the byte length, then use NULL

**What the code does.** `apei_pre_map_gar()` maps a SYSTEM_MEMORY register with a length of `bit_width / 8` bytes (205), and `apei_pre_map()` records the mapping rounded out to whole pages (127-129). `apei_read()` and `apei_write()` pass `reg->bit_width` in bits (301, 320). `apei_read_mem()` and `apei_write_mem()` hand that number unchanged to `__apei_ioremap_fast(paddr, width)`, which uses it as a length in bytes (235, 263). `__apei_find_iomap()` then looks for a mapping that covers `[paddr, paddr + bit_width)` (57), eight times the register. For a register in the last `bit_width - 1` bytes of its page, no mapping covers that, and the lookup returns NULL. With natural alignment, that means a 16-bit register at page offset 0xff2 or higher, a 32-bit one at 0xfe4 or higher, and a 64-bit one at 0xfc8 or higher. Both functions then dereference the pointer without a check (238-248, 266-278).

Linux's atomicio.c, which this file was ported from, divided by 8 in its fast lookup. Line 81 of its last version, before 1001a3a307ca2 removed the file, reads `map = __acpi_find_iomap(paddr, size/8)`. Xen's port has passed the unscaled width since its import (96590ca760, 2010; `git log -L` shows no later change). Linux now reads these registers through `acpi_os_read_memory()` with a bit width (linux-next apei-base.c, `apei_read()`).

**Reach.** ERST actions run at boot from `erst_init()` (erst_get_erange() at erst.c:817), and afterwards only when Xen writes a record during a fatal machine check. `x86_mcinfo_dump()` calls `x86_mcinfo_apei_save()` only while `is_mc_panic` is set (mce.c:939-940), which leads to `erst_write()` (mce-apei.c:88). The register addresses come from the firmware ERST table. No domain supplies or changes them.

**Effect.** Xen takes a page fault at address 0 (or 4). At boot that is a panic before dom0 starts. In the fatal machine-check path the host is already going down, and the ERST record is lost. Whether it fires depends only on the firmware's register layout, and is the same on every boot of a given machine.

**Newer code.** apei-io.c is byte-identical in dev-qubes and r43.

**Earlier reports.** None. XF43-0042 and XF44-0115 mention `apei_range_map()` only for the fixmap slots it uses.

**Verdict: code-note.** The fix is clear: pass `bit_width / 8` and return an error on NULL. Only firmware decides whether it fires; no guest can.

## X44-0370-02 | xen/drivers/acpi/apei/apei-io.c:83 | apei_range_map() stores a 64-bit page count in an int before its limit check

**What the code does.** `apei_range_map()` computes the number of pages in `[paddr, paddr + size)` in 64 bits and stores it in `int pg` (80-84), before the check against `FIX_APEI_RANGE_MAX`, which is 64 pages (85). Three cases get past the check:

- size 0 with a page-aligned `paddr`: the expression evaluates to 2^52, which truncates to 0. The loop maps nothing, and the function returns the VA of fixmap slot `FIX_APEI_RANGE_BASE + apei_range_nr - 1` (96). That is the first page of the previous APEI mapping, or `FIX_TBOOT_MAP_ADDRESS` when there is none (fixmap.h:66-68).
- a page count with bit 31 set (8 TiB or more): `pg` is negative and passes the check. Nothing is mapped, and the function returns a VA computed from a negative slot index, outside the APEI slots.
- a page count of 2^32 + n, with n from 1 to 64 (16 TiB or more): `pg` is n, so only n pages are mapped, while `apei_pre_map()` records the full size (128-129).

The only caller that passes a firmware size is `erst_init()`: `apei_pre_map(erst_erange.base, erst_erange.size)` (erst.c:829). The base and size come straight from the GET_ERROR_RANGE and GET_ERROR_LENGTH actions (368-376), with no range check.

**Effect.** For size 0, `erst_write()` refuses every record (`record->record_length > erst_erange.size`, erst.c:626), so the bad pointer is never used. In the negative case, a fatal machine check makes `erst_write()` copy a record of a few hundred bytes (`struct cper_mce_record`) to a VA that is unmapped or belongs to something else (631). In the 2^32 + n case, the copy stays inside the mapped pages unless the base sits near the end of a page. Then the tail of the record goes into the next fixmap slot, which holds a previous APEI register page. Every case needs ERST to report an error-log range that cannot exist on the machine.

**Reach.** `apei_range_map()` and `apei_pre_map()` are `__init`, so the mapping happens only at boot, from firmware values. The resulting pointer is used only on the fatal machine-check path.

**Newer code.** The same in dev-qubes and r43.

**Earlier reports.** None.

**Verdict: code-note.**

## X44-0370-03 | xen/drivers/acpi/apei/apei-io.c:57 | __apei_find_iomap() can match the wrong mapping when paddr + size wraps

**What the code does.** `__apei_find_iomap()` tests `map->paddr + map->size >= paddr + size && map->paddr <= paddr` with unchecked 64-bit additions (57-58). If `paddr + size` wraps past 2^64, any mapping below `paddr` matches, and `__apei_ioremap_fast()` returns `map->vaddr + (paddr - map->paddr)` (71), far outside that mapping. `apei_check_gar()` rejects only address 0 (166-171), so a GAR address near 2^64 gets this far.

**Effect.** Register reads and writes through a wild pointer: a page fault in Xen, or an uncached access to unrelated memory. It needs a register or range address within a few bytes of 2^64. x86 physical addresses are at most 52 bits, so only a corrupt ERST table produces one. It is the weakest of the four APEI leads.

**Reach.** Firmware data only, at boot and on the fatal machine-check path, as in X44-0370-01.

**Newer code.** The same in dev-qubes and r43.

**Earlier reports.** None.

**Verdict: code-note.**

## X44-0370-04 | xen/drivers/acpi/apei/apei-base.c:57 | apei_exec_ctx_init() leaves the interpreter's value, variable and base fields uninitialised

**What the code does.** `apei_exec_ctx_init()` sets only the table fields (66-69). The fields `value`, `var1`, `var2`, `src_base` and `dst_base` (apei-internal.h:21-32) keep whatever was on the stack in `erst_get_erange()` (erst.c:365), `__erst_write_to_storage()` (455) and `erst_init()` (787). `__apei_exec_run()` resets only `ip` (apei-base.c:167). The ERST instructions read those fields:

- WRITE_REGISTER writes `ctx->value` (135).
- GOTO jumps to `ctx->value` (erst.c:228).
- STALL and STALL_WHILE_TRUE use `var1` (180-194).
- MOVE_DATA maps `src_base + offset` and `dst_base + offset` with length `var2` (262-268).

An action that never loads its output hands stack data back. For example, `erst_get_erange()` stores `ctx.value` as the error-log base (372).

**Effect.** It matters only for a firmware action list that reads a field before writing it, which the ACPI definitions of the ERST actions don't do. Xen then uses stack data as a register value, a jump target, a physical address that MOVE_DATA maps and copies, or the error-log base.

**Reach.** Firmware data only, at boot and on the fatal machine-check path.

**Newer code.** The same in dev-qubes. r43 differs only in its includes. Linux's `apei_exec_ctx_init()` is the same (linux-next apei-base.c:44-54).

**Earlier reports.** None. XF44-0371 lists it as non-lead observation 3.

**Verdict: code-note.** Zeroing the context in `apei_exec_ctx_init()` would remove it.

## X44-0371-01 | xen/drivers/acpi/apei/hest.c:101 | apei_hest_parse() reads a subtable's fields before checking that the subtable lies inside the table

**What the code does.** `apei_hest_parse()` calls `hest_esrc_len(hest_hdr)` (101) before checking that the subtable ends inside the table (109-115). For subtable types 0 and 1, `hest_esrc_len()` reads `num_hardware_banks` at offset 32 or 44 (75-84), and the warning paths print `type` and `source_id` (103-107, 111-113). `acpi_hest_init()` never checks that the table is at least `sizeof(*hest_tab)`, 40 bytes, long (180-191), yet `apei_hest_parse()` reads `error_source_count` and starts at `hest_tab + 1` (99-100). So when `error_source_count` claims more subtables than the table length holds, or the table is shorter than its header, Xen reads up to 48 bytes past the table before rejecting it.

**Reach.** In this build only `pcie_aer_get_firmware_first()` calls it (passthrough/pci.c:1440-1446). `hest_parse_cmc()` never runs, because `acpi_disable_cmcff` is 1 without CONFIG_X86_MCE (hest.c:160 and 193). `pcie_aer_get_firmware_first()` is called from `pci_vtd_quirk()`, and only for Intel host bridges and root ports of Nehalem and Westmere EP/EX, JasperForest and Sandy Bridge EP that have an AER capability (vtd/quirks.c:525-552). `pci_vtd_quirk()` runs from `domain_context_mapping()` and `intel_iommu_enable_device()` (vtd/iommu.c:1848 and 2363), that is, when VT-d sets up those devices: at boot, and on dom0's device-add and assignment calls. The table is firmware data, and the calls that trigger the parse come from the boot code or dom0.

**Effect.** A read-only over-read whose result only feeds `len` and a warning, after which the subtable is rejected. It can fault only if the table ends on a page boundary and the next page isn't mapped (the table is mapped exactly, by `map_pages_to_xen()` at hest.c:188-190).

**Newer code.** The same in dev-qubes and r43. Linux's `apei_hest_parse()` has the same order (linux-next hest.c:147, before the check at 156).

**Earlier reports.** None.

**Verdict: code-note.**

## X44-0372-01 | xen/drivers/acpi/tables.c:336 | acpi_parse_entries() hands SRAT subtables to handlers that don't check the table end

**What the code does.** `acpi_parse_entries()` walks the subtables as long as the 2-byte header fits before `table_end` and the length is at least 2 (333-339). It then calls the handler with `table_end` (343), and never checks that `entry + entry->length` stays inside the table. The x86 MADT handlers make up for this with `BAD_MADT_ENTRY()`, which all eight of them use (acpi/boot.c:98-291). The SRAT handlers in numa.c ignore `end` (124-176). Their srat.c consumers compare `header.length` with the structure size (srat.c:153, 189 and 224), but not with the table end. So a last subtable cut short by the table length, whose `length` field still says full size, makes them read up to 21, 13 or 37 bytes past the table. `srat_parse_region()` (srat.c:264-286) checks neither the length nor the end (V-047-01).

**Reach.** Boot only: `srat_parse_regions()` and `acpi_numa_init()` run from `__start_xen()` (setup.c:1711 and 1904) on the firmware's SRAT, and all of these functions are `__init`.

**Effect.** Reads past the mapped table. Neighbouring bytes become wrong NUMA or PDX data, or Xen faults at boot if the next page isn't mapped.

**Newer code.** The same in dev-qubes and r43 (numa.c differs only in an include). Linux's walker has the same contract (linux-next lib/fw_table.c:175-200).

**Earlier reports.** X44-0332-01 (XV-043: code-note) is the same walker, seen from the PVH dom0 MADT handler `acpi_set_intr_ovr()`. This lead is the SRAT side, which every boot with an SRAT runs. XV-043's variant check counted the SRAT handlers as safe because of their `header.length` checks, but those don't catch truncation at the table end. One tracker note on the walker would cover both leads.

**Verdict: code-note.**

## X44-0374-01 | xen/drivers/acpi/tables/tbxfroot.c:245 | acpi_tb_scan_memory_for_rsdp() checksums up to 20 bytes past the end of its window

**What the code does.** `acpi_tb_scan_memory_for_rsdp()` steps 16 bytes at a time while `mem_rover < end_address` (241-246). At each step, `acpi_tb_validate_rsdp()` compares 8 signature bytes, then checksums 20 bytes, or 36 for revision 2 and later (76-95). At the last two steps, those checksums read 4 or 20 bytes past the window, and a candidate that straddles the window end can be accepted.

**Reach.** Boot only, and only on legacy BIOS boots. `acpi_os_get_root_pointer()` returns the table address from EFI on UEFI systems, and scans only otherwise (osl.c:52-70, with `CONFIG_ACPI_LEGACY_TABLES_LOOKUP=y`). Both windows lie below 1 MiB, where `__acpi_map_table()` returns `__va()` (acpi/lib.c:49-50), and Xen maps the first 2 MiB statically with 4 KiB pages (boot/x86_64.S:108-125; the VGA hole is mapped UC-). So the extra bytes are always mapped. An EBDA window that crosses 1 MiB goes through the fixmap instead, and the extra bytes still fall inside its second page.

**Effect.** None in practice. A few bytes of BIOS memory, VGA memory or RAM just above 1 MiB enter a checksum, and a malformed RSDP at the very end of a window could be accepted.

**Newer code.** The same in dev-qubes and r43. ACPICA's current loop is the same (linux-next drivers/acpi/acpica/tbxfroot.c:252).

**Earlier reports.** None.

**Verdict: code-note.** The firmware is trusted, and the only effect is a read of mapped low memory.
