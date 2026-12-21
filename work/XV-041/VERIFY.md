VERDICT X43-0086-01: duplicate X44-0261-01 (XV-036: code-note; the same read in the r43 file, whose store side is X43-0095-01)
VERDICT X43-0086-02: duplicate X44-0261-02 (XV-036: code-note)
VERDICT X43-0086-03: code-note
VERDICT X43-0091-01: duplicate X44-0300-01 (the same unlocked do_pm_op() paths in r44 pm-op.c, second review in XV-039; r43 cpufreq-core side X43-0095-05, second review in XV-042; on its own a code-note)
VERDICT X43-0091-02: duplicate X44-0300-01 (the second defect that lead describes; on its own a code-note)
VERDICT X43-0092-01: duplicate X44-0303-01 (second review in XV-039; on its own a code-note)
VERDICT X43-0092-02: duplicate X44-0303-02 (second review in XV-039; on its own a code-note)
VERDICT X43-0093-01: code-note
VERDICT X43-0093-02: code-note
VERDICT X43-0093-03: duplicate X44-0304-01 (second review in XV-039; on its own a code-note)
VERDICT X43-0094-01: duplicate X44-0306-02 (second review in XV-039; on its own a code-note)
VERDICT X43-0094-02: duplicate X44-0306-02 (its body covers the sub-page BAR case, XF44-0306/FINDINGS.md:79; on its own a code-note)

# XV-041: second review of the leads of XF43-0085 to XF43-0094

Tree: r43 (Xen 4.19.6 with the qubes-vmm-xen release4.3 queue at rel 9), `/srv/lanes/xenwave/trees/r43`. Newer code: QubesOS/xen `dev-qubes` at `119f9b8f47` (22 Nov 2026) on the lab host, and the r44 tree. Paths are relative to `xen/`. Every verdict comes from reading the code. I ran no test and wrote no test code.

Ten reviewer lanes noted 12 leads, all in D0 files and all filed by the reviewers as code-notes. All 12 are real defects. None can be reached by an HVM or PVH qube, a stub domain or a driver domain under Qubes defaults, so none needs a lab test. Nine repeat a defect that an r44 lead already records for the same code. Three are new: two hardened upstream after 4.19, and one exists only in r43 because upstream removed the array it depends on. Lanes XF43-0085, 0087, 0088, 0089 and 0090 noted no leads.

Reach facts used below: the Qubes build has no XSM (`# CONFIG_XSM is not set`), so `do_sysctl()` and `do_platform_op()` refuse every caller but the control domain (`xsm_sysctl(XSM_PRIV)`, `xsm_platform_op(XSM_PRIV)`). Qubes boots Xen with `console=none` and no `com1=`, `com2=` or `dbgp=`, so the ns16550 and xhci-dbc consoles are never registered by default (`ns16550_parse_port_config()` returns at drivers/char/ns16550.c:1822-1827 when the option is empty and no default baud rate is set). The release build has `# CONFIG_DEBUG is not set`, so `ASSERT()` is compiled out.

## X43-0086-01 | arch/x86/acpi/cpufreq/cpufreq.c:457 | acpi_cpufreq_verify() reads perf->states[platform_limit] with an unchecked index

The code. `acpi_cpufreq_verify()` caps the policy maximum at `perf->states[perf->platform_limit].core_frequency` (cpufreq.c:456-457). `platform_limit` is the `_PPC` value from dom0's `XENPF_set_processor_pminfo`. `set_px_pminfo()` stores it with no range check (drivers/cpufreq/cpufreq.c:561). The only check, `platform_limit >= state_count` returning `-EINVAL`, is in `cpufreq_limit_change()` (drivers/cpufreq/cpufreq.c:182). It runs only for a later `_PPC` update, after the store.

Two paths reach the read with a bad value. On the first upload with all four flags, `init` isn't set yet, so `cpufreq_limit_change()` is skipped and `cpufreq_cpu_init()`, `cpufreq_add_cpu()` and `__cpufreq_set_policy()` call the verify hook at once (drivers/cpufreq/cpufreq.c:575-577, 313; drivers/cpufreq/utility.c:450). On a later `_PPC`-only upload, `cpufreq_limit_change()` fails but the value stays stored, and every later policy change runs verify with it.

Reach: dom0 only. In r43 acpi-cpufreq is registered on Intel only when the HWP driver isn't used (`cpufreq_xen_opts`/`cpufreq_xen_cnt`, drivers/cpufreq/cpufreq.c:67-69, and cpufreq.c:635-655). The AMD driver has the same read (powernow.c:196, X44-0262-02).

