# FINDINGS: X44-0149 (r44 xen/arch/x86/nmi.c:1-607)

One lead. It is reachable only with a non-default Xen command-line option, so under Qubes defaults no function of this chunk is reached by a domain of the threat model (see "Reachability note" at the end).

## LEAD X44-0149-01 | xen/arch/x86/nmi.c:497 | nmi_watchdog_tick() counts every NMI toward the stuck-CPU panic before checking that it was a watchdog NMI

Path from the attacker to the line:

- A physical NMI arrives on a CPU. External platform NMIs (PCI SERR#, IOCHK#) are routed to the BSP (`nmi_cpu`, xen/arch/x86/traps.c:89, 1975).
- `do_nmi()` xen/arch/x86/traps.c:1941 -> xen/arch/x86/traps.c:1970-1971:

  ```c
  if ( (nmi_watchdog == NMI_NONE) ||
       (!nmi_watchdog_tick(regs) && watchdog_force) )
  ```

- `nmi_watchdog_tick()` xen/arch/x86/nmi.c:486.

What goes wrong (code quoted from r44):

```c
489    unsigned int sum = this_cpu(nmi_timer_ticks);
491    if ( (this_cpu(last_irq_sums) == sum) && watchdog_enabled() )
492    {
497        this_cpu(alert_counter)++;
498        if ( this_cpu(alert_counter) == opt_watchdog_timeout*nmi_hz )
499        {
500            console_force_unlock();
501            printk("Watchdog timer detects that CPU%d is stuck!\n", ...);
503            fatal_trap(regs, 1);
504        }
505    }
...
516        /* Work out if this is a watchdog tick by checking for overflow. */
517-550    ... watchdog_tick = false; ...
551        write_watchdog_counter(NULL);
```

The stuck test runs on every NMI, before lines 516-550 decide whether the perf counter overflowed (`watchdog_tick`). `nmi_timer_ticks` only advances once per second (`nmi_timer_fn()`, xen/arch/x86/nmi.c:211-212, `MILLISECS(1000)`). So every NMI that arrives within one second of the last timer tick counts toward the threshold, whatever its source. The threshold is `opt_watchdog_timeout * nmi_hz`, with `opt_watchdog_timeout` 5 by default (xen/arch/x86/nmi.c:79) and `nmi_hz = max(1UL, cpu_khz >> 20)` after the boot self-test (xen/arch/x86/nmi.c:204). That gives 5 on a CPU under about 2.1 GHz and 10 on a 2.1-3.1 GHz CPU.

Consequences:

- shown: any NMI (watchdog, SERR, IOCHK, unknown) increments `alert_counter` while `nmi_timer_ticks` is unchanged (lines 489-497), so the effective timeout is "N NMIs in one second", not "N seconds of watchdog ticks".
- inferred: a burst of about `(opt_watchdog_timeout - 1) * nmi_hz` extra NMIs on one CPU inside one second reaches `fatal_trap(regs, 1)` (line 503) and crashes the host, although the CPU is not stuck. With the defaults that is 4 to 9 extra NMIs.
- inferred: on a non-watchdog NMI, `write_watchdog_counter(NULL)` (line 551) still reloads the perf counter, which postpones the next real watchdog NMI. This is harmless on its own.

Preconditions under Qubes defaults:

- The watchdog must be on: `nmi_watchdog = NMI_LOCAL_APIC` is set only when `opt_watchdog` is true (xen/arch/x86/setup.c:1956-1957), and `opt_watchdog` is only set by the `watchdog` or `watchdog_timeout=` command-line options (xen/arch/x86/nmi.c:51-90). Its default is false (xen/arch/x86/nmi.c:46). qubes-vmm-xen adds only `smt=off` and the gnttab limits to `GRUB_CMDLINE_XEN_DEFAULT` (xen.spec.in:779, 783 in the lab host clone). No guest, stub domain or driver domain can change the Xen command line.
- With the watchdog off (the default), `do_nmi()` short-circuits at traps.c:1970 and `nmi_watchdog_tick()` never runs.
- The attacker needs a way to make NMIs arrive at a high rate. Guests cannot send host NMIs: vLAPIC NMI IPIs are emulated, and HVM/PVH guests never write the physical ICR. The only candidate in the threat model is a driver domain whose passthrough PCI device causes platform SERR#/IOCHK# NMIs. Whether a device in sys-net or sys-usb can raise those on current chipsets, and at what rate, depends on firmware ("NMI on SERR" settings, AER firmware-first). I could not establish it: unknown. For rate: `pci_serr_error()` disables the SERR line until the NMI continuation re-enables it (traps.c:1880, 1861), and `io_check_error()` re-enables IOCHK after `mdelay(1)` (traps.c:1914-1916), so up to about 1000 IOCHK NMIs a second are possible if the source keeps asserting it.
- XSM plays no part (hardware NMI path).

Decisive observation for a lab test (description only): on a host booted with `watchdog`, count NMIs on CPU0 (`n` debug key prints per-CPU NMI counts) while a passthrough device in a driver domain causes PCI errors. The lead holds if the hypervisor prints "Watchdog timer detects that CPU0 is stuck!" and crashes while CPU0 was still taking timer interrupts (the console keeps printing, or the `n` key works up to the crash). It is refuted if no such device can raise SERR#/IOCHK# NMIs on the test platform.

Duplicate search:

- Newest upstream (lab host `/srv/qubes-lab/repos/xen`, QubesOS/xen dev-qubes, head 119f9b8f47 of 22 Nov 2026): the function has the same order; `git blame` of the stuck test gives 2004-2006 commits by kaf24 and a 2026 style fix (a7a8c5a373). Not fixed later.
- xsa-history.tsv: no XSA touched xen/arch/x86/nmi.c.
- Tracker grep for `nmi_watchdog_tick` and `alert_counter`: only the wave's own chunk and function lists; docs/submissions.md has no entry for nmi.c.
- The pattern comes from old Linux i386 `nmi_watchdog_tick()`, which also ran the stuck test before checking the perf counter.

Other tree: r43 `nmi_watchdog_tick()` (xen/arch/x86/nmi.c:483) is byte-identical to r44.

Variants:

- `xenidx.py similar r44:xen/arch/x86/nmi.c:nmi_watchdog_tick`: the top 8 are all functions of nmi.c (check_nmi_watchdog, setup_apic_nmi_watchdog, setup_p6_watchdog, write_watchdog_counter, setup_p4_watchdog, enable_lapic_nmi_watchdog, watchdog_setup). None of them counts NMIs toward a panic; only nmi_watchdog_tick does.
- `xenidx.py query --tree r44 "NMI handler counts every NMI as a watchdog tick and panics before checking whether the performance counter overflowed"`: the top 8 are again nmi.c functions (wait_for_nmis, nmi_timer_fn and the setup helpers). `wait_for_nmis()` (nmi.c:152-171) also counts all NMIs, but it is `__init` and only marks a CPU as stuck; it never panics.

Optional features the reach depends on:

| Feature | Qubes default | Source | Guest can change it |
|---|---|---|---|
| `watchdog` / `watchdog_timeout=` | off | nmi.c:46 default false; qubes-vmm-xen xen.spec.in:779,783 add only `smt=off` and gnttab options | no |
| `nmi=` (what SERR/IOCHK do) | `dom0` in release builds | traps.c:63-64 (`NDEBUG`) | no |
| PCI passthrough to a driver domain | yes (sys-net, sys-usb) | Qubes default qubes | the driver domain controls the device |
| Platform routing of device errors to NMI | unknown | firmware | no |

Ratings:

- defect: low. The code is wrong in that it counts non-watchdog NMIs toward the timeout, but the only effect is an early watchdog panic, and the watchdog is a debugging aid that exists to panic.
- trigger under Qubes defaults: low. The watchdog is off by default and no domain can turn it on. Even with it on, the attacker needs a passthrough device that the platform turns into NMIs, which is unknown.

## Other observations (not leads)

These are not reachable by a domain of the threat model. They are recorded for the tracker.

1. Missing upstream fix in setup_p6_watchdog() (xen/arch/x86/nmi.c:324). r44 reads `current_cpu_data.cpuid_level >= 0xa`. r44 contains the cpu_data rework 7126b7f806 ("x86/CPU: re-work populating of cpu_data[]"; r44 xen/arch/x86/include/asm/cpufeature.h:88 has its `cpuid_level = 1` placeholder). After that rework, the first call on the AP sees the placeholder and falls back to a 32-bit counter width. Upstream dc5a77c6c4 ("x86/nmi: Fix mis-classification of watchdog NMIs", Andrew Cooper, 13 Aug 2026) switches it to `boot_cpu_data.cpuid_level`. The commit message says this makes a delayed watchdog NMI look like an unknown NMI and "On systems where unknown NMIs are treated as fatal, this results in a spurious crash". This only matters with `watchdog` on, on Intel family 6, and it crashes only with `nmi=fatal` (release builds default to `nmi=dom0`). r43 has the same line but not the rework, so the bug does not apply to r43. Host-only, non-default, already fixed upstream: no public item.
2. Dead code: `reserve_lapic_nmi()` and `release_lapic_nmi()` (nmi.c:250-275) have no callers in r44, so `enable_lapic_nmi_watchdog()` is unreachable as well. Upstream already dropped them (74d16381e0 "x86/nmi: Drop {reserve,release}_lapic_nmi()").
3. `disable_lapic_nmi_watchdog()` is otherwise called only from xen/arch/x86/crash.c:131, which is not built (`obj-$(CONFIG_KEXEC) += crash.o`, xen/arch/x86/Makefile:23, `CONFIG_KEXEC` not set).

## Reachability note in scope.tsv

scope.tsv says "NMI handler; PCI SERR and IOCHK NMIs can come from a passthrough device". The NMI handler and the SERR/IOCHK handling are in xen/arch/x86/traps.c (`do_nmi()` 1941, `pci_serr_error()` 1878, `io_check_error()` 1899), not in this file. nmi.c code runs on an NMI only through `nmi_watchdog_tick()`, and only when the non-default `watchdog` option is on. Under Qubes defaults, every function of this chunk is boot code, a dom0 or console debug path, or watchdog code that stays off, so the file behaves as D0/BOOT. The G class holds only for hosts booted with `watchdog`, through LEAD X44-0149-01.
