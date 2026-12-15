### The problem you're addressing (if any)

Even with SMT off, qubes on Qubes OS 4.3.2 can sense the CPU activity of other qubes. On an Intel Xeon E-2386G with KSM off, two cooperating qubes passed data through the CPU frequency with the default settings. With lazy FPU switching, one qube also saw activity in another qube without its help. No memory contents or keys were read. Qubes OS can address each of the four points below in its Xen setup, as it already does by turning SMT off.

- Lazy FPU switching. Xen 4.19.6 in R4.3 uses it by default on AMD and other non-Intel CPUs, on Intel CPUs outside family 6 and on some Atom and Knights models. With it forced on the Xeon (`spec-ctrl=eager-fpu=0`), a qube told SHA-512 bursts in another qube on the same core from idle time in 20 of 20 windows. Two cooperating qubes passed 64 of 64 bits at 20 bits per second. With eager switching, the default on this Xeon, none of 7,954,615,477 reads showed activity of the other qube, and lazy switching saved no measurable time. Xen 4.22, which qubes-vmm-xen `main` builds for R4.4, has no lazy mode.
- CPU frequency. A [Qubes patch](https://github.com/QubesOS/qubes-vmm-xen/blob/e1daec47e5a6be770870bf7f4b3965efbb8c6b74/1016-cpufreq-enable-HWP-by-default.patch) makes Xen use hardware P-states on Intel CPUs by default. Two cooperating qubes on different cores then passed 63 or 64 of 64 bits at 5 bits per second in 18 runs, 6 of them with Hardware Duty Cycling off (`cpufreq=hwp:hdc=no`). The `performance` preset of `xenpm set-cpufreq-cppc` didn't stop that. A receiver that sleeps between short reads still got 59 to 64 of 64 bits in nine runs. With a fixed level, `xenpm set-cpufreq-cppc desired:35`, it got 25 to 33 bits in eight of nine runs, about what guessing gives, and 42 in one. I didn't measure the power cost or try other levels.
- Lock hardening. `spec-ctrl=lock-harden` turns on the Xen defense against the speculative race conditions of [XSA-453](https://xenbits.xen.org/xsa/advisory-453.html). Qubes OS builds Xen with it but leaves it off. I tested no attack. In a dom0 `sched_yield` loop its cost couldn't be told apart from the difference between two stock boots, except with four threads under the `performance` preset, where it was 2.7 to 2.9% slower. The times of qrexec calls and qube starts didn't change measurably.
- Intel CPUs with E-cores. E-cores have no SMT, so turning SMT off still lets two qubes run at the same time on E-cores that share an L2 cache. Both Xen 4.19.6 and 4.22 read the CPU topology from CPUID leaf 0xB only, not from leaf 0x1F, which can describe groups of cores. I had no such CPU and measured nothing for this point.

The [test record](PROOF_URL) has the tables, the test programs and every log.

### The solution you'd like

Please evaluate which of these Qubes OS should turn on by default and which it should document as an option:

- `spec-ctrl=eager-fpu=1` on the Xen command line of R4.3 (Xen 4.22 rejects the option)
- `spec-ctrl=lock-harden`
- a fixed CPU performance level, such as `xenpm set-cpufreq-cppc desired:35`

For Intel CPUs with E-cores the question is different. Should Qubes OS keep qubes apart on cores that share an L2 cache, for example with CPU pools?

### The value to a user and who that user might be

Users who keep sensitive work in separate qubes would get stronger isolation between those qubes, most of all on AMD CPUs, where R4.3 switches the FPU lazily by default. I measured that signal only on an Intel CPU with lazy switching forced on. Lock hardening and a fixed performance level may cost performance or power, so users who accept that cost would get a documented option. Users of Intel CPUs with E-cores would learn whether turning SMT off is enough there.

### Completion criteria checklist

(This section is for developer use only. Please do not modify it.)

Models used: finding by unknown, verification by Gemini 4 Neon and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, title by Gemini 4 Neon.

Written with AI assistance.
