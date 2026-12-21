VERDICT X44-0325-01: duplicate X44-0190-02 (XV-020 needs-lab; that lead names mwait_idle() and these lines; XV-035 recorded the acpi_processor_idle() site X44-0259-01 the same way; my reading: needs-lab)
VERDICT X44-0325-02: duplicate X44-0259-02 (XF44-0259 lead, XV-035 code-note; same declarations and post-boot users; my reading: code-note)
VERDICT X44-0326-01: duplicate X44-0259-02 (step 2 of that lead, the `icpu = idle_cpu_acpi` copy; my reading: code-note)
VERDICT X44-0326-02: duplicate X44-0259-02 (step 1 of that lead, the `idle_cpu_acpi.state_table` store; my reading: code-note)
VERDICT X44-0326-03: duplicate X44-0259-02 (step 3 of that lead, the `cmdline_table_adjust()` call; my reading: code-note)
VERDICT X44-0326-04: duplicate X44-0259-02 (step 4 of that lead, the `hpet_broadcast_init()` call; the r43 copy is noted in tracker work/EXP-U16/tools/gen_cc.py:73; my reading: code-note, and on r43 it is reachable with `arat=0` too)
VERDICT X44-0328-01: code-note
VERDICT X44-0328-02: code-note
VERDICT X44-0329-01: code-note
VERDICT X44-0330-01: duplicate upstream a6bc1a68b0 (stable-4.22 29f64dfca2, in 4.22.1; tracker stable-4.22 comparison row 78; my reading: code-note)
VERDICT X44-0330-02: code-note
VERDICT X44-0332-01: code-note

# XV-043: second review of the leads from XF44-0324 to XF44-0333

The ten first-review lanes ran only on Gemini 4 Neon: every assistant message in their `out.jsonl` on aws2 is `gemini/gemini-4-neon` (14 to 41 per lane). Each transcript also names `anthropic/claude-opus-5-5` once or twice, but only in memory-reflection records (`runId: reflection-run-1`), not in review messages. This review ran on Claude Opus 5.5 (`claude-opus-5-5`, every assistant message of this lane), so it comes from another model family.

Lanes XF44-0324, XF44-0327, XF44-0331 and XF44-0333 noted no leads. The other six noted 12, all in boot-class chunks: six in `cpu/mwait-idle.c`, two in `dmi_scan.c`, one in `e820.c`, two in `efi/efi-boot.h` and one in `hvm/dom0_build.c`.

Code read: r44 (`/srv/lanes/xenwave/trees/r44`, Xen 4.22.0 with the qubes-vmm-xen `main` queue at `9b0525df4bcc`), r43 for each lead, and QubesOS/xen `dev-qubes` at `119f9b8f47` (22 Nov 2026) on the lab host as the newer code. Line numbers are r44 unless stated. I also searched `xsa-history.tsv`, the tracker (`/srv/qubes-lab/tracker`, at `1a52b67c3`) and the earlier lane records under R.

skills loaded: qubes-code-quality 2026-12-21T07:47Z (guide read: xen 07:47Z). This lane writes no patch and no text to be sent out.

## Facts several verdicts rely on

1. **Init memory is gone before dom0 can call Xen.** `init_done()` clears `.init.*`, destroys its mappings, returns the pages to the heap, and maps `__2M_rodata_start` to `__2M_rodata_end` read-only (setup.c:853-875). That range holds `.data.ro_after_init` (xen.lds.S:109-119). Any access to `__initdata` or `__init` code after that point, or any write to `__ro_after_init` data, is a page fault in Xen, which panics.
2. **Qubes patch 0625 runs the mwait-idle probe after boot.** When CPU 0 has no idle driver after boot, `set_cx_pminfo()` calls `mwait_idle_init(&cpu_nfb, true)` on dom0's C-state upload (acpi/cpu_idle.c:1379-1394). That upload is `XENPF_set_processor_pminfo` (platform_hypercall.c:565, 590), which `xsm_platform_op(XSM_PRIV)` limits to dom0 (platform_hypercall.c:254, xsm/dummy.h:606-610). Without the Xen option `mwait-idle-acpi`, `mwait_idle_init()` returns `-EPERM` first (mwait-idle.c:2019-2022). The option defaults to false (85-86), and the only file under `/srv/qubes-lab/repos` that mentions it is the patch itself.
3. **Boot code reads only trusted input.** `dmi_scan_machine()`, `e820_add_range()`'s callers, the EFI EDD code and the PVH dom0 builder run once at boot on firmware tables, EFI handles and the Xen command line. Qubes trusts all three. No guest exists yet, and every function involved is `__init`.
4. **Two 4.22.1 fixes touch these files.** The tracker's stable-4.22 list (`proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/stable-4.22-comparison-2026-12-15/stable-4.22-after-4.22.0.tsv`) has the PVH E820 merge fix at row 51 (9f62a1b12a) and the EDD padding fix at row 78 (29f64dfca2). Both come before the 4.22.1 release commit at row 105 (fca4befacb, 27 Nov). r44 is 4.22.0, so both are missing there.

