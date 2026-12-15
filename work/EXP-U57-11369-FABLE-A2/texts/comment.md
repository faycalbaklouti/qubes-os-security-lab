Two cooperating qubes on separate cores can still pass data through CPU clock changes with `cpufreq=hwp:hdc=no` and with the HWP `performance` preset, on an Intel Xeon E-2386G.

Bits right out of 64 at 5 bit/s:

| HWP request (`xenpm set-cpufreq-cppc`) | Receiver that sleeps between short reads | Receiver that keeps its core busy through 150 ms windows |
|---|---|---|
| default (EPP 128) | 63 or 64 in 18 runs | 59 to 64 in 4 runs |
| `performance` | 59 to 64 in 9 runs | 34 in 2 runs |
| `desired:35` | 25 to 33 in 8 runs, 42 in 1 | 28 and 29 |

Each row pools the stock boots (two for the sleeping receiver, one for the busy one) and one boot with `cpufreq=hwp:hdc=no`, which made no consistent difference. Only a fixed `desired:35` kept both receivers from decoding the payload (chance is 32 of 64). I tried no other fixed level and didn't measure power use. The [Qubes OS documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html) says Qubes OS can't prevent cooperative covert channels like this one. I didn't test whether a qube can tell from its own clock when another, non-cooperating qube is busy.

All runs used one bare-metal Xeon E-2386G with `smt=off`, on Qubes OS 4.3.2 with `xen-hypervisor-4.19.6-7.fc41` and KSM off in dom0. The cross-qube tests ran between two throwaway PVH qubes, and the probes read no memory contents or keys.

With lazy FPU switching, a qube can see when another qube on the same physical core uses AVX registers, though not what they hold. Xen switches eagerly by default on this CPU, so I turned that off with `spec-ctrl=eager-fpu=0`. An observing qube then classified all 20 windows of each run correctly as busy or idle, for AVX2 loops and for OpenSSL SHA-512. Two cooperating qubes passed 64 of 64 bits at 20 bit/s in four runs. At 200 bit/s, 60 and 62 of 64 bits got through with a sender that stays busy for a 0 bit, and 38 and 18 with one that sleeps. PKRU state didn't stop the signal: the observing qube had it enabled in its XCR0 in all 18 runs with lazy switching. With eager switching on, no read showed AVX state in use, out of 7.95 billion in 18 runs. Turning eager switching off saved no measurable time.

Going by the source, Xen 4.19.6 in R4.3 switches lazily by default on AMD, on Intel CPUs outside family 6 and on some Atom and Knights models. I had no AMD machine to measure that case. The qubes-vmm-xen `main` branch builds Xen 4.22, which has no lazy mode and rejects `spec-ctrl=eager-fpu=1`.

I measured lock hardening (`spec-ctrl=lock-harden`) for cost only, comparing the fastest of seven hypercall-loop runs per boot. With the default HWP request, a one-thread dom0 `sched_yield` loop took 1.2% longer with lock hardening than on a fresh stock boot. But a second stock boot was as slow, after 21 hours of uptime with an idle qube from another test. So these runs can't separate a cost of that size from differences between boots. With four threads and the default HWP request, the fastest lock-hardened run fell between the two stock boots. Under the `performance` preset, it took 2.7 to 2.9% longer than both. But without lock hardening, the boot with `spec-ctrl=eager-fpu=0` was also 1.7 to 1.9% slower than both in that test. I saw no consistent change in qrexec calls or qube start times.

I had no Intel hybrid CPU for the E-core item. The [measurement record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/16daf53b4c9db97dfa199ef2c0cb858d319ee1fb/proofs/QubesOS__qubes-issues__11369-recheck/README.md) has every log, the probe sources and the commands.

<details><summary>Frequency runs: bits right per run, sender on pCPU 2, receiver on pCPU 8</summary>

The `-d` runs used the receiver that sleeps between short reads. The `-f` runs used the one that keeps its core busy through 150 ms windows. Boots `s0` and `b5` had the stock Xen command line. Boot `b2` had `cpufreq=hwp:verbose,hdc=no`. In the run names, `stock`, `perf`, `des35` and `stock2` are the default request, `performance`, `desired:35` and the default again.

