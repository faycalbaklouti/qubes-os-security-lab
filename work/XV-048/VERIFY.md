VERDICT X44-0375-01: refuted
VERDICT X44-0385-01: code-note
VERDICT X44-0387-01: code-note
VERDICT X43-0104-01: duplicate X44-0190-02 (XV-020 needs-lab; r43 mwait_idle() has the same order at 1098-1150; my reading: needs-lab)
VERDICT X43-0104-02: duplicate X44-0259-02 (XV-035 code-note, whose verdict names this r43 write; the declaration half of X43-0105-01; my reading: code-note)
VERDICT X43-0105-01: duplicate X44-0259-02 (XV-035 code-note, whose verdict names the r43 preferred_states_mask write at 1740-1758; my reading: code-note)
VERDICT X43-0105-02: duplicate X44-0326-04 (XV-043, filed under X44-0259-02; XV-043 already noted the r43 call at 1896-1897 and the `arat=0` route; my reading: code-note)
VERDICT X43-0106-01: duplicate X44-0330-01 (XV-043; fixed upstream by a6bc1a68b0, which is in dev-qubes; r43 line 25 has the old loop; my reading: code-note)

# XV-048: second review of the leads from XF44-0375, XF44-0385 to XF44-0387, XF43-0099 to XF43-0101 and XF43-0104 to XF43-0106

The ten first-review lanes ran only on Gemini models. I counted the model of each assistant message in their `out.jsonl` on aws2. Eight ran on `gemini/gemini-4-neon` only. XF44-0375 had 80 Neon and 20 `gemini/gemini-4-carbon` messages, and XF43-0099 ran mostly on Carbon (225 of 235). This review ran on Claude Opus 5.5 (`anthropic/claude-opus-5-5`, every assistant message of this lane), so it comes from another model family.

XF44-0386, XF43-0099, XF43-0100 and XF43-0101 noted no leads. The other six lanes noted 8, all in boot-class chunks: three in r44 boot code, and five in r43's `cpu/mwait-idle.c` and `efi/efi-boot.h`.

Code read: r44 and r43 (`/srv/lanes/xenwave/trees`), and QubesOS/xen `dev-qubes` at `119f9b8f47` (22 Nov 2026) on the lab host as the newer code. Line numbers are for the tree the lead names, unless stated. I also searched `xsa-history.tsv`, the public XSA list up to XSA-552 (15 Dec 2026), the tracker (`/srv/qubes-lab/tracker` at `6d30ee71f0`), and the earlier lane records under R.

skills loaded: qubes-code-quality (sections 0 to 2), with the outlines of qubes-description-quality and clear-human-communication, 2026-12-21T08:35Z. guide read: xen (`references/repos/xen.md`) 2026-12-21T08:35Z.

## Facts several verdicts rely on

1. The Xen command line that the Qubes installer sets by default is `console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096` (qubes-anaconda `qubesos.conf:56`). The installer's own EFI entry boots with `console=vga` (qubes-lorax-templates `xen-efi.cfg:15`).
2. `init_done()` zeroes and unmaps the init sections, then maps `.rodata` and `.data.ro_after_init` read-only (r43 `setup.c:734-780`, the remap at 774-777). dom0's Linux uploads its C-state data later, during its own boot.
3. With XSM off, as under the Qubes defaults, `XENPF_set_processor_pminfo` is dom0-only (`xsm_platform_op(XSM_PRIV)`).

## X44-0375-01 | drivers/acpi/utilities/utmisc.c:90 | a status with a class but no sub-code would index one entry before the name array (refuted)

What the code does. `acpi_ut_validate_exception()` splits the 32-bit status into a class (`status & AE_CODE_MASK`) and a sub-code (76-78). For the environmental class it indexes `acpi_gbl_exception_names_env[sub_status]`, whose entry 0 is "AE_OK" (82; `acexcep.h:192-225`). For the other four classes it indexes `[sub_status - 1]` after checking only `sub_status <= AE_CODE_*_MAX` (88-115), and those arrays start at sub-code 1 (`acexcep.h:227-299`). So 0x1000, 0x2000, 0x3000 or 0x4000 would read `array[0xffffffff]`, far outside the array.