## X44-0325-01 | cpu/mwait-idle.c:1083 | mwait_idle() handles softirqs and the waking interrupt while the CPU is marked idle for RCU (duplicate)

What the code does. `mwait_idle()` sets the CPU's bit in `rcu_ctrlblk.idle_cpumask` with `rcu_idle_enter()` (1083) and then runs `process_pending_softirqs()` with interrupts on (1085). It re-enables interrupts before clearing the bit, both on the abort path (`local_irq_enable()` at 1091, `rcu_idle_exit()` at 1092) and after MWAIT (1127 before 1135). So the interrupt that woke the CPU is handled while the bit is set. On C-states with `irq_enable_early`, interrupts are taken inside MWAIT as well. `mwait_idle_cpu_init()` sets that flag for states with `CPUIDLE_FLAG_IRQ_ENABLE` (the C1 entries of `skx_cstates` and `icx_cstates`) when the CPU has a nonstop TSC (1998-2002), and `mwait_idle_with_hints()` then runs `sti; mwait; cli` (acpi/cpu_idle.c:501-504).

The defect. `rcu_start_batch()` leaves every CPU with the bit out of the grace period it starts (rcupdate.c:368). The comment on `rcu_idle_enter()` assumes "no more read side critical sections" (rcupdate.c:696). Interrupt handlers and softirqs in these windows break that assumption. The guest-driven reader pair is the one XV-020 described: lockless pirq radix-tree lookups in `do_IRQ_guest()`, whose nodes are freed through `call_rcu()`.

Newer code. The order is the same in dev-qubes (1083-1135) and r43 (1098-1150). No XSA and no tracker item covers it.

Why duplicate. XV-020's X44-0190-02 covers both x86 idle drivers and names mwait-idle.c:1083-1085, 1127 and 1135. Its reach, effect and test description apply unchanged. XV-035 recorded the `acpi_processor_idle()` site (X44-0259-01) as the same duplicate. My reading agrees with needs-lab: the window is plain in the code, but only a test can show whether a lookup can stall long enough for a grace period to end.

## X44-0325-02 | cpu/mwait-idle.c:111 | patch 0625's after-boot ACPI probe uses init-only and read-only-after-init objects (duplicate)

What the code does. In r44 the objects on the ACPI path are init-only or read-only after boot: `icpu` is `__ro_after_init` (111), `idle_cpu_acpi` is `__initdata` (1305), `cmdline_table_str` and `cmdline_states` are `__initdata` (82, 141), and `cmdline_table_adjust()` and `get_cmdline_field()` are `__init` (1646, 1587). `mwait_idle_probe()` and `mwait_idle_init()` are not `__init`, and fact 2 shows they run after boot with `from_acpi` true.

The defect and effect. With `mwait-idle-acpi` set, on an Intel family-6 CPU with MONITOR that the built-in table doesn't match and with FFH entries in dom0's `_CST` data (1797-1800), the first access is the store to `idle_cpu_acpi.state_table` (1817). By fact 1 it faults, and Xen panics during dom0 boot, at every boot.

Reach. Only dom0 sends the upload, and only with the opt-in option on a CPU outside the table. On a CPU in the table, the boot-time `mwait_idle_init(false)` succeeds and `set_cx_pminfo()` returns early (cpu_idle.c:1342).

Newer code. dev-qubes `b80d15b058` has the same annotations (111, 1305) and the same calls (1847, 1891). r43's version of the patch (0627) keeps `icpu` as a pointer and `idle_cpu_acpi` `__read_mostly` (r43 mwait-idle.c:114, 1326, 1695), and has no `cmdline_table_adjust()`.

Why duplicate. XF44-0259 reported exactly this chain as X44-0259-02 (steps 1 to 4, checked against the built `xen-syms`), and XV-035 judged it a code-note. My reading agrees: a real crash, reached only through dom0 and an opt-in option. It is worth the tracker note XV-035 asked for, since R4.4's Xen would crash at every boot for anyone who sets the option on such a CPU.