```text
$ python3 src/decode.py --lines $(ls logs/*-d{stock,perf,des35,stock2}-d*.meta | sed 's/[.]meta$//') | cut -d' ' -f2,4
b2-ddes35-d2 decoded=26/64
b2-ddes35-d9a decoded=42/64
b2-ddes35-d9b decoded=28/64
b2-dperf-d2 decoded=64/64
b2-dperf-d9a decoded=64/64
b2-dperf-d9b decoded=64/64
b2-dstock-d2 decoded=64/64
b2-dstock-d9a decoded=64/64
b2-dstock-d9b decoded=64/64
b2-dstock2-d2 decoded=64/64
b2-dstock2-d9a decoded=64/64
b2-dstock2-d9b decoded=63/64
b5-ddes35-d2 decoded=29/64
b5-ddes35-d9a decoded=25/64
b5-ddes35-d9b decoded=33/64
b5-dperf-d2 decoded=64/64
b5-dperf-d9a decoded=64/64
b5-dperf-d9b decoded=64/64
b5-dstock-d2 decoded=64/64
b5-dstock-d9a decoded=64/64
b5-dstock-d9b decoded=64/64
b5-dstock2-d2 decoded=64/64
b5-dstock2-d9a decoded=63/64
b5-dstock2-d9b decoded=64/64
s0-ddes35-d2 decoded=30/64
s0-ddes35-d9a decoded=29/64
s0-ddes35-d9b decoded=32/64
s0-dperf-d2 decoded=64/64
s0-dperf-d9a decoded=64/64
s0-dperf-d9b decoded=59/64
s0-dstock-d2 decoded=64/64
s0-dstock-d9a decoded=64/64
s0-dstock-d9b decoded=64/64
s0-dstock2-d2 decoded=64/64
s0-dstock2-d9a decoded=64/64
s0-dstock2-d9b decoded=63/64
$ grep -H -o 'payload_correct=[0-9]*/64' logs/*-f{stock,perf,des35,stock2}.rx
logs/b2-fstock.rx:payload_correct=64/64
logs/s0-fstock.rx:payload_correct=63/64
logs/b2-fperf.rx:payload_correct=34/64
logs/s0-fperf.rx:payload_correct=34/64
logs/b2-fdes35.rx:payload_correct=29/64
logs/s0-fdes35.rx:payload_correct=28/64
logs/b2-fstock2.rx:payload_correct=59/64
logs/s0-fstock2.rx:payload_correct=62/64
```

</details>

<details><summary>Lazy FPU runs: both qubes on one core</summary>

Boots `s0` and `b5` had the stock command line, with eager FPU on. Boots `b1` and `b4` had `spec-ctrl=eager-fpu=0`. A passive run has 20 windows of 200 ms, half of them with AVX2 or SHA-512 work in the other qube. In the covert run names, 50, 20, 10 and 5 are the slot length in ms (20, 50, 100 and 200 bit/s), and `-int` marks a sender that stays busy for a 0 bit. The third command sums every run on the two stock boots.

```text
$ python3 src/decode.py --lines $(ls logs/{b1,b4}-xin-passive-*.meta | sed 's/[.]meta$//') | cut -d' ' -f2,4-
b1-xin-passive-avx2 decoded=20/20 avx_reads=90286183/565965011 false_positives=0
b1-xin-passive-sha512 decoded=20/20 avx_reads=88519063/566372768 false_positives=0
b4-xin-passive-avx2 decoded=20/20 avx_reads=91252676/566558039 false_positives=0
b4-xin-passive-sha512 decoded=20/20 avx_reads=87679965/566320728 false_positives=0
$ python3 src/decode.py --lines $(ls logs/{b1,b4}-xin-covert-*.meta | sed 's/[.]meta$//') | cut -d' ' -f2,4
b1-xin-covert-10 decoded=24/64
b1-xin-covert-20 decoded=61/64
b1-xin-covert-5 decoded=38/64
b1-xin-covert-50-int decoded=64/64
b1-xin-covert-50 decoded=64/64
b4-xin-covert-10-int decoded=64/64
b4-xin-covert-10 decoded=55/64
b4-xin-covert-20-int decoded=64/64
b4-xin-covert-20 decoded=60/64
b4-xin-covert-5-int-b decoded=62/64
b4-xin-covert-5-int decoded=60/64
b4-xin-covert-5 decoded=18/64
b4-xin-covert-50-int decoded=64/64
b4-xin-covert-50 decoded=64/64
$ python3 src/decode.py --lines $(ls logs/{s0,b5}-xin-*.meta | sed 's/[.]meta$//') | grep -o 'avx_reads=[0-9]*/[0-9]*' | awk -F'[=/]' '{n++; a+=$2; t+=$3} END {print n, "runs:", a, "of", t, "reads with AVX state in use"}'
18 runs: 0 of 7954615477 reads with AVX state in use
$ grep -H -o 'Support for HVM VMs: .*' logs/{s0,b1,b4,b5}-xin-covert-50.meta
logs/s0-xin-covert-50.meta:Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU BHB-entry
logs/b1-xin-covert-50.meta:Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB BHB-entry
logs/b4-xin-covert-50.meta:Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB BHB-entry
logs/b5-xin-covert-50.meta:Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU BHB-entry
$ grep -h -o 'xcr0=0x[0-9a-f]*' logs/{b1,b4}-xin-*.rx | sort | uniq -c
     18 xcr0=0x2e7
```

