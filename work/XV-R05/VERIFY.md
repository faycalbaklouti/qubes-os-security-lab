# XV-R05: second review of the leads in X44-0319 (lane XF44-0319-R)

VERDICT X44-0319R-01: duplicate V-042-01 (R/XV-042/VARIANTS.md:9, the same unchecked memory-map tag size at reloc.c:258; my reading: code-note)
VERDICT X44-0319R-02: code-note
VERDICT X44-0319R-03: code-note
VERDICT X44-0319R-04: code-note
VERDICT X44-0319R-05: code-note

skills loaded: qubes-code-quality (with references/repos/xen.md), clear-human-communication 2026-12-21T08:52Z

All line numbers are r44 (`/srv/lanes/xenwave/trees/r44`) unless a line says otherwise. I read the code, its callers and the build output; I ran no tests and wrote no test code.

## Reach, the same for all five leads

`reloc()` has one caller: `call reloc` at xen/arch/x86/boot/head.S:517 in `trampoline_setup`. It runs once, on the boot CPU, in 32-bit protected mode with paging off, before `__start_xen()` and before any domain exists. Both Multiboot paths get there. The BIOS path runs head.S:423-505 and then 507. The EFI Multiboot2 path calls `efi_multiboot2_prelude()` (head.S:275), loads `trampoline_setup` as the target (head.S:292), turns paging off (head.S:327-330) and jumps there (head.S:333). The 32-bit object exports only `reloc`; the static helpers are inlined into it (`nm` of build-r44 `xen/arch/x86/boot/reloc.32.o` on the lab host).

The only input is the Multiboot or Multiboot2 information structure that the bootloader built, passed in %ebx (head.S:515). No hypercall, MMIO or I/O access, MSR or CPUID access, event channel, grant or xenstore path leads to this code, so the XSM policy plays no part. Xen's kexec is off in the Qubes config (xen/.config:80), so no later boot through this code takes a structure that dom0 built. The values therefore come only from the bootloader, which is part of the trusted boot chain under Qubes defaults, and a bootloader that wants to harm the host can load any hypervisor it likes. That makes each real defect below a code-note, not needs-lab.

One optional setting is worth recording without changing a verdict. Anti Evil Maid uses tboot with Intel TXT (`CONFIG_TBOOT=y`, xen/.config:31), and GRUB runs before that measured launch. Whether the structure fields these functions parse reach Xen unmeasured and unchanged under tboot was not checked here. It is a question for a lane that looks at Anti Evil Maid, not a guest reach. Neither tree has Secure Launch (TrenchBoot) code in Xen: a grep for `slaunch`, `SLRT` and `trenchboot` finds nothing (the `skinit` hits are SVM intercepts).

Paging is off while this code runs. An out-of-bounds read returns whatever physical memory holds and doesn't fault, and an out-of-bounds write corrupts physical memory. What a user would see is a hang, a reset, or wrong boot data (command lines, module list, memory map) reaching `__start_xen()`.

The heap that `alloc_mem()` hands out starts at `trampoline_phys + TRAMPOLINE_HEAP_END` (60 KiB) and grows down (reloc.c:352, xen/arch/x86/include/asm/trampoline.h:95-96). In the r44 build the trampoline image is 6,512 bytes: `trampoline_start` is 0xffff82d0403d7880 and `trampoline_end` is 0xffff82d0403d91f0 in build-r44 `xen-syms.map`, and r43 has the same size. So reloc has about 53.6 KiB before it reaches the area that head.S:705-708 overwrites with the trampoline copy after `reloc()` returns. On BIOS boots the video code also uses `trampoline_end` to `trampoline_end + 4 KiB` as scratch (xen/arch/x86/boot/video.S:18-21), which leaves about 49.6 KiB. The link-time check guarantees only 8 KiB (xen/arch/x86/xen.lds.S:436-437, trampoline.h:97). trampoline.h:63 calls the VESA scratch 1 KiB, but video.S uses 4 KiB.

Newer code: reloc.c in r44 is byte-identical to dev-qubes `119f9b8f47` and to upstream staging as fetched on 21 Dec from raw.githubusercontent.com (sha256 `c677f771d77d229e015f67a0f70736a74bb1f53c73c148bd2dbb4be7338f358c`). The newest upstream commit touching it, `c7b742985499` (25 Jun 2026), is already in r44. xsa-history.tsv lists no XSA for reloc.c. r43 has the same logic with a global `alloc` instead of `memctx` and `ALIGN_UP` instead of `ROUNDUP`; its line numbers are 2 to 4 higher.

## X44-0319R-01 | reloc.c:258

