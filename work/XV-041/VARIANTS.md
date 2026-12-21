# XV-041 variants

Search per kept lead: one `xenidx.py similar` on the lead's function and two `query` runs on the r43 index that describe the code pattern, top 12 hits each (all 36 runs are in `xenidx-runs.txt`). Three new locations follow. The table at the end lists the hits that were read and why they add nothing.

## LEAD V-041-01 | xen/arch/x86/acpi/cpufreq/powernow.c:216 | powernow_cpufreq_cpu_init() publishes cpufreq_drv_data[cpu] before the frequency table exists and frees it before clearing the pointer
VERDICT V-041-01: code-note

This is the AMD copy of X43-0086-03. `powernow_cpufreq_cpu_init()` stores the new zeroed `data` in the global `cpufreq_drv_data[cpu]` (powernow.c:216) before `data->freq_table` is allocated. Its error labels free `data->freq_table` and `data` before setting the pointer back to NULL (powernow.c:298-302). `powernow_cpufreq_cpu_exit()` uses the correct order. `powernow_cpufreq_verify()` checks only that the pointer is non-NULL, then passes `data->freq_table` to `cpufreq_frequency_table_verify()` (powernow.c:189-198), which reads `table[0]` with no NULL check (drivers/cpufreq/utility.c:259).

Reach: a dom0 `XEN_SYSCTL_pm_op` (set governor or parameter, under `sysctl_lock`) racing a dom0 `XENPF_set_processor_pminfo` (under `xenpf_lock`) or a CPU online on the same CPU. `cpufreq_add_cpu()` publishes the policy before it calls the driver's init (drivers/cpufreq/cpufreq.c:279-281), so the sysctl finds it. Only dom0 can make either call (`XSM_PRIV`, no XSM in the Qubes build). This driver is the one Xen registers by default on AMD hosts with hardware P-states (`cpufreq_controller` defaults to `FREQCTL_xen`, drivers/cpufreq/cpufreq.c:65; acpi/cpufreq/cpufreq.c:658-660).

Effect: a NULL read in Xen inside the window, or a use after free on the error path. Both need dom0 to race its own hypercalls.

Newer code: r44 and dev-qubes have no `cpufreq_drv_data[]` (upstream 887cccf03e, "cpufreq: eliminate cpufreq_drv_data[]"), so this order is r43 only. The general lack of a lock between these paths remains (X44-0300-01, X43-0095-05). The XF43-0086 reviewer noted this site in its variant notes but filed no lead for it. It belongs in the same note as X43-0086-03.

## LEAD V-041-02 | xen/drivers/acpi/pmstat.c:102 | do_get_pm_info() reports state_count - platform_limit with the unchecked platform_limit
VERDICT V-041-02: duplicate V-036-01 (XV-036: code-note; this is the r43 copy of the same line, r44 pmstat.c:300)

`PMSTAT_get_pxstat` sets `pxpt->u.usable = state_count - platform_limit` (pmstat.c:102) and copies it to dom0 as the 8-bit `op->u.getpx.usable` (pmstat.c:128). `platform_limit` is the value `set_px_pminfo()` stores unchecked (X43-0086-01). A value above `state_count` wraps and dom0 reads a wrong count. No memory access depends on it. r43 computes the same expression in `cpufreq_statistic_init()` (drivers/cpufreq/utility.c:133), but `do_get_pm_info()` overwrites it before dom0 reads it, so that copy has no separate effect. The range check in `set_px_pminfo()` that fixes X43-0086-01 fixes both.

## LEAD V-041-03 | xen/drivers/char/ehci-dbgp.c:1349 | ehci_dbgp_init_preirq() maps one fixmap page for the EHCI BAR and adds the BAR's page offset and the 12-bit debug-port offset without checking that the registers stay in that page
VERDICT V-041-03: code-note

Same pattern as X43-0093-03 and X43-0094-01: MMIO registers addressed past the part of the BAR that Xen mapped. `ehci_dbgp_init_preirq()` maps a single page (`FIX_EHCI_DBGP`, ehci-dbgp.c:1341), adds `bar_val & ~PAGE_MASK` (ehci-dbgp.c:1343) and then the debug-port offset read from the controller's capability (`(debug_port >> 16) & 0xfff`, ehci-dbgp.c:1323) to form `ehci_debug` (ehci-dbgp.c:1349). Nothing checks that the offsets plus the size of `struct ehci_dbg_port` fit in the page. The FIXME at ehci-dbgp.c:1337-1340 says the BAR size isn't known and assumes a page is enough.

