Title: Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:mid]

[How to file a helpful issue](https://www.qubes-os.org/doc/issue-tracking/)

### The problem you're addressing (if any)

Qubes OS keeps `smt=off` by default so that qubes don't share the threads of one core. Qubes still share some other CPU resources. This request is about those resources, so that the reasoning behind `smt=off` covers them too. Qubes OS [documents](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html) that it can't prevent all leaks between qubes.

Unless I say otherwise, I measured everything on one bare-metal Intel Xeon E-2386G with `smt=off`, Qubes OS 4.3.2, Xen 4.19.6 and KSM off.

1. **FPU registers.** With lazy FPU switching, a qube can see whether the qube that ran before it on the same core used AVX registers. It can't see what those registers held. In R4.3, Xen 4.19.6 switches lazily by default on AMD, on Intel CPUs outside family 6 and on some Atom and Knights models.
   My Xeon switches eagerly by default, so I forced lazy switching with `spec-ctrl=eager-fpu=0`. Two cooperating qubes on one core then passed 64 of 64 bits at 20 bit/s, in four runs. An observing qube also told AVX2 or OpenSSL SHA-512 work apart from idle in 20 of 20 windows. With eager switching, none of 7,954,615,477 reads in 18 runs showed AVX state in use. I had no AMD machine to test.
2. **The L2 cache of an Intel E-core cluster.** On 12th-gen and later hybrid CPUs, the E-cores in a cluster share an L2 cache. Xen 4.19.6 and 4.22.0 read CPU topology only from CPUID leaf 0xB, not 0x1F, so `smt=off` doesn't keep two qubes off the same cluster. I didn't measure this, because I had no hybrid CPU.
3. **Speculation on locks (XSA-453).** Lock hardening is compiled into Xen but is off by default, and `spec-ctrl=lock-harden` turns it on. My cost test couldn't tell a cost of about 1% apart from differences between boots. The one clear result was a four-thread `sched_yield` loop under the HWP `performance` preset, which ran 2.7 to 2.9% slower.
4. **The CPU clock across cores (HWP).** Two cooperating qubes on different cores passed data through clock changes at 5 bit/s. They got 63 or 64 of 64 bits in 18 runs with the default HWP request. Neither `cpufreq=hwp:hdc=no` nor the HWP `performance` preset closed the channel. With a fixed `xenpm set-cpufreq-cppc desired:35`, neither receiver decoded the payload. I tried only that one level and didn't measure power use. This is a covert channel between cooperating qubes, and the documentation says Qubes OS can't prevent those.

This text replaces my first version, which had three errors. The FPU signal doesn't need `CR4.PKE=0`, because the guest had PKRU enabled in XCR0 in every run. `spec-ctrl=eager-fpu=1` applies only to R4.3. Turning HDC off made no consistent difference, so HDC isn't a coupling between cores.

The measurements are in [this comment](https://github.com/QubesOS/qubes-issues/issues/11369#issuecomment-7690500383). The [re-check record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/16daf53b4c9db97dfa199ef2c0cb858d319ee1fb/proofs/QubesOS__qubes-issues__11369-recheck/README.md) has every log, the probe sources and the commands. It replaces the first record's figures for the HWP `performance` preset and for lock hardening.

<details><summary>Decisive lines from the re-check (selected lines)</summary>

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

- **R4.3:** Turn on eager FPU switching by default in the R4.3 Xen build. One way is to add `spec-ctrl=eager-fpu=1` to the built-in command line of qubes-vmm-xen `release4.3`. On my Xeon it had no measurable cost. This change isn't for `main`, because Xen 4.22 has no lazy mode and rejects the option.
- **Hybrid Intel CPUs:** By default, keep qubes from sharing an E-core cluster. This could use one CPU pool or scheduling unit per cluster, or topology support in Xen. I based this on reading the source, not on a measurement.

I don't propose changing the defaults for lock hardening or the clock channel. Documenting them as opt-in settings is a separate choice.

### The value to a user, and who that user might be

Users of AMD systems on R4.3, which switch FPU state lazily by default, would get the per-core separation that `smt=off` is meant to give. Users of Intel 12th-gen and later hybrid laptops and desktops would get it too.

### Completion criteria checklist

(This section is for developer use only. Please do not modify it.)

Written with AI assistance: AI models wrote the probes, ran the measurements on Qubes OS 4.3.2 on bare metal, read the Xen source and wrote this text, with nothing checked by hand.