Reach. No caller can pass such a value. Every defined AE_* code outside the environmental class has a sub-code of at least 1 (`acexcep.h:102-134` and on). The function's only caller is `acpi_format_exception()` (`utglobal.c:69-88`). Its two x86 callers, `erst_init()` (`erst.c:792-798`) and `acpi_hest_init()` (`hest.c:180-186`), pass the result of `acpi_get_table_phys()`. That function returns AE_BAD_PARAMETER (0x1001), AE_NOT_FOUND (0x0005), or whatever `acpi_tb_verify_table()` returns: AE_NO_MEMORY (0x0004), AE_BAD_CHECKSUM (0x2003, only with `ACPI_CHECKSUM_ABORT`) or AE_OK (`tbxface.c:222-254`, `tbinstal.c:62-96`, `tbutils.c:178-201`). Firmware can't choose an `acpi_status`, because Xen has no AML interpreter. And all of this is `__init` code that runs before any domain exists.

Newer code and earlier reports. Same in dev-qubes (`utmisc.c:88-114`) and r43 (`utmisc.c:85-111`). No XSA, and no tracker or lane record.

Why refuted. The missing `sub_status != 0` check is real, but no value that reaches the function can trigger it. It would matter only if a future caller passed a bare class code.

## X44-0385-01 | drivers/video/lfb.c:155 | the boot framebuffer console sizes its per-row array by the column count (code-note)

What the code does. `lfb_init()` allocates `lfb.line_len` with `text_columns` entries (155). `lfb_redraw_puts()` uses it as one entry per text row: for each row `i` from `min_redraw_y` to `ypos` it reads `line_len[i]`, then writes `line_len[i] = width` (85-96). `ypos` runs up to `text_rows - 1` (69-72). `vesa_init()` sets `text_columns = width / font->width` and `text_rows = height / font->height` (`vesa.c:98-99`). So whenever `text_rows > text_columns`, once the console reaches row `text_columns`, the loop reads and writes past the array. The value read past the array also feeds `nr_cells`, the length of the `memcpy()` into the framebuffer line in `lfb_show_line()` (52, 95). A large stale value there copies past `lfb.lbuf` and past the end of that framebuffer line.

Reach. Only the redraw mode uses `line_len`. It runs from `vesa_init()` (`setup.c:1946`) until `video_endboot()`, where `vesa_endboot()` either switches to `lfb_scroll_puts()`, which doesn't use the array, or frees the console (`vesa.c:140`, `148-165`; `vga.c:92-171`). All of that happens before dom0 runs. `vesa_early_init()` picks the font only when the Xen command line has `console=vga` (`console.c:1089-1094`, `vga.c:82-85`). Without it, `vesa_init()` returns at once (`vesa.c:89-90`). The Qubes default is `console=none` (fact 1). The geometry comes from the VESA mode or the UEFI GOP mode (`efi_arch_video_init()`). With the default font, `text_rows > text_columns` needs an unusual portrait mode:

| Mode height | Font | Condition |
|---|---|---|
| up to 600 | 8x8 | height above width |
| 601 to 768 | 8x14 | width below 0.57 times the height |
| above 768 | 8x16 | height above twice the width |

With `font=8x8`, any portrait mode is enough: an 800x1280 panel gives 100 columns and 160 rows. No domain can influence any of this.

Effect. On such a setup, Xen writes up to `4 * (text_rows - text_columns)` bytes past a small xmalloc block during boot (240 bytes for 800x1280 with `font=8x8`), and it can copy past the framebuffer line. That is heap corruption at boot, which can crash Xen or silently damage other boot-time allocations. The installer's EFI entry boots with `console=vga` (fact 1), so the installer hits it on such a display too.

Newer code and earlier reports. Same in dev-qubes (`lfb.c:155`, last changed by `7ea55796e1`, which only switched it to `xvzalloc_array()`) and in r43 (`lfb.c:152`). No XSA, and nothing in the tracker or the lane records.

Why code-note. The code alone shows the defect, and the fix is one word (`text_rows` as the array size). But only the host's own boot configuration and display mode reach it, and only at boot. It is a non-security finding from code analysis, so it belongs in a tracker note.

## X44-0387-01 | lib/earlycpio.c:132 | a matching cpio member's name is used as a C string without checking that it ends inside the archive (code-note)

What the code does. `find_cpio_data()` checks that the header, name and data fit in the buffer (118-122), and matches the path prefix with `memcmp()` (124-126). Then it passes the rest of the name to `strlcpy()` (132), and Xen's `strlcpy()` calls `strlen()` on its source before copying (`strlcpy.c:18-28`). A long name is also printed with `%s` (127-131). Neither step checks that the name's NUL lies within `c_namesize` bytes. The newc format counts the NUL in `c_namesize`, but the parser doesn't check it.