Defect: the memory-map case checks `entry_size >= 24` (reloc.c:253) but never checks that the tag's `size` covers the 16-byte `multiboot2_tag_mmap_t` header (xen/include/xen/multiboot2.h:156-162). `size - 16` is computed in `uint32_t` (reloc.c:257-258) and wraps for sizes 0 to 15. With a 24-byte entry size, the divide and multiply (reloc.c:259-260) then give `mmap_length = 0xFFFFFFF0`. `ROUNDUP(0xFFFFFFF0, 16)` is 0xFFFFFFF0 (xen/include/xen/macros.h:4), so `alloc_mem()` moves the pointer by +16 modulo 2^32 (reloc.c:75). The "allocation" therefore lands 16 bytes above the previous one, and the loop (reloc.c:267-279) writes 178,956,970 entries of 24 bytes upward from there. It runs through the rest of the heap, the boot stack page at 60-64 KiB, the EBDA and beyond, and reads its source entries from far past the tag. Separately, the tag size is never compared with what is left of `total_size`, so an oversized tag makes the copy larger than the heap (X44-0319R-04). I redid the arithmetic, and the reviewer's description holds.

Reach: as above. Both Multiboot2 paths reach this case, because the EFI prelude doesn't look at memory-map tags (xen/arch/x86/efi/mbi2.c:32-53). V-042-01 says "only legacy BIOS Multiboot2 boot", but the EFI Multiboot2 path calls `reloc()` too (head.S:292, 517). Whether GRUB adds a memory-map tag when it keeps EFI boot services is not checked; the verdict is the same either way.

Effect: memory overwrite during boot, so the boot fails.

Newer code: unchanged in dev-qubes and upstream staging. r43: reloc.c:259-262.

Earlier reports: V-042-01 (R/XV-042/VARIANTS.md:9, code-note) is this defect at this line. XV-042 then put XF44-0319's `mbi2_reloc` row into REDO (R/XV-042/REDO.tsv:10), which is why this redo lane exists. The tracker has nothing else on it.

## X44-0319R-02 | reloc.c:204

Defect: both tag loops (reloc.c:204-205 and 229-230) check only that a tag starts below `total_size`, and they advance by `ROUNDUP(tag + tag->size, 8)`. Four separate gaps, each real:

(a) A tag that starts in the last 7 bytes of the structure has its 8-byte header (multiboot2.h:125-128) read from past the end.

(b) A size of 0, or of 0xFFFFFFF9 to 0xFFFFFFFF, rounds back to the same tag, so the loop never advances and the boot hangs. A larger size that wraps the 32-bit pointer back into the structure makes the walk revisit earlier tags forever. In the first loop, a repeated module tag keeps raising `mods_count`, but the loop never ends, so the allocation at reloc.c:220 is never reached. On BIOS boots, head.S walks the same tags first with the same weak check (head.S:442-471), so a 0-size tag hangs there before `reloc()` runs (V-R05-01). On EFI boots, `efi_multiboot2_prelude()` stops its own walk at such a tag (mbi2.c:25-30). If the EFI tags came before it, the prelude returns success, and `reloc()` then hangs on the same tag. The reviewer wrote that the EFI prelude blocks (a) and (b) on EFI boots. It doesn't, because it never rejects the structure; it only stops looking.

(c) No case checks `tag->size` against the fields it reads. `BASIC_MEMINFO` reads offsets 8 to 15 (reloc.c:248-249). `MODULE` reads offsets 8 to 15 and the string at 16 (reloc.c:286-289). `VBE` reads up to offset 571 of a 784-byte structure (reloc.c:301-318, multiboot2.h:164-174). `FRAMEBUFFER` reads `framebuffer_type` at offset 29 (reloc.c:323, multiboot2.h:183-195). The reviewer gave offset 25, but the 64-bit address at offset 8 puts `bpp` at 28 and the type at 29. A short tag makes these reads run into the next tag or past the structure, and the values end up in `mbi_out` or `boot_vid_info`. `CONFIG_VIDEO=y` (xen/.config:128), so the `VBE` and `FRAMEBUFFER` cases are built.

(d) The `CMDLINE`, `BOOT_LOADER_NAME` and `MODULE` strings go to `copy_string()` (reloc.c:236-237, 242-243, 288-289), which scans for the first NUL with no limit (reloc.c:104-105). A string not terminated inside its tag copies whatever follows it. The copy size has no limit except the heap bound that X44-0319R-04 says is missing.

Effect: a hang at boot (b); wrong memory limits, module ranges or video mode (c); oversized copies into the heap (d).

Newer code: unchanged. Upstream added size checks only to the EFI prelude, in `47990ecef2` ("x86/boot: Improve MBI2 structure check", 15 Oct 2024). dev-qubes `04d4312440` rewrites that prelude's pointer arithmetic for MISRA rule 18.2 and keeps the same checks, and upstream staging is identical to dev-qubes there. r43 has the same two loops (reloc.c:206-341). r43 has no mbi2.c; its EFI walk is still in assembly with the same weak check (r43 head.S:252-300).

Earlier reports: V-042-01 mentions the 0-size hang in passing (R/XV-042/VARIANTS.md:17). I found (a), (c) and (d) in no tracker item or lane record.

## X44-0319R-03 | reloc.c:220

Defect: the first loop counts module tags into `mods_count` with no cap (reloc.c:207-208). The array size `(mods_count + 1) * sizeof(module_t)`, where `module_t` is 16 bytes (xen/include/xen/multiboot.h:112-117), is computed in 32 bits (reloc.c:220-221) and wraps for `mods_count >= 0x0FFFFFFF` (to exactly 0 at 0x0FFFFFFF). The second loop guards each write with `mod_idx >= mods_count` (reloc.c:283), which uses the count before the wrap. `mbi_out_mods[]` is therefore written past its allocation (reloc.c:286-290).

