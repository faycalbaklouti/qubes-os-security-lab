### The problem you're addressing (if any)

Even with SMT off, one qube can detect CPU activity of another on Qubes OS 4.3.2. I measured this between two test qubes on an Intel Xeon E-2386G with Xen 4.19.6-7, SMT off and KSM off. One qube detected activity in the other, and two cooperating qubes exchanged a test message. I didn't read memory contents or keys. Four parts of the Xen setup are involved:

- Eager FPU switching. Xen enables it by default only on Intel family 6 CPUs. With it forced off on the Xeon and both qubes on one core, the observing qube told SHA-512 bursts in the other qube from idle time in 20 of 20 windows. The two qubes also exchanged 64 of 64 bits at 20 bits per second. With it on, the default on this CPU, the same tests detected nothing. Qube start and qrexec call times differed by less than the spread between runs. I had no AMD hardware. In a virtual machine with an emulated AMD family 25 CPU, the Xen boot log shows eager FPU switching off. In one with an emulated Intel family 15 CPU it is off by default too. There, 10,410 of 134,472 reads showed the register use of the other qube, and none of 5,083,001 did with `spec-ctrl=eager-fpu=1`.
- CPU frequency. A [Qubes patch](https://github.com/QubesOS/qubes-vmm-xen/blob/e1daec47e5a6be770870bf7f4b3965efbb8c6b74/1016-cpufreq-enable-HWP-by-default.patch) makes Xen use hardware P-states (HWP) on Intel CPUs by default. On the Xeon, a qube on one core saw its clock rise by 359 MHz while a qube on another core was busy. The two qubes also exchanged 64 of 64 bits at 5 bits per second. With Hardware Duty Cycling turned off (`cpufreq=hwp:hdc=no`), 64 of 64 bits still arrived. With `xenpm set-cpufreq-cppc performance`, 35 of 64 arrived, about what guessing gives. I didn't measure the power cost of that setting.
- Lock hardening (`spec-ctrl=lock-harden`). Xen added it against speculative race conditions ([XSA-453](https://xenbits.xen.org/xsa/advisory-453.html)). Qubes OS builds Xen with it and leaves it off. I tested no attack. With it on, the fastest of five runs of a scheduler hypercall test took 1.2% longer with one thread and 1.4% longer with four. The mean start time of a qube rose from 6.925 to 7.008 s over three starts, and the qrexec call times overlapped.
- Intel CPUs with E-cores. Xen 4.19.6 reads CPUID leaf 0xB and not leaf 0x1F, so it doesn't know which E-cores share an L2 cache. With SMT off it would still run two qubes at the same time on such cores. I had no such CPU. In a virtual machine with two dies of four cores, Xen put all eight cores into one pool and one run queue.

The [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/99b92ef5ef15d435a6ba95a9e36c53d31b7c1a99/proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md) has every measurement, the test programs and the logs. The fold shows the log lines behind the numbers above. The lines that start with `#` are mine.

<details><summary>Log lines: eager FPU switching, CPU frequency, lock hardening, core topology</summary>

```text
{{FOLD}}
```

</details>

### The solution you'd like

Please evaluate which of these Qubes OS should enable by default and which it should document as an option:

- `spec-ctrl=eager-fpu=1` on the Xen command line
- `spec-ctrl=lock-harden`
- a fixed CPU frequency, for example with `xenpm set-cpufreq-cppc performance`

For Intel CPUs with E-cores the question is different. Should Qubes OS keep qubes apart on cores that share an L2 cache, for example with CPU pools, or wait until Xen reads leaf 0x1F?

### The value to a user and who that user might be

Users who keep sensitive work in its own qube would get stronger isolation between qubes. On CPUs outside Intel family 6, AMD CPUs among them, eager FPU switching may prevent the register-use signal. I showed that only on Intel hardware and on an emulated CPU. Lock hardening and a fixed CPU frequency cost performance or power, so users who accept that cost would get a documented option. Users of Intel CPUs with E-cores would learn whether turning SMT off is enough there.

### Completion criteria checklist

(This section is for developer use only. Please do not modify it.)

Models used: finding by a model not recorded, verification by Gemini 4 Neon and Claude Fable 5.2, review by {{CRITICS}}, text by Claude Fable 5.2 and Claude Opus 5.5, title by Claude Fable 5.2.

Written with AI assistance.