</details>

<details><summary>Cost runs: fastest, median and slowest of 7 hypercall loops, 90 qrexec calls and 3 qube starts</summary>

Boot `b3` had `spec-ctrl=lock-harden`, `b1` had `spec-ctrl=eager-fpu=0`, and `s0` and `b5` had the stock command line. `hwpstock` is the default HWP request and `hwpperf` the `performance` preset. `dom0_uptime` is in seconds. A `SHARE` line counts the AVX2 blocks that two qubes on one core finished in 10 s.

```text
$ python3 src/cost_summary.py logs/{s0,b5,b3,b1}-cost-hwp{stock,perf}.overhead | grep -E "^==|yield|qrexec 'true'|qube start"
== s0-cost-hwpstock.overhead
  hcall yield_1t   ns/call: min 2514.9 / median 2520.2 / max 2734.5 ns (mean 2564.6, sd 83.8, n=7)
  hcall yield_4t   ns/call: min 618.6 / median 619.6 / max 619.8 ns (mean 619.4, sd 0.5, n=7)
  qrexec 'true' ms: min 137.0 / median 159.4 / max 323.0 ms (mean 162.9, sd 20.7, n=90)
  qube start ms: min 7055.0 / median 7089.0 / max 7192.0 ms (mean 7112.0, sd 71.3, n=3)
== s0-cost-hwpperf.overhead
  hcall yield_1t   ns/call: min 2511.1 / median 2513.8 / max 2518.8 ns (mean 2514.4, sd 2.5, n=7)
  hcall yield_4t   ns/call: min 615.0 / median 616.2 / max 617.4 ns (mean 616.3, sd 0.9, n=7)
  qrexec 'true' ms: min 132.0 / median 140.6 / max 303.3 ms (mean 142.1, sd 17.4, n=90)
  qube start ms: min 6655.0 / median 6707.0 / max 6760.0 ms (mean 6707.3, sd 52.5, n=3)
== b5-cost-hwpstock.overhead
  hcall yield_1t   ns/call: min 2485.1 / median 2494.8 / max 2502.5 ns (mean 2494.8, sd 5.6, n=7)
  hcall yield_4t   ns/call: min 627.7 / median 629.0 / max 629.3 ns (mean 628.8, sd 0.6, n=7)
  qrexec 'true' ms: min 132.2 / median 161.7 / max 381.0 ms (mean 194.3, sd 61.4, n=90)
  qube start ms: min 6898.0 / median 6982.0 / max 7251.0 ms (mean 7043.7, sd 184.4, n=3)
== b5-cost-hwpperf.overhead
  hcall yield_1t   ns/call: min 2475.4 / median 2495.6 / max 2511.1 ns (mean 2495.2, sd 11.3, n=7)
  hcall yield_4t   ns/call: min 613.9 / median 616.4 / max 617.5 ns (mean 616.0, sd 1.2, n=7)
  qrexec 'true' ms: min 127.1 / median 136.6 / max 299.7 ms (mean 137.9, sd 17.5, n=90)
  qube start ms: min 6407.0 / median 6452.0 / max 6498.0 ms (mean 6452.3, sd 45.5, n=3)
== b3-cost-hwpstock.overhead
  hcall yield_1t   ns/call: min 2515.9 / median 2522.7 / max 2525.1 ns (mean 2522.3, sd 3.0, n=7)
  hcall yield_4t   ns/call: min 627.5 / median 629.0 / max 634.6 ns (mean 629.5, sd 2.4, n=7)
  qrexec 'true' ms: min 135.3 / median 163.3 / max 384.9 ms (mean 186.0, sd 52.7, n=90)
  qube start ms: min 6878.0 / median 7063.0 / max 7173.0 ms (mean 7038.0, sd 149.1, n=3)
== b3-cost-hwpperf.overhead
  hcall yield_1t   ns/call: min 2510.3 / median 2521.4 / max 2527.7 ns (mean 2521.6, sd 5.8, n=7)
  hcall yield_4t   ns/call: min 631.4 / median 633.7 / max 636.2 ns (mean 633.7, sd 1.6, n=7)
  qrexec 'true' ms: min 130.3 / median 138.8 / max 306.7 ms (mean 140.4, sd 18.0, n=90)
  qube start ms: min 6504.0 / median 6582.0 / max 6627.0 ms (mean 6571.0, sd 62.2, n=3)
== b1-cost-hwpstock.overhead
  hcall yield_1t   ns/call: min 2493.4 / median 2496.3 / max 2501.4 ns (mean 2496.4, sd 2.8, n=7)
  hcall yield_4t   ns/call: min 624.0 / median 625.2 / max 625.9 ns (mean 625.1, sd 0.7, n=7)
  qrexec 'true' ms: min 133.7 / median 163.9 / max 353.7 ms (mean 186.0, sd 52.5, n=90)
  qube start ms: min 7011.0 / median 7859.0 / max 8147.0 ms (mean 7672.3, sd 590.6, n=3)
== b1-cost-hwpperf.overhead
  hcall yield_1t   ns/call: min 2488.5 / median 2515.4 / max 2524.8 ns (mean 2511.8, sd 12.0, n=7)
  hcall yield_4t   ns/call: min 625.5 / median 626.4 / max 638.3 ns (mean 629.9, sd 5.3, n=7)
  qrexec 'true' ms: min 128.4 / median 137.6 / max 301.3 ms (mean 139.2, sd 17.6, n=90)
  qube start ms: min 6474.0 / median 6524.0 / max 6633.0 ms (mean 6543.7, sd 81.3, n=3)
$ grep -H -o -E 'Other: .*|dom0_uptime=[0-9.]*' logs/{s0,b5,b3,b1}-cost-hwpstock.meta
logs/s0-cost-hwpstock.meta:dom0_uptime=78682.48
logs/s0-cost-hwpstock.meta:Other: IBPB-ctxt VERW BRANCH_HARDEN
logs/b5-cost-hwpstock.meta:dom0_uptime=304.61
logs/b5-cost-hwpstock.meta:Other: IBPB-ctxt VERW BRANCH_HARDEN
logs/b3-cost-hwpstock.meta:dom0_uptime=88.79
logs/b3-cost-hwpstock.meta:Other: IBPB-ctxt VERW BRANCH_HARDEN LOCK_HARDEN
logs/b1-cost-hwpstock.meta:dom0_uptime=156.11
logs/b1-cost-hwpstock.meta:Other: IBPB-ctxt VERW BRANCH_HARDEN
$ grep -H 'SHARE' logs/{s0,b5,b1}-share.share
logs/s0-share.share:SHARE trial=1 a=blocks=20848293 b=blocks=21379325
logs/s0-share.share:SHARE trial=2 a=blocks=20828865 b=blocks=20827968
logs/s0-share.share:SHARE trial=3 a=blocks=20826455 b=blocks=20821573
logs/b5-share.share:SHARE trial=1 a=blocks=20869460 b=blocks=21555493
logs/b5-share.share:SHARE trial=2 a=blocks=20841537 b=blocks=20842102
logs/b5-share.share:SHARE trial=3 a=blocks=20844018 b=blocks=20833851
logs/b1-share.share:SHARE trial=1 a=blocks=20412921 b=blocks=21237588
logs/b1-share.share:SHARE trial=2 a=blocks=20808771 b=blocks=20810228
logs/b1-share.share:SHARE trial=3 a=blocks=20864321 b=blocks=20799465
```

</details>

Written with AI assistance (re-check, source reading and this text by Claude Opus 5.5, first measurements and their number check by Gemini 4 Neon, plan by Claude Fable 5.2 and Claude Opus 5.5, a source check by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5).