## X44-0326-01 | cpu/mwait-idle.c:1847 | `icpu = idle_cpu_acpi` writes read-only-after-init data after boot (duplicate)

The copy reads `idle_cpu_acpi` (`__initdata`) and writes `icpu` (`__ro_after_init`), so both sides fault after `init_done()`. On today's path it is the second access. The store at 1817 faults before it, so 1847 would only fault first once 1817 is fixed. This is step 2 of X44-0259-02. My reading: code-note, as part of that one defect.

## X44-0326-02 | cpu/mwait-idle.c:1817 | the ACPI table builder stores into `__initdata` after boot (duplicate)

`mwait_idle_state_table_from_acpi()` allocates the new table, fills it from `processor_powers[0]`, and stores the pointer into `idle_cpu_acpi` (1817), which lives in `.init.data` (1305). This is the first faulting access on the path, step 1 of X44-0259-02. My reading: code-note.

## X44-0326-03 | cpu/mwait-idle.c:1891 | the probe calls `__init` `cmdline_table_adjust()` after boot (duplicate)

`mwait_idle_probe()` ends with an unconditional `cmdline_table_adjust()` (1891). That function is `__init` and first reads `cmdline_table_str[0]` (`__initdata`, 1652). With `mwait-idle.table=` also set, it writes `cmdline_states` and calls `get_cmdline_field()`, both init-only. On today's path the earlier store faults first. This is step 3 of X44-0259-02. My reading: code-note.

## X44-0326-04 | cpu/mwait-idle.c:2029 | the ACPI path calls `__init` `hpet_broadcast_init()` on CPUs without ARAT (duplicate)

What the code does. After a successful probe, `mwait_idle_init()` calls `hpet_broadcast_init()` when `X86_FEATURE_XEN_ARAT` is clear (2028-2029). `hpet_broadcast_init()` is `__init` (hpet.c:579), so on the after-boot path this is a call into freed `.init.text`. Upstream's other caller, `amd_cpuidle_init()`, makes the same kind of call but guards it with `vendor_override`, which the boot-time call sets (cpu_idle.c:1494-1514).

Reach. In r44 this call follows the faulting accesses at 1817 and 1847 on the same path, so it is never the first fault there. In r43 it is the first and only fault on that path (r43 mwait-idle.c:1896-1897, hpet.c:593). There, `mwait-idle-acpi` on an Intel CPU outside the table is enough, once ARAT is absent. EXP-U16 wrote "CPUs that reach it have ARAT", but both trees also have the `arat=` option (cpu/common.c:31-32), which clears ARAT on any CPU (r44 intel.c:672-676, r43 intel.c:662-665). So `mwait-idle-acpi arat=0` crashes r43 at dom0's C-state upload on such a CPU. Both options are opt-in, and only dom0 triggers the upload.

Why duplicate. Step 4 of XF44-0259's X44-0259-02 is this call, and tracker `work/EXP-U16/tools/gen_cc.py:73` noted the r43 copy in its patch review. My reading: code-note. The tracker note for X44-0259-02 should list the r43 case and the `arat=0` route.

## X44-0328-01 | dmi_scan.c:123 | bt_ioremap() adds the page offset to a 32-bit length before rounding up to pages

What the code does. `bt_ioremap(paddr_t addr, unsigned int len)` maps `PFN_UP(offs + len)` pages (123). `offs` and `len` are both `unsigned int`, so `offs + len` wraps before `PFN_UP()` widens it. For `len` above `0xffffffff - offs` it maps one page. `dmi_table()` then walks records as long as `data - buf + 4 <= len` (177), and stops early only at an end-of-table record behind an SMBIOS 3 entry point (198). For SMBIOS 3, `len` is the entry point's 32-bit `max_size` (334). The 64-bit test `addr + len <= MB(1)` (117) can also wrap, for an address near 2^64.

Reach. Only firmware supplies `max_size` and the table address, and the scan runs once from `__start_xen()` (setup.c:1961) before any domain exists (fact 3).

Effect. A Xen page fault at boot on firmware whose SMBIOS 3 entry point gives a `max_size` within 4 KiB of 4 GiB, at an address that isn't page-aligned, for a table longer than the rest of its first page. With a plausible `max_size` nothing happens. The other mapping helpers add 64-bit lengths (`ioremap()`, mm.c:6236-6257; `acpi_os_map_memory()`, osl.c:76-95), so this narrowing exists only here.