Reach. The archive is a boot module: the dom0 kernel, its initramfs, or a separate microcode cpio, which the bootloader loads from dom0's `/boot`. With the Qubes default `ucode=scan` (fact 1), Xen scans every module at each boot (`microcode/core.c:801`). `microcode_init_cache()` searches again during the presmp initcalls (722), and `ucode=<n>` takes the same path (859). Both functions that make these calls are `__init` (701, 765), and the parser is built as `earlycpio.init.o` (`lib/Makefile:4`). Only someone who can already write dom0's `/boot` can supply a malformed archive. dracut and `cpio -H newc` always write the NUL.

Effect. If a member matches the microcode path and its name has no NUL, `strlen()` reads on into the padding and the file data. If no zero byte comes first, it reads past the module until it finds one, or reaches unmapped memory and Xen takes a page fault at boot. The copy itself stays within the 18-byte `cd.name`.

Newer code and earlier reports. Same in dev-qubes (`earlycpio.c:118-137`) and r43 (`common/earlycpio.c:138`). No XSA, and no tracker or lane record. XF44-0339's lead in `early_microcode_load()` is a different defect (the module index loop).

A correction to the reviewer's note: it says `ucode=scan` isn't set under the Qubes defaults, but it is (fact 1), so this parser runs on every Qubes boot. The input is still the trusted boot chain's, so the verdict doesn't change.

Why code-note. A missing input check in a boot-only parser whose input only the trusted boot chain controls. It is a non-security finding from code analysis, so a tracker note at most.

## X43-0104-01 | arch/x86/cpu/mwait-idle.c:1098 | mwait_idle() runs softirqs and the waking interrupt while the CPU is marked idle for RCU (duplicate)

What the code does. r43's `mwait_idle()` calls `rcu_idle_enter()` (1098), then `process_pending_softirqs()` (1100). After `mwait` it enables interrupts (1142) before `rcu_idle_exit()` (1150), and the early exit does the same (1105-1107). While the CPU's bit is set in `rcu_ctrlblk.idle_cpumask`, `rcu_start_batch()` leaves the CPU out of every grace period it starts (`rcupdate.c:367`, `698-720`). So timer callbacks and interrupt handlers that run in those windows have no RCU protection. The guest IRQ path does lockless lookups in the pirq radix trees there (`pirq_info(d, domain_irq_to_pirq(d, irq))`, `irq.c:1220`), and radix-tree nodes and pirq structures are freed with `call_rcu()` (`radix-tree.c:75`, `common/domain.c:2131`).

Why duplicate. XV-020 judged this window as X44-0190-02 (needs-lab). That lead names both x86 idle drivers, and XV-020 noted that r43 has the same order. XV-043 filed the r44 `mwait_idle()` copy, X44-0325-01, as its duplicate, and XV-040 did the same for the r43 `acpi_processor_idle()` copy, X43-0084-01. dev-qubes keeps the same order (`mwait-idle.c:1083-1135`), and XV-020 found that its `rcupdate.c` changes are types and includes only. My reading: needs-lab, for XV-020's reason. The window and the guest-driven reach (passthrough interrupts on the read side, a stub domain mapping and unmapping its target's pirqs on the free side) follow from the code. But only a test can show whether a grace period can finish inside the window.

## X43-0105-01 and X43-0104-02 | arch/x86/cpu/mwait-idle.c:1742 and :88 | the after-boot probe of patch 0627 writes preferred_states_mask, which is still __ro_after_init (duplicate)

What the code does. Qubes patch 0627 makes `set_cx_pminfo()` call `mwait_idle_init(&cpu_nfb, true)` for CPU 0 when no idle driver has taken over yet (`cpu_idle.c:1395-1398`). That reaches `mwait_idle_probe(true)` (`mwait-idle.c:1887-1895`). On this path the probe builds its table from dom0's data instead of the built-in one (1681-1695). Then it parses `preferred-cstates=` again: a number is stored with `preferred_states_mask = simple_strtoul(...)` (1742), a state name with `preferred_states_mask |= bit` (1758). The variable is still `__ro_after_init` (88), and `init_done()` has made that section read-only (fact 2). So with `preferred-cstates=` set, the store writes a read-only page, which is a fatal page fault in Xen. The value isn't even used on this path, because only the `!from_acpi` probe calls `mwait_idle_state_table_update()` (1773-1774).