Reach: a count that large needs 2^28 module tags of at least 8 bytes each, so a structure of at least 2 GiB that the walk gets through without hanging. A cycle from X44-0319R-02 (b) never ends, so it never gets here. Well before that, a count above about 3,400 already runs the allocation off the heap without any wrap (X44-0319R-04). So the wrap adds little in practice, and the root cause is the missing cap. `__start_xen()` clamps the count to `MAX_NR_BOOTMODS` (63, xen/arch/x86/include/asm/bootinfo.h:17) only later (setup.c:1317-1327). X44-0339-01 covers the consumer that runs before that clamp (R/XF44-0339/FINDINGS.md:9 and :47).

Effect: out-of-bounds writes during boot, so the boot fails.

Newer code: unchanged. r43: reloc.c:222-223.

Earlier reports: XF44-0339's note (FINDINGS.md:47) mentions the uncapped count as the precondition of X44-0339-01. The 32-bit wrap itself is not recorded anywhere else.

## X44-0319R-04 | reloc.c:75

Defect: `alloc_mem()` subtracts from `ctx->ptr` with no lower limit (reloc.c:73-76).

(a) Once the relocated data passes the space above `trampoline_end` (about 53.6 KiB in the r44 build, see above), allocations land in the area that head.S:705-708 overwrites with the trampoline image after `reloc()` returns. On BIOS boots the 4 KiB above `trampoline_end` is also video scratch that is written later (video.S:18-21). Past 60 KiB the pointer drops below `trampoline_phys` into whatever conventional memory lies there. On BIOS boots that can include the interrupt vector table and the BIOS data area, which the real-mode BIOS calls in `trampoline_boot_cpu_entry` use later. Nothing reports any of this, and `__start_xen()` later reads the overwritten data. For comparison, the EFI boot allocator stops when it runs out of room (`ebmalloc()`, xen/common/efi/ebmalloc.c:34-35).

(b) `ROUNDUP(bytes, 16)` wraps to 0 for `bytes` from 0xFFFFFFF1 to 0xFFFFFFFF (macros.h:4), and `copy_mem()` then copies `bytes` bytes over earlier allocations (reloc.c:88-92). Every size `mbi2_reloc()` passes is a multiple of 16 or 24 and at most 0xFFFFFFF0, so (b) can only come from `mbi_reloc()`'s raw `mmap_length` (reloc.c:167) or from `copy_string()`'s length. A copy of that size wrecks memory with or without the wrap.

Reach: as above. (a) is reachable with well-formed data only when the metadata passes about 50 KiB, for example about 2,000 memory-map entries of 24 bytes or very long command lines. A normal Qubes boot (one Xen command line, the dom0 kernel and initramfs, a memory map of tens to a few hundred entries) needs a few KiB. That figure is my estimate; I didn't measure it.

Effect: silent corruption of the boot data or of low memory. The boot then fails or runs with wrong data.

Newer code: unchanged. r43 reloc.c:75-78 has `return alloc -= ALIGN_UP(bytes, 16);`.

Earlier reports: V-042-01 mentions the missing lower bound in passing, as "Related, not memory safety" (R/XV-042/VARIANTS.md:17), without a lead. I count it as a defect, because the writes below the heap end up in memory that is later reused or still in use.

## X44-0319R-05 | reloc.c:155

Defect: on Multiboot1 boots, `mods_count` comes straight from the bootloader's structure, and `mods_count * sizeof(module_t)` is computed in 32 bits (reloc.c:154-155). For `mods_count >= 0x10000000` it wraps, `copy_mem()` copies a short array, and the loop (reloc.c:159-163) reads and rewrites `mods[i].string` far past it. The loop index `int i` (reloc.c:142) is converted to unsigned for the comparison. It would only matter after more than `INT_MAX` iterations, which no module array that fits in 4 GiB can need, so I don't count it as a separate defect. `mmap_length` is passed on with no bound at reloc.c:167; that part is X44-0319R-04.

Reach: Multiboot1 boots only (`multiboot` in GRUB or another Multiboot1 loader), otherwise as above. A count above about 3,400 already overruns the heap without the wrap.

Effect: out-of-bounds reads and writes during boot, so the boot fails.

Newer code: unchanged. r43: reloc.c:156-165.

Earlier reports: XF44-0339 FINDINGS.md:47 (the uncapped count, as the precondition of X44-0339-01).

## Shared root cause

X44-0319R-02 to -05 come from one place. `reloc.c` trusts every size in the bootloader's structure, and its allocator has no lower limit. A fix, described here in words only, would check each tag's size against its header and against what is left of `total_size`, cap the module count where it is read (as `__start_xen()` does later), and make `alloc_mem()` fail when the pointer would go below `trampoline_end` (or below `trampoline_end` plus the video scratch on BIOS boots). All of this is boot-only hardening against a broken bootloader. It is not a security fix under the Qubes threat model.