Newer code and earlier reports. Same line in dev-qubes (123) and r43 (124). No XSA touches the file, and the tracker has no record of it.

Why code-note. The arithmetic is wrong, but only trusted firmware can supply the value, and the worst case is a boot failure on firmware that is already broken.

## X44-0328-02 | dmi_scan.c:461 | dmi_save_ident() reads a record's string-number byte without checking the record's length

What the code does. `dmi_decode()` calls `dmi_save_ident()` for byte offsets 4, 5 and 8 of a type-0 record and 4 to 6 of types 1 and 2 (643-687, for example 660). `dmi_save_ident()` reads `d[string]` at once (461). Nothing compares `dm->length` with the offset, and `dmi_table()` doesn't reject records shorter than the 4-byte header (177-188). For a record shorter than the offset, the byte comes from the record's strings or from the next record. For a short last record, it comes from up to 5 bytes past the table. `dmi_string()` stays inside the table, because `dmi_table()` decodes a record only after finding its double NUL before `len - 1` (185-188), and the string walk stops at the first empty string.

Linux's copy of this parser has both checks: `dmi_decode_table()` stops on `dm->length < sizeof(struct dmi_header)`, and `dmi_save_ident()` returns when `dm->length <= string` (drivers/firmware/dmi_scan.c, torvalds/linux master, read 21 Dec 2026).

Reach and effect. Firmware only, once at boot. The effect is a wrong DMI string, which Xen matches against its quirk list (`dmi_check_system(dmi_blacklist)`, 693). In the rare case of a short last record ending at a page boundary of a vmap'd table, it is a page fault at boot.

Newer code and earlier reports. Same in dev-qubes and r43. No XSA, and no tracker record.

Why code-note. A real missing check, but only trusted firmware supplies the records.

## X44-0329-01 | e820.c:549 | e820_add_range() merges with the following entry by lowering its start without growing its size

What the code does. When the new range `[s, e)` ends exactly where a same-type entry starts (`rs == e`), `e820_add_range()` sets `ei[i].addr = s` and returns success (547-551). It never adds `e - s` to `ei[i].size`, so the entry becomes `[s, s + size)` instead of `[s, re)`, and its top `e - s` bytes drop out of the map. The other merge branch (553-558) and the insert path (570-580) set the size correctly.

Reach. Two built callers, both at boot on firmware data. `iommu_unity_region_ok()` adds each page of a VT-d RMRR or AMD IVMD range that the E820 doesn't cover, one page at a time (drivers/passthrough/x86/iommu.c:793-837, call at 811). `get_fam10h_pci_mmconf_base()` adds the AMD family-10h MMCFG window (x86_64/mmconf-fam10h.c:138). The callers in `guest/hyperv/hyperv.c` and `pv/shim.c` aren't built.

Effect. When an RMRR page that the E820 doesn't cover sits directly below a reserved entry, the last page of that entry drops out of Xen's E820. The exception is an RMRR that also covers that page: the loop then re-adds it through the other branch. dom0 receives this map through `XENMEM_machine_memory_map` (mm.c:4862-4885), so it would see a hole inside firmware-reserved memory. For the family-10h case, the reserved entry that follows would end up covering only its old size from the window's start, leaving most of the 256 MiB window unreserved.

Newer code and earlier reports. Upstream fixed the copy of this code in `pvh_add_mem_range()` with 5dbe9edbbf "x86/PVH: correct PVH Dom0 E820 region merge" (6 Oct 2026, in dev-qubes; stable-4.22 9f62a1b12a, in 4.22.1), which adds the missing `size +=` line there. It did not touch `e820_add_range()`: dev-qubes e820.c:547-551 and r43 e820.c:557-561 still have the bug. No XSA touches the file. XF44-0190 and XV-020 checked this function only for a different overflow.

Why code-note. A clear defect with an obvious one-line fix matching 5dbe9edbbf, but only firmware tables reach it, at boot. It is a non-security finding from code analysis, so under the standing rules it belongs in a tracker note, not a submission.

## X44-0330-01 | efi/efi-boot.h:33 | edd_put_string() decrements the count once more when the source string ends (duplicate)