Everything else this path writes is writable in r43. `idle_cpu_acpi` is `__read_mostly` (1326), and `icpu`, `cpuidle_state_table` and `lapic_timer_reliable_states` are plain statics (94, 114, 116-121). The path doesn't read `intel_idle_ids` (`__initconstrel`, 1333), because only the `!from_acpi` branch calls `x86_match_cpu()` (1696-1710).

Reach. The path needs three things. First, `mwait-idle-acpi` (default off, 74) and a non-empty `preferred-cstates=` (default empty, 89). Second, an Intel family-6 CPU with MONITOR that the built-in table doesn't list. Third, CPU 0 C-states from dom0 that all use FFH (1624-1674, 1684-1689). The fault then comes at dom0's C-state upload, which dom0's `xen-acpi-processor` driver does at every boot (fact 3). So only dom0 triggers it, and only with opt-in options.

Why duplicate. XV-035's verdict on X44-0259-02 (code-note), the r44 form of the same patch, already names this r43 write: "It writes `__ro_after_init` data (`preferred_states_mask`, 88) only if `preferred-cstates=` is also given (1740-1758)." X43-0104-02 is the declaration half of the same defect, in the other chunk of the file. r44 and dev-qubes no longer have the variable, because upstream `217db3fe62` removed the `preferred-cstates` option. My reading: code-note for both.

## X43-0105-02 | arch/x86/cpu/mwait-idle.c:1897 | the after-boot path calls __init hpet_broadcast_init() on CPUs without ARAT (duplicate)

What the code does. After a successful probe, `mwait_idle_init()` calls `hpet_broadcast_init()` when ARAT is clear (1896-1897). `hpet_broadcast_init()` is `__init` (`hpet.c:593`), and on the after-boot path `init_done()` has already destroyed the init mappings (fact 2). So the call jumps into unmapped `.init.text`, which is a fatal page fault in Xen.

Reach. The path of X43-0105-01, on a CPU with ARAT clear. Current Intel CPUs have ARAT, but `arat=0` clears it (`cpu/common.c:29-30`, `intel.c:662`). Without `preferred-cstates=`, this is the first fault on the path. `amd_cpuidle_init()` also calls `hpet_broadcast_init()` (`cpu_idle.c:1510-1513`), but only while `vendor_override` is 0, and its first run, from the presmp initcall when cpuidle is on (1716-1718, 1694-1698), always sets it (1462-1475, 1505-1534). Only dom0 triggers this, and only with opt-in options.

Why duplicate. XV-043 filed the r44 call (`mwait-idle.c:2029`) as X44-0326-04, under X44-0259-02, and that verdict already covers the r43 copy: "In r43 it is the first and only fault on that path (r43 mwait-idle.c:1896-1897, hpet.c:593)", reachable with `mwait-idle-acpi arat=0`. dev-qubes still has the call (`mwait-idle.c:2029`). My reading: code-note.

## X43-0106-01 | arch/x86/efi/efi-boot.h:25 | edd_put_string() decrements the count once more on the test that ends the copy (duplicate)

What the code does. `while ( n-- && *src )` also decrements `n` on the test that stops at the source's NUL (25-26), so the padding loop (30-31) writes one space too few. If a source exactly filled its field, the loop would instead stop on the `n--` test with `n` wrapped to `SIZE_MAX`, and the padding loop would write far past the field. The seven callers in `efi_arch_edd()` pass literals shorter than their fields: "PCI" into the 4-byte `host_bus_type`, and "ATAPI", "SCSI", "FIBRE", "1394", "USB" and "I2O" into the 8-byte `interface_type` (418-454; `asm/edd.h:51-52`). So only the missing last space happens, and dom0's EDD data then reads, for example, "PCI\0" instead of "PCI ". EFI boot only.

Why duplicate. XV-043 judged the r44 copy as X44-0330-01. Upstream fixed it with `a6bc1a68b0` "x86/EFI: fix padding of EDD strings" (10 Nov 2026, in dev-qubes, `efi-boot.h:31-40`), which changes the loop to `for ( ; n && *src; --n )`. XV-043 also found it in 4.22.1 as `29f64dfca2`. r43 (4.19.6-9) still has the old loop. My reading: code-note.
