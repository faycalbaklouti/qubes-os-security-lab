# EXP-U71-N01 (tracker-only): Qubes patch `1016` / `dev-qubes` `2abeb82367` breaks `cpufreq=xen` fallback on AMD and non-HWP Intel CPUs

Internal lane note (non-security, tracker-only per 14 Dec rule stopping non-security submissions; written by Gemini 4 Neon, requires Claude rewrite if published as a tracker doc).

## What breaks

In `QubesOS/qubes-vmm-xen` `main` (`9b0525df4bcc`, `1016-cpufreq-enable-HWP-by-default.patch`) and `QubesOS/xen` `dev-qubes` (`2abeb82367`, "cpufreq: enable HWP by default"), the patch updates the default driver preference array in `xen/drivers/cpufreq/cpufreq.c:68-69` to two entries while leaving the entry count at `1`:

```c
enum cpufreq_xen_opt __initdata cpufreq_xen_opts[3] = { CPUFREQ_hwp,
                                                        CPUFREQ_xen };
unsigned int __initdata cpufreq_xen_cnt = 1;
```

In `xen/arch/x86/acpi/cpufreq/cpufreq.c:139` (Intel) and `cpufreq.c:169` (AMD/Hygon), `cpufreq_driver_init()` loops `for ( i = 0; i < cpufreq_xen_cnt; i++ )` over `cpufreq_xen_opts[i]`. Because `cpufreq_xen_cnt` is still `1`, the loop checks only `cpufreq_xen_opts[0]` (`CPUFREQ_hwp`) and never reaches `cpufreq_xen_opts[1]` (`CPUFREQ_xen`).

On AMD hosts (where `CPUFREQ_hwp` is not handled in the `X86_VENDOR_AMD` switch) and on Intel hosts without HWP, Xen returns `-ENOENT` and registers no CPU frequency scaling driver unless the user explicitly passes `cpufreq=xen` on the Xen command line.

## Fix, in words

Set `cpufreq_xen_cnt = 2;` (or `ARRAY_SIZE` / explicit count matching the two initialisers) in `1016-cpufreq-enable-HWP-by-default.patch` and `dev-qubes` `2abeb82367`.

## Scope and classification

- Non-security functional/power-management bug (`bug:low`), dom0/boot-only, not reachable from guests.
- Affects `qubes-vmm-xen` `main` (R4.4 development builds, Xen 4.22) and `QubesOS/xen` `dev-qubes`. (Does not affect upstream Xen 4.22, which defaults to `{ [0] = CPUFREQ_xen }` with `cpufreq_xen_cnt = 1`.)
- Evidence tier: source reading of `1016-cpufreq-enable-HWP-by-default.patch`, `dev-qubes` `2abeb82367`, `xen/drivers/cpufreq/cpufreq.c:68-84`, and `xen/arch/x86/acpi/cpufreq/cpufreq.c:134-185`.
