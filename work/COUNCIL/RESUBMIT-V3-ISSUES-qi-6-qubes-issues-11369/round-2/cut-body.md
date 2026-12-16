### The problem you're addressing (if any)

Qubes OS keeps `smt=off` by default so that qubes don't share the threads of one core. The same reasoning applies to other CPU resources that qubes still share. Qubes OS [documents](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html) that it can't prevent all leaks between qubes.

Unless noted, all measurements used one bare-metal Intel Xeon E-2386G with `smt=off`, Qubes OS 4.3.2, Xen 4.19.6 and KSM off.

1. FPU registers: with lazy FPU switching, a qube can detect AVX register use by the previous qube on the same core, but can't read the register contents. In R4.3, Xen 4.19.6 switches lazily by default on AMD, on Intel CPUs outside family 6 and on some Atom and Knights models.
   My Xeon switches eagerly by default, so I forced lazy switching with `spec-ctrl=eager-fpu=0`. Two cooperating qubes on one core then passed 64 of 64 bits at 20 bit/s, in four runs. An observing qube also told AVX2 or OpenSSL SHA-512 work apart from idle in 20 of 20 windows. With eager switching, none of 7,954,615,477 reads in 18 runs showed AVX state in use. I had no AMD machine to test.
2. L2 cache: on 12th-gen and later Intel hybrid CPUs, E-cores in a cluster share an L2 cache. Xen 4.19.6 and 4.22.0 read CPU topology only from CPUID leaf 0xB, not 0x1F, so `smt=off` doesn't keep two qubes off the same cluster. I had no hybrid CPU to test.
3. Speculation on locks (XSA-453): lock hardening is compiled into Xen but is off by default, and `spec-ctrl=lock-harden` turns it on. Boot-to-boot variation obscured any cost around 1%. Only a four-thread `sched_yield` loop under the HWP `performance` preset showed a clear slowdown (2.7 to 2.9%).
4. The CPU clock across cores (HWP): two cooperating qubes on different cores passed data through clock changes at 5 bit/s. They got 63 or 64 of 64 bits in 18 runs with the default HWP request. Neither `cpufreq=hwp:hdc=no` nor the HWP `performance` preset closed the channel. With a fixed `xenpm set-cpufreq-cppc desired:35`, neither receiver decoded the payload. I tried only that one level and didn't measure power use. Qubes OS documents that it can't prevent such covert channels.

The measurements are in [this comment](https://github.com/QubesOS/qubes-issues/issues/11369#issuecomment-7690500383). The [re-check record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/16daf53b4c9db97dfa199ef2c0cb858d319ee1fb/proofs/QubesOS__qubes-issues__11369-recheck/README.md) has every log, the probe sources and the commands. It supersedes the original figures for the HWP `performance` preset and lock hardening.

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

- Turn on eager FPU switching by default in the R4.3 Xen build. One way is to add `spec-ctrl=eager-fpu=1` to the built-in command line of qubes-vmm-xen `release4.3`. On my Xeon it had no measurable cost. Exclude `main`: Xen 4.22 has no lazy mode and rejects the option.
- On hybrid Intel CPUs, keep qubes from sharing an E-core cluster by default. This could use one CPU pool or scheduling unit per cluster, or topology support in Xen. This is based on the source alone.

I don't propose changing the defaults for lock hardening or the clock channel. Documenting them as opt-in settings is a separate choice.

### The value to a user and who that user might be

Users of AMD systems on R4.3 and of 12th-gen and later Intel hybrid laptops and desktops would get the per-core separation intended by `smt=off`.

### Completion criteria checklist

(This section is for developer use only. Please do not modify it.)

Written with AI assistance: AI models ran the measurements on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
