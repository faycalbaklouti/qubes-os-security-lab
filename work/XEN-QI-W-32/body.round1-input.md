### The problem you're addressing (if any)

Any unprivileged program in a qube can tell whether the qube that ran before it on the same CPU core used AVX registers, on AMD systems with R4.3 defaults. The program learns only that the registers were in use, never their contents. I showed this on a bare-metal AMD Ryzen 7 9700X with stock settings (item 1).

Qubes OS disables simultaneous multithreading by default to keep qubes off sibling threads. Other shared CPU resources pose the same concern. Qubes OS [documents](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html) that it can't prevent all leaks between qubes.

Unless noted, tests ran on one bare-metal Intel Xeon E-2386G with `smt=off`, Qubes OS 4.3.2, Xen 4.19.6 and KSM off.

1. FPU registers: in R4.3, Xen 4.19.6-9 still switches lazily by default on AMD, on Intel CPUs outside family 6 and on some Atom and Knights models.
   I tested an AMD Ryzen 7 9700X (Zen 5) with stock Qubes OS 4.3.2, `xen-hypervisor-4.19.6-9` and KSM off. A receiver qube decoded 64 of 64 bits at 20 bit/s from a sender qube on the same core. An observing qube also told AVX2 or OpenSSL SHA-512 bursts apart from idle in 20 of 20 windows, in PVH and HVM qubes. With `spec-ctrl=eager-fpu=1` on the Xen command line, none of 11,152,328,511 reads in 24 runs showed AVX state in use. I booted the host 3 times with the default and twice with the option.
   My Xeon defaults to eager switching, so I forced lazy switching with `spec-ctrl=eager-fpu=0`. Two cooperating qubes on one core then passed 64 of 64 bits at 20 bit/s, in four runs. An observing qube also told AVX2 or OpenSSL SHA-512 work apart from idle in 20 of 20 windows. With eager switching, none of 7,954,615,477 reads in 18 runs showed AVX state in use.
2. L2 cache: on 12th-gen and later Intel hybrid CPUs, E-cores in a cluster share an L2 cache. Xen 4.19.6 and 4.22.0 read CPU topology only from CPUID leaf 0xB, not 0x1F, so `smt=off` doesn't keep two qubes off the same cluster. I had no hybrid CPU to test.
3. Speculation on locks (XSA-453): Xen builds in lock hardening but defaults it off. `spec-ctrl=lock-harden` enables it. My cost test was inconclusive.
4. CPU clock (HWP): two cooperating qubes on different cores passed data through clock changes at 5 bit/s. They got 63 or 64 of 64 bits in 18 runs with the default HWP request. Neither `cpufreq=hwp:hdc=no` nor the HWP `performance` preset closed the channel. With a fixed `xenpm set-cpufreq-cppc desired:35`, neither receiver decoded the payload. I tested one level and didn't measure power use.

The Intel measurements are in [this comment](https://github.com/QubesOS/qubes-issues/issues/11369#issuecomment-7690500383). The [re-check record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/QubesOS__qubes-issues__11369-recheck/README.md) has every log, the probe sources and the commands. It supersedes the original figures for the HWP `performance` preset and lock hardening. The AMD results are in the [lazy-FPU proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/QubesOS__qubes-issues__11369-amd-zen5-lazy-fpu/README.md) and the [eager-FPU cost proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/QubesOS__qubes-issues__11369-amd-zen5-eager-fpu-cost/README.md). The [advisory](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/advisories/02-outside-threat-model-worth-fixing/77-LOW-xen-r43-lazy-fpu-avx-activity-between-qubes.md) sums up the FPU part.

<details><summary>Decisive lines from the re-check</summary>

Boots b1 and b4 had `spec-ctrl=eager-fpu=0`, s0 and b5 had the stock command line, and b2 had `cpufreq=hwp:verbose,hdc=no`. "dstock", "dperf" and "ddes35" are the default HWP request, `performance` and `desired:35`. Chance is 32 of 64.

```
$ python3 src/decode.py --lines $(ls logs/{b1,b4}-xin-covert-*.meta | sed 's/[.]meta$//') | cut -d' ' -f2,4
b1-xin-covert-50 decoded=64/64
b4-xin-covert-50 decoded=64/64
$ python3 src/decode.py --lines $(ls logs/{s0,b5}-xin-*.meta | sed 's/[.]meta$//') | grep -o 'avx_reads=[0-9]*/[0-9]*' | awk -F'[=/]' '{n++; a+=$2; t+=$3} END {print n, "runs:", a, "of", t, "reads with AVX state in use"}'
18 runs: 0 of 7954615477 reads with AVX state in use
$ python3 src/decode.py --lines $(ls logs/*-d{stock,perf,des35,stock2}-d*.meta | sed 's/[.]meta$//') | cut -d' ' -f2,4
b2-dstock-d2 decoded=64/64
b5-ddes35-d2 decoded=29/64
b5-dperf-d2 decoded=64/64
b5-dstock-d2 decoded=64/64
```

</details>

### The solution you'd like

- Turn on eager FPU switching by default in the R4.3 Xen build. For example, add `spec-ctrl=eager-fpu=1` to the built-in command line on qubes-vmm-xen `release4.3`. That line is still `ept=exec-sp spec-ctrl=unpriv-mmio` at 60777e8. Eager switching had no measurable cost on my Xeon or on the Ryzen. On the Ryzen, no load got slower beyond the spread between boots. Two got faster: the pinned qube-to-qube qrexec ping-pong by 2.6 to 2.8%, and two AVX-512 loops sharing one CPU. Exclude `main`: Xen 4.22, which R4.4 development uses, always switches eagerly since commit 70a6abd2cd and rejects the option.
- On hybrid Intel CPUs, keep qubes from sharing an E-core cluster by default. Options include one CPU pool or scheduling unit per cluster, or topology support in Xen. Source review only.

I don't propose changing the defaults for lock hardening or the clock channel. Whether to document opt-in settings is a separate question.

### The value to a user and who that user might be

Users of AMD systems on R4.3 and of 12th-gen and later Intel hybrid laptops and desktops would get the per-core separation intended by `smt=off`.

### Completion criteria checklist

(This section is for developer use only. Please do not modify it.)

Written with AI assistance: AI models ran the measurements and checked the facts, Claude Opus 5.5 wrote this text and GPT 6.3 Astra reviewed it, none of it by hand.
