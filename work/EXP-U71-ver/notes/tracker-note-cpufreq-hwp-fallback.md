# Xen in Qubes OS: no CPU frequency driver on Intel CPUs without HWP, and on AMD in R4.4 [bug:mid]

Qubes OS R4.3 leaves Intel CPUs without HWP (Haswell and older) with no Xen CPU frequency driver. Qubes OS R4.4
development builds do the same on AMD CPUs. Xen then never changes P-states, and `xenpm get-cpufreq-para` fails.

The likely cause is Qubes' patch `1016-cpufreq-enable-HWP-by-default.patch`. It changes Xen's default driver list to
`{ CPUFREQ_hwp, CPUFREQ_xen }` but leaves `cpufreq_xen_cnt = 1`, so Xen tries only the first entry. Where HWP isn't
available, the HWP driver fails to register, and Xen never reaches the ACPI P-state driver that the documentation names
as the fallback. On Xen 4.22 the AMD path loops over the same list, and the AMD switch has no HWP
case, so R4.4 development builds register no driver on AMD either. On Xen 4.19, the AMD path always registers its
driver, so R4.3 on AMD is fine.

A user report matches this: [QubesOS/qubes-issues#10350](https://github.com/QubesOS/qubes-issues/issues/10350), "Intel
Ivy Bridge CPU P-state frequency regression between 4.2 and 4.3". It is open, labelled as a regression in 4.3, and
nobody in the thread has named a cause yet. Users there report `xenpm get-cpufreq-para` failing and turbo not working on
Ivy Bridge under R4.3. R4.2 used Xen 4.17, which doesn't have this patch. One user wrote that `cpufreq=xen` didn't help
either. That doesn't fit this cause alone, because `cpufreq=xen` resets the list to the ACPI driver, so a second problem
or a setup mistake can't be ruled out.

Evidence: source reading only, of the patch in both qubes-vmm-xen branches (`main` at 9b0525df4bcc) and of the driver
set-up code in Xen 4.19.6 and 4.22. Not booted on a CPU without HWP or on AMD.

A fix would set `cpufreq_xen_cnt = 2` in the patch, so the ACPI driver stays the fallback.

Not sent upstream: non-security findings get a tracker note only (user decision, 14 Dec), even when a user reported them.

Written with AI assistance: Gemini 4 Neon found the R4.4 case, Claude Opus 5.5 checked it and wrote this note, and no person checked the results by hand.