Reach: boot and S3 resume only, and only with `dbgp=ehci` set by the administrator. The offsets come from the host's own EHCI controller. A conforming controller with a BAR of 4 KiB or less can't cross a page, because a BAR is aligned to its size and the debug registers lie inside it. So only a controller with a larger BAR and a debug offset near 4 KiB, or a malformed capability, gets there.

Effect: reads and writes into the next fixmap slot or an unmapped page, so wrong device accesses or a Xen page fault during boot.

Newer code: unchanged in r44 (ehci-dbgp.c:1343-1351) and dev-qubes (ehci-dbgp.c:1343-1351). No earlier record: XF44-0301 filed four other ehci-dbgp leads, and XF43-0094 mentioned this spot as outside its chunk.

## Hits read that add nothing

| Lead | Hits read | Result |
|---|---|---|
| X43-0086-01 | `powernow_cpufreq_verify()` (powernow.c:196), `hwp_cpufreq_verify()`, `cpufreq_limit_change()`, `do_get_pm_info()` | The powernow read is X44-0262-02 (XV-036 checked r43 too). The HWP hook doesn't read `perf->states`. `cpufreq_limit_change()` checks first. `do_get_pm_info()` is V-041-02. |
| X43-0086-02 | `extract_msr()`, `acpi_cpufreq_guess_freq()`, powernow `get_cpu_data()`, `powernow_cpufreq_cpu_init()` | `extract_msr()` maps through `.index`. `guess_freq()` reads `states[i+1]` for `i < state_count - 1`, and `set_px_pminfo()` requires `state_count >= 2`. The powernow `policy->cur` read of an unwritten slot is X44-0262-03. The radix-tree, hashtable and talloc hits are unrelated. |
| X43-0086-03 | `powernow_cpufreq_cpu_init()`, `hwp_cpufreq_cpu_init()`, scheduler `alloc_pdata`/`free_pdata` hits | powernow is V-041-01. HWP publishes a zeroed `hwp_drv_data` early, but it holds no pointers and its error path clears before freeing (hwp.c:423-437), so only the general missing lock remains (X44-0300-01). The scheduler hits run under the CPU-map and scheduler locks. |
| X43-0091-01 | `set_cpufreq_gov()`, `set_cpufreq_para()`, `set_cpufreq_cppc()`, `cpufreq_driver_getavg()`, `get_cur_val()`, `do_platform_op()` | All are callees or siblings of the same unlocked `do_pm_op()` paths (X44-0300-01, X43-0095-05). `do_platform_op()` takes `get_cpu_maps()` for its own per-CPU queries. |
| X43-0091-02 | `get_hwp_para()`, `get_cpufreq_ondemand_para()`, `vcpumask_to_pcpumask()`, `xenctl_bitmap_to_cpumask()`, `XENPF_getidletime` | None sizes a buffer from shared state and then fills it from that state without a bound. |
| X43-0092-01 | `ehci_dbgp_resume()`, `dbc_uart_resume()`, `cpufreq_dbs_timer_resume()`, `time_resume()` | ehci returns when the port was never set up, xhci-dbc initialises its timer before any early return, and the ondemand timer issue is X44-0308-02. |
| X43-0092-02 | `setup_irq()`, `request_irq()` callers, `create_irq()`, `irq_to_vector()` | Every other caller passes an IRQ from `create_irq()` or a GSI. ns16550 is the only x86 console driver with an `.irq` hook. |
| X43-0093-01 | `strsep()` callers, `cpufreq_cmdline_parse()`, `cpufreq_dbs_handle_option()`, `hwp_cmdline_parse()`, `parse_psr_param()`, `parse_pci_param()`, `split_string()`, `get_option()` | The handlers check `val` before use, or use the returned token. |
| X43-0093-02 | `parse_dom0_max_vcpus()`, `parse_dom0_nodes()`, `serial_parse_handle()`, `parse_psr_param()` | Each `+ 1` steps over a character already seen to be non-NUL, or the loop stops at the terminator. |
| X43-0093-03 | `ehci_dbgp_init_preirq()`, `mcfg_ioremap()`, `map_iommu_mmio_region()`, vPCI register helpers | ehci is V-041-03. The others map the full size they were given, from firmware tables. |
| X43-0094-01 | `dbc_reset_debug_port()`, `pci_find_next_cap_ttl()`, `pci_find_next_ext_capability()`, ehci `find_dbgp()` | `dbc_reset_debug_port()` is already part of X43-0094-01. The PCI helpers walk config space, which their accessors bound. |
| X43-0094-02 | `__acpi_map_table()`, `acpi_os_map_memory()`, `apei_range_map()`, `ioremap()`, `msix_fixmap_alloc()` | Each maps at least the pages covering its range, or fails and returns NULL. |