Effect: a read up to 2^32 times 48 bytes past the `states` array, so a Xen page fault for a far index, or a wrong maximum frequency for a near one.

Newer code and earlier reports: unchanged in dev-qubes (acpi/cpufreq/acpi.c:340, drivers/cpufreq/cpufreq.c:661) and r44. Recorded as X44-0261-01 (XV-036: code-note), and the store side as X43-0095-01 and X44-0307-04. One range check in `set_px_pminfo()` fixes this, X44-0262-02, V-036-01 and V-041-02.

## X43-0086-02 | arch/x86/acpi/cpufreq/cpufreq.c:67 | extract_io() uses a _PSS position as an index into the compacted frequency table

The code. `acpi_cpufreq_cpu_init()` builds `data->freq_table` from `_PSS` and skips every state whose frequency isn't below the previous kept one. Entry k of the table is the k-th kept state, and `.index` holds its `_PSS` position (cpufreq.c:551-562). The table comes from `xmalloc_array()` with `state_count + 1` entries and isn't cleared (cpufreq.c:533). `extract_io()` finds the port value in `perf->states[i].status` and returns `freq_table[i].frequency` with the same `i` (cpufreq.c:65-67). `extract_msr()` maps through `.index` correctly (cpufreq.c:80-82).

With skipped states, `extract_io()` returns another state's frequency, the end marker when `i == valid_states`, or a never-written slot when `i > valid_states`. Every read stays inside the allocation.

Reach: only CPUs whose `_PCT` uses the SYSTEM_IO space. The callers are `check_freqs()`, only with the `acpi_pstate_strict` boot option (cpufreq.c:431), and `get_cur_freq_on_cpu()` through the driver's `.get` hook, which `acpi_cpufreq_cpu_init()` installs only for FIXED_HARDWARE CPUs (cpufreq.c:575). `_PSS` comes from dom0 and the port value from the hardware.

Effect: a wrong current frequency. The transition then fails with `-EAGAIN`, or dom0 reads a wrong or never-written 32-bit value back through `XEN_SYSCTL_pm_op`.

Newer code and earlier reports: unchanged in dev-qubes (acpi/cpufreq/acpi.c:43-46) and r44. Recorded as X44-0261-02 (XV-036: code-note).

## X43-0086-03 | arch/x86/acpi/cpufreq/cpufreq.c:504 | acpi_cpufreq_cpu_init() publishes cpufreq_drv_data[cpu] before freq_table exists and frees it before clearing the pointer

The code. `acpi_cpufreq_cpu_init()` stores the new zeroed `data` in the global `cpufreq_drv_data[cpu]` (cpufreq.c:504), and only later allocates `data->freq_table` (cpufreq.c:533). Its error labels free `data->freq_table` and `data` and only then set the pointer to NULL (cpufreq.c:595-599). `acpi_cpufreq_cpu_exit()` clears the pointer first (cpufreq.c:606-611).

A reader that checks only `data != NULL` can run in that window. `acpi_cpufreq_verify()` does exactly that (cpufreq.c:450-452) and passes `data->freq_table` to `cpufreq_frequency_table_verify()`, which reads `table[0]` with no NULL check (drivers/cpufreq/utility.c:259). `get_cur_freq_on_cpu()` and `acpi_cpufreq_target()` check `freq_table` first (cpufreq.c:325, 379).

Reach: `cpufreq_add_cpu()` publishes the policy before it calls the driver's init (drivers/cpufreq/cpufreq.c:279-281), and `set_px_pminfo()` sets `XEN_PX_INIT` before that (drivers/cpufreq/cpufreq.c:575). So a dom0 `XEN_SYSCTL_pm_op` set-governor call on another vCPU passes `do_pm_op()`'s checks and reaches `__cpufreq_set_policy()` and the verify hook (pmstat.c:318-328). It holds only `sysctl_lock` (common/sysctl.c:54), while the pminfo upload holds only `xenpf_lock` (platform_hypercall.c:238), so nothing orders the two. The CPU-online path is a second writer. Only dom0 makes these calls, and the race needs two dom0 vCPUs racing each other, with acpi-cpufreq in use (see X43-0086-01).

Effect: a NULL read in Xen inside the window, which faults. A use after free in the short window on the error path.