What the code does. `while ( n-- && *src )` also decrements `n` on the test that ends the loop at the source NUL, so the padding loop (38-39) writes one space too few, and the last byte of the field stays zero. If a string exactly filled the field, the loop would end on the `n--` test with `n` wrapped to `SIZE_MAX`, and the padding loop would write far past the field. All callers in `efi_arch_edd()` pass literals shorter than their field ("PCI" into 4 bytes, "ATAPI", "SCSI", "FIBRE", "1394", "USB" and "I2O" into 8), so only the missing pad byte happens.

Effect. dom0's EDD data reads "PCI\0" where BIOS boots report "PCI ". Constant strings, EFI boot only.

Why duplicate. Fixed upstream by a6bc1a68b0 "x86/EFI: fix padding of EDD strings" (10 Nov 2026, in dev-qubes), which changes the loop to `for ( ; n && *src; --n )`. It is backported to stable-4.22 as 29f64dfca2, which is in 4.22.1 (fact 4). r44 (4.22.0) and r43 (line 25) have the old loop. My reading: code-note. R4.4 gets the fix with 4.22.1.

## X44-0330-02 | efi/efi-boot.h:387 | efi_arch_edd() counts every fixed disk in a u8, and the bound checks stop working when it wraps

What the code does. `boot_edd_info_nr` is a `u8` (asm/edd.h:150), and `boot_edd_info` has `EDD_INFO_MAX` (6) entries of 82 bytes (edd.h:155). Each loop pass computes `info = boot_edd_info + boot_edd_info_nr` first (369), and fills it only below `EDD_INFO_MAX` (378-386). But it increments the counter for every non-removable, non-partition Block I/O handle (387). The device-path cases then write through `info` and `params` whenever `boot_edd_info_nr > EDD_INFO_MAX` is false (400, 419, 427). On the 256th counted handle, `info` is computed at index 255 and the increment wraps to 0, so those checks pass. The ACPI, PCI and messaging cases, and the checksum loop, then write through a pointer about 20 KB past the 6-entry array. The final clamp (492-493) leaves a count of 0 to 5 instead of 6. A smaller slip: the MBR signature's fake drive number uses the counter after the increment (481), so it is one higher than the `info->device` given to the same disk (380). dom0 Linux ignores that field.

Reach. Only UEFI firmware handles, during EFI boot, before any domain exists.

Effect. Memory past `boot_edd_info` is overwritten during EFI boot on machines whose firmware exposes at least 256 fixed whole-disk Block I/O handles, which means large storage fabrics, not Qubes desktops or laptops.

Newer code and earlier reports. Unchanged in dev-qubes (390, 403, 422, 430) and r43 (383). No XSA, and no tracker record.

Why code-note. A real out-of-bounds write, but only firmware controls the handle count, and only at boot.

## X44-0332-01 | hvm/dom0_build.c:882 | acpi_set_intr_ovr() copies a whole override entry without checking its length

What the code does. To build a PVH dom0's MADT, `pvh_setup_acpi_madt()` counts the firmware's interrupt-source overrides (900-901). It then copies each one with `*intsrcovr = *intr` in `acpi_set_intr_ovr()` (876-886), 10 bytes per entry. `acpi_parse_entries()` only checks that the 2-byte subtable header lies inside the table and that `length >= 2` (tables.c:333-341). Unlike the eight handlers in acpi/boot.c, which use `BAD_MADT_ENTRY()` (for example boot.c:266), this callback checks neither the entry length nor the table end (acpi.h:51-53). An override entry shorter than 10 bytes, or one in the table's last bytes, makes the copy read past the entry, and for a last entry up to 7 bytes past the table's end.

Reach. Only with `dom0=pvh`. `opt_dom0_pvh` defaults to `!IS_ENABLED(CONFIG_PV)` (dom0_build.c:268), and Qubes builds with `CONFIG_PV=y` and boots a PV dom0. Even then it needs a malformed firmware MADT. Normally the boot-time `acpi_parse_int_src_ovr()` rejects such an entry first, and `acpi_process_madt()` then disables ACPI (boot.c:682-688), which stops the later parse. The first reviewer lists the cases that get past that check: `noapic` or `acpi=noirq`, or more than `MAX_IRQ_SOURCES` overrides.

Effect. Wrong override entries in a PVH dom0's MADT, or a page fault in Xen while it builds dom0, on broken firmware only.

Newer code and earlier reports. Same in dev-qubes and r43 (r43 dom0_build.c:865-882). XSA-378 changed other code in this file. No tracker record.

Why code-note. A real missing length check, in code Qubes doesn't run, on input only firmware supplies.
