# XV-042 variant search

None of the 13 leads is refuted, so each got a variant search. For each one I ran `xenidx.py similar` on the function that holds the defect and two `query` runs that describe the pattern in words, all with `-k 12`, in the lead's tree. The 39 outputs are in `variant-search/` (file `<lead>.similar.tsv`, `<lead>.q1.tsv`, `<lead>.q2.tsv`; the query texts are in `variant-search/QUERIES.txt`). Two patterns are easier to find by text than by meaning, so I also grepped both trees for them:
- a multiplication inside the count argument of `x*alloc_array()`;
- a number parser called on a pointer advanced with `++` (`strtoui(++c`, `simple_strto*(++p`).

One new location came out of this, V-042-01. All other hits were the lead's own neighbours, code another lead already covers, or code that checks its bounds; they are listed below the new lead.

## LEAD V-042-01 | xen/arch/x86/boot/reloc.c:258 | mbi2_reloc() takes the Multiboot2 memory-map tag size without checking it covers the tag header, so a short tag wraps mmap_length and the copy loop writes over memory

VERDICT V-042-01: code-note

`mbi2_reloc()` computes the size of the copied memory map as `(tag size - sizeof(multiboot2_tag_mmap_t)) / entry_size * sizeof(memory_map_t)`, in 32-bit unsigned arithmetic (reloc.c:257-260). It checks `entry_size` (reloc.c:253) but not that the tag size is at least the 16-byte tag header (multiboot2.h:156-162). If a tag says 8 to 15 bytes, the subtraction wraps. With a 24-byte `entry_size`, `mmap_length` then becomes 0xFFFFFFF0. `alloc_mem()` moves the downward bump pointer by that much, which wraps it to 16 bytes above the trampoline heap (reloc.c:73-76, 262). The loop then writes about 179 million 24-byte `memory_map_t` entries from there (reloc.c:267-279; multiboot.h:122-130) and reads its source entries far past the tag. Paging is still off, so this overwrites the memory above the heap, including the loaded Xen image and the modules, and the boot crashes.

Reach: only legacy BIOS Multiboot2 boot (head.S `trampoline_setup` calls `reloc()`, reloc.c:359-360), on the structure the bootloader built, before any domain exists. A bootloader that follows the spec always gives `size = 16 + n * entry_size`, so this needs a broken bootloader, which is part of the trusted boot chain. That makes it a code-note, the same kind of boot-only check as X44-0321-02 (header size fields used without comparing them with the structure that contains them).

Related, not memory safety: `alloc_mem()` has no lower bound, so very large well-formed input could run the heap down into the trampoline. A tag with size 0 stops both tag walks from advancing (reloc.c:204-205, 229-230, and head.S:466-471 before them), so the boot hangs.

Newer code: the same in r43 (reloc.c:259-262) and dev-qubes `119f9b8f47`. Earlier reports: none in the tracker or the lane records. XF44-0319's ledger row for `mbi2_reloc` lists the checks at reloc.c:204, 229, 253, 283 and 303 and marks the function unreachable. I found the problem while spot-checking that row (SPOTCHECK.tsv, REDO.tsv).

## Hits checked, nothing new

- X43-0095-01 (unchecked `_PPC` index): `compat_set_px_pminfo()` only translates the compat layout and calls `set_px_pminfo()` (x86_64/cpufreq.c:33-56). `set_cx_pminfo()` is X43-0084's chunk. `amd_fixup_frequency()` uses `control & 7` to pick one of the eight P-state MSRs (powernow.c:142-148). `get_cpu_data()` stops at both `state_count` and `max_hw_pstate` (powernow.c:180). `cpufreq_frequency_table_target()` and `_verify()` walk to `CPUFREQ_TABLE_END`. `extract_io()` is X43-0086-02.
- X43-0095-02 (32-bit `count * count`): the grep finds three multiplied counts in r43: the lead (utility.c:117) and the two vNUMA distance tables (memory.c:1756, domctl.c:212). Both vNUMA sizes are bounded to 32 nodes by `vnuma_alloc()`'s XSA-77 check (domctl.c:199-202); memory.c uses `d->vnuma->nr_vnodes`, which only `vnuma_alloc()` sets. r44 has none, after 09c316130b.
- X43-0095-03 (statistics index): the Cx statistics bound their indices (`nr = min(stat->nr, power->count)`, cpu_idle.c:1562, 1585). The other hits only read MSRs or counters.
- X43-0095-04 (NULL governor): the other `__cpufreq_governor()` callers are safe here. `cpufreq_del_cpu()` stops the governor only when the domain is complete, which it no longer is after the failure (cpufreq.c:394-396). `set_cpufreq_gov()` installs a non-NULL governor, and the other sysctl paths check for NULL (pmstat.c:211-213, 338-339, 419-420).
- X43-0095-05 (free during CPU offline): `processor_powers[]` (cpu_idle.c:149) is never freed on offline. Per-CPU areas are freed after `CPU_DEAD` through RCU (percpu.c:48-63, 77-81). I found no other reader-free pair.
- X43-0095-06 (re-initialised lock): the other per-CPU `spin_lock_init()` calls run in `CPU_UP_PREPARE`, before the CPU runs (vmx.c:94, trace.c:84), or in `alloc_trace_bufs()` (trace.c:228). That function runs only while tracing is off, when `__trace_var()` returns before taking `t_lock`.
- X43-0098-01 (`deep_features` bound): `setup_force_cpu_cap()`, `is_forced_cpu_cap()` and `boot_cpu_has()` index arrays sized `NCAPINTS`, which include the synthetic words (cpufeatures.h:67). `sanitise_featureset()` stays below 608, `libxl_bitmap_test()` checks the bitmap size, and `elf_xen_feature_set()`/`_get()` take indices from a fixed name table.
- X44-0316-01 (`vcpu_id` as CPU index): the only other array indexed by a vCPU id is checked at domain.c:320 (`vcpu_id < XEN_LEGACY_MAX_VCPUS`). Another is ioreq.c:103: at most 128 HVM vCPUs times a 32-byte request fit the ioreq page. `choose_hwdom_vcpu()` takes the index modulo `max_vcpus`, and `get_cpu_id()` and `XENPF_get_cpuinfo` bound theirs. The direct read at domain.c:1742 is the same defect as the lead and needs the same fix.
- X44-0318-01 (step past the separator): the `++` grep finds only the lead's line (r44 cmdline.c:311, r43 cmdline.c:317). ns16550's `parse_positional()` checks for the NUL before `conf + 1` (ns16550.c:1688-1693). `edd_parse()`, `edid_parse()` and `rows2vmode()` don't step past the input.
- X44-0321-01 (length below 4): `output_length()` is the only x86 reader of a trailing length. The device-tree copy in `common/device-tree/kernel.c` isn't built on x86.
- X44-0321-02 (unchecked header offsets): V-042-01. The other hits are the lead's own functions.
- X44-0321-03 (overstated length): no other caller passes a length that includes data before its start pointer.
- X44-0321-04 (unbounded decompression output): the decompressors themselves are X44-0348, X44-0352 and X44-0355. X44-0352-02 is the gzip side of the same missing output limit.