Newer code: upstream 887cccf03e ("cpufreq: eliminate cpufreq_drv_data[]") embeds the driver data in the policy. So r44 and dev-qubes have no separate pointer to publish early (dev-qubes acpi/cpufreq/acpi.c:379), and this window is r43 only. The policy itself is still published before the driver's init with no lock (X44-0300-01, X43-0095-05).

Earlier reports: X43-0095-05 names the driver data among the state that no lock covers, but describes the policy use after free, not this NULL-table window. The XF43-0086 reviewer also noted the AMD copy, now V-041-01. It is a code-note because only dom0 can start either side of the race. It belongs in the same note as X43-0095-05 and V-041-01: a lock that orders the pminfo upload, CPU hotplug and `do_pm_op()` would close all three.

## X43-0091-01 | drivers/acpi/pmstat.c:466 | do_pm_op() uses the CPU's policy with no lock against CPU offline or policy setup

The code. `do_pm_op()` checks `cpu_online(op->cpuid)` (pmstat.c:466). Its handlers then read `per_cpu(cpufreq_cpu_policy, op->cpuid)` and use the policy across allocations, guest copies and governor calls (pmstat.c:209, 318, 336, 417), holding only `sysctl_lock`. Offlining a CPU runs `cpufreq_del_cpu()` from `CPU_DOWN_PREPARE`, which clears the pointer and frees the policy and its CPU mask (drivers/cpufreq/cpufreq.c:399-407). That runs in a tasklet on CPU 0 after the hotplug sysctl or platform op has dropped its own lock. `cpufreq_add_cpu()` also sets `policy->governor = NULL` before it sets the policy (drivers/cpufreq/cpufreq.c:309-313), and frees the policy on its error paths (drivers/cpufreq/cpufreq.c:283-285, 335-343). Meanwhile `get_cpufreq_para()` and `set_cpufreq_para()` dereference `policy->governor` after their own NULL check (pmstat.c:211-212, 290, 338-339).

Reach: dom0 only, with dom0 racing its own `xenpm` call against CPU hotplug, core parking or a pminfo upload.

Effect: a use after free of the policy or a NULL governor dereference in Xen.

Newer code and earlier reports: dev-qubes and r44 move this code to `drivers/acpi/pm-op.c` with the same lack of locking. Recorded for r44 as X44-0300-01, and for the r43 cpufreq core as X43-0095-05. On its own this is a code-note.

## X43-0091-02 | drivers/acpi/pmstat.c:231 | get_cpufreq_para() fills affected_cpus from a CPU mask that can grow after the size check

The code. `get_cpufreq_para()` requires dom0's `cpu_num` to equal `cpumask_weight(policy->cpus)` (pmstat.c:218), allocates `cpu_num` entries (pmstat.c:228), and then writes one entry per set bit of `policy->cpus` with no index check (pmstat.c:230-231). For a `_PSD` domain with SW_ALL or SW_ANY coordination, `cpufreq_add_cpu()` on another CPU of the domain sets a bit in the same shared mask (drivers/cpufreq/cpufreq.c:299) without `sysctl_lock`.

Reach: dom0 only, racing `GET_CPUFREQ_PARA` against a pminfo upload or CPU online, and only with acpi-cpufreq and a shared policy. HWP policies have one CPU each, and powernow refuses a shared policy with more than one CPU (powernow.c:222-230).

Effect: 4-byte heap writes past the allocation, one per CPU added in the window.

Newer code and earlier reports: same loop in dev-qubes (`drivers/acpi/pm-op.c:126-133`, buffer of `max(cpu_num, freq_num)` entries) and r44. X44-0300-01 describes this overflow as its second defect. It needs the same fix as X43-0091-01.

## X43-0092-01 | drivers/char/ns16550.c:580 | ns16550_resume() arms resume_timer, which is never initialised when uart->irq < 0

The code. `ns16550_init_postirq()` returns before both `init_timer()` calls when `uart->irq < 0` (ns16550.c:416-422). `ns16550_resume()` calls `set_timer(&uart->resume_timer, ...)` whenever the UART's IER reads back 0xff (ns16550.c:577-580). `ns16550_com[]` is static, so the timer is all zeroes. `set_timer()` then reaches `activate_timer()`, whose `list_del(&timer->inactive)` writes through the NULL list links (common/timer.c:223-227, include/xen/list.h:181-188). Only the compiled-out `ASSERT()`s would catch it. `ns16550_suspend()`'s `stop_timer()` on the same kind of timer is a no-op in the release build (ns16550.c:512).

`uart->irq < 0` needs a negative `<irq>` in `com1=` or `com2=` (`simple_strtol()`, ns16550.c:1695; `irq=` through `simple_strtoul()` into an int, ns16550.c:1755), or `msi` with `create_irq()` failing (ns16550.c:391). The documented values are an IRQ number, 0 for polling, or `msi`.

Reach: an administrator's boot option, then dom0's S3 resume (`XENPF_enter_acpi_sleep`) while the UART still reads 0xff, as a Super I/O port does before dom0's AML re-enables it.

Effect: a NULL write in Xen on resume, so a page fault and a host crash.

Newer code and earlier reports: unchanged in dev-qubes (ns16550.c:461-468, 622) and r44. Recorded as X44-0303-01.

## X43-0092-02 | drivers/char/ns16550.c:603 | uart->irq has no upper bound before smp_intr_init() and setup_irq() index irq_desc[]

The code. No sanity check limits `uart->irq` (ns16550.c:1841-1854). `ns16550_irq()` returns it whenever it is positive (ns16550.c:603). At boot `smp_intr_init()` writes `irq_to_desc(irq)->arch.vector` and copies into `->arch.cpu_mask` for each serial IRQ (arch/x86/smpboot.c:1452-1459). Then `ns16550_init_postirq()` calls `setup_irq(uart->irq, ...)` (ns16550.c:501), which indexes `irq_desc[irq]` and calls `desc->handler->startup()` (arch/x86/irq.c:1086-1106). `irq_desc` has `nr_irqs` entries, and only the first `nr_irqs_gsi` are initialised (arch/x86/irq.c:425-442). With `CONFIG_NR_CPUS=256` the CPU mask is a pointer that the initialisation allocates, so it is NULL above `nr_irqs_gsi`.

The value comes from the administrator's `com1=` or `com2=`, or with `pci`/`amt` from the 8-bit `PCI_INTERRUPT_LINE` that firmware left (ns16550.c:1459-1470).

Reach: boot only, with a non-default boot option.

Effect: a NULL write or an out-of-bounds heap write during boot, so a boot-time crash or a corrupted IRQ descriptor array.

Newer code and earlier reports: unchanged in dev-qubes (ns16550.c:546, 647) and r44. Recorded as X44-0303-02.

## X43-0093-01 | drivers/char/ns16550.c:1582 | get_token() returns a NULL value for a known key without "="

The code. `get_token()` splits a name/value token with `strsep(&token, "=")` and checks only the returned name (ns16550.c:1581-1583). When the token has no `=`, `strsep()` returns the whole token and sets `token` to NULL. A known key such as `parity` then gets `*value = NULL` (ns16550.c:1590). `parse_namevalue_pairs()` dereferences the value for every key: `*param_value` for `parity` (ns16550.c:1763), and `simple_strtoul()`, `strncmp()` or `parse_pci()` on it for the others (ns16550.c:1737-1800).

Reach: the administrator's `com1=` or `com2=` at boot only, for example `com1=baud=115200,parity`.

Effect: Xen reads through a NULL pointer while it parses its command line, before any domain exists. That is a boot-time fault, or a wrong port setting if address 0 happens to be mapped then.

Newer code: fixed upstream by b27d3b45c7 ("ns16550: harden name/value pair parsing", Jan Beulich, 7 Apr 2026, Reported-by Kamil Frankowicz), which also checks `token` (dev-qubes ns16550.c:1665; r44 ns16550.c:1613). r43 doesn't have it. No earlier lane or tracker item covers r43. It is a code-note because only the trusted boot command line supplies the value.

## X43-0093-02 | drivers/char/ns16550.c:1659 | parse_positional() reads past the end of the option string when the DPS field stops after the data bits

The code. After the data bits (ns16550.c:1655), `parse_positional()` takes the parity character at `*conf` and parses the stop bits from `conf + 1` (ns16550.c:1657-1659) without checking that `*conf` isn't the terminator. With `com1=115200,8`, `conf` points at the NUL, so parsing goes on one byte past the end of the string. That byte lies in the 128-byte stack copy `com_console_options[]` (ns16550.c:1818), which `strlcpy()` fills only up to the terminator (ns16550.c:1830). Stale stack bytes there can set the stop bits, and the positional checks that follow can take an I/O base or IRQ from them. For a 127-character option, the read starts just past the array.

Reach: the administrator's boot option only.

Effect: wrong UART settings taken from stale stack bytes, or the option is rejected. At most a read a few bytes past the buffer, never a write.

Newer code: fixed upstream by 2c43b5611f ("ns16550: harden positional parsing", Jan Beulich, 7 Apr 2026, Reported-by Kamil Frankowicz), which rejects a missing parity character with "bad DPS setting" (dev-qubes ns16550.c:1740-1741; r44 ns16550.c:1689). r43 doesn't have it. No earlier lane or tracker item covers r43.

## X43-0093-03 | drivers/char/ns16550.c:1771 | reg-shift is taken from the command line with no bound

The code. `reg-shift=` is stored with `simple_strtoul()` into the signed `reg_shift` (ns16550.c:47, 1771). The sanity checks cover the baud rate, data bits, `reg-width`, stop bits and I/O base, but not the shift (ns16550.c:1841-1854). `ns_read_reg()` and `ns_write_reg()` address `remapped_io_base + (reg << reg_shift)` (ns16550.c:119, 137). For an MMIO UART, `ns16550_init_preirq()` maps a single fixmap page (ns16550.c:366-370). A shift of 32 or more, or a negative one, is undefined behaviour. A shift of 10 or more puts registers 4 to 7 past the mapped page.

Reach: the administrator's boot option only, and that option already picks any MMIO address through `io-base=`.

Effect: MMIO reads and writes outside the UART's page during boot: a page fault, or accesses through a neighbouring fixmap slot.

Newer code and earlier reports: unchanged in dev-qubes (ns16550.c:1860-1861) and r44 (ns16550.c:1808-1810). Recorded as X44-0304-01.

## X43-0094-01 | drivers/char/xhci-dbc.c:403 | xhci_find_dbc() walks the extended-capability list with no check against the mapped BAR size

The code. `dbc_init_xhc()` computes the BAR size and maps only that many pages (xhci-dbc.c:360, 367), and doesn't keep the size. `xhci_find_dbc()` starts at `HCCPARAMS1[31:16]` dwords (up to 256 KiB), then follows up to 48 next pointers of up to 1020 bytes each. Only the hop counter limits it (xhci-dbc.c:401-409). `dbc_reset_debug_port()` has the same walk (xhci-dbc.c:823-848). The reviewer covered both.

Reach: only with `dbgp=xhci`, at boot (`dbc_open()`), on dom0's S3 resume (`dbc_uart_resume()`), and when the controller was reset while shared (`dbc_ensure_running()`, xhci-dbc.c:1002-1021). The offsets come from the controller's read-only capability registers. Under `share=yes`, which the command-line documentation calls not security supported, a driver domain owning the controller can reset it, but it can't change those registers. The re-walk runs only when the DCE bit reads clear (xhci-dbc.c:1020), and a device that reads as all ones (in D3, for example) shows DCE set, so a guest can't produce an out-of-range walk from a steady device state.

Effect: reads past the mapped pages, so a Xen page fault, or reads through another fixmap mapping. If the walk stays inside, it returns NULL.

Newer code and earlier reports: unchanged in dev-qubes (xhci-dbc.c:387-417) and r44 (xhci-dbc.c:385-416). Recorded as X44-0306-02.

## X43-0094-02 | drivers/char/xhci-dbc.c:274 | dbc_sys_map_xhc() maps nothing for a BAR below one page but still returns the fixmap address

The code. `dbc_sys_map_xhc()` rejects only sizes above 1 MiB (xhci-dbc.c:271). A size below 4 KiB becomes 0 after `size >>= PAGE_SHIFT` (xhci-dbc.c:274). No page is mapped, and the function still returns `fix_to_virt(FIX_XHCI_END)` (xhci-dbc.c:286). `dbc_init_xhc()` takes that as success (xhci-dbc.c:367-370), and `xhci_find_dbc()` reads `HCCPARAMS1` from it at once (xhci-dbc.c:401).

When: BAR0 must already pass as a 64-bit memory BAR with an address (xhci-dbc.c:341-347), so a device that has gone away fails earlier, since all-ones reads as an I/O BAR. Only a controller whose size probe (xhci-dbc.c:358-360) reports less than a page, or that disappears between the two reads, gets here.

Reach: boot only, with `dbgp=xhci`, and with broken or non-conforming hardware.

Effect: a Xen page fault at boot.

Newer code and earlier reports: unchanged in dev-qubes (xhci-dbc.c:269-289) and r44 (xhci-dbc.c:267-287). XF44-0306 describes this case in the body of X44-0306-02 (FINDINGS.md:79), and one fix, keeping the mapped size and checking against it, covers both.
