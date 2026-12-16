# Facts: QubesOS/qubes-issues#11369 (in-place edit of our open feature request)

Template: Feature request (Markdown template), its four headings exactly; the last heading and its line stay word for word:
```
### Completion criteria checklist

(This section is for developer use only. Please do not modify it.)
```
Title stays: Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:mid]
Kind: `feat` (a request to change defaults for extra isolation). Maintainers put the `security` label on it. No security-grounds paragraph, no severity words.
The user's framing (15 Dec): Qubes OS keeps `smt=off` by default so qubes don't share a core's threads; this request is about other CPU resources that qubes still share, to complete that rationale. Qubes OS documents that it can't prevent all leaks between qubes: https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html

## What qubes still share with `smt=off` (all measured on one bare-metal Intel Xeon E-2386G, `smt=off`, Qubes OS 4.3.2, Xen 4.19.6, KSM off, unless said otherwise)
1. FPU registers, with lazy FPU switching. R4.3 runs Xen 4.19.6, which uses lazy switching by default on AMD, on Intel CPUs outside family 6 and on some Atom and Knights models (from the source). With lazy switching, a qube can see whether the qube that ran before it on the same core used AVX registers, not what they held. The test CPU uses eager switching by default, so it was forced off with `spec-ctrl=eager-fpu=0`. Then two cooperating qubes on one core passed 64 of 64 bits at 20 bit/s in four runs, and an observing qube told AVX2 or OpenSSL SHA-512 work from idle in 20 of 20 windows. With eager switching on, none of 7,954,615,477 reads in 18 runs showed AVX state in use, and turning it off saved no measurable time. AMD was not measured (no AMD machine). Xen 4.22, which qubes-vmm-xen `main` builds, has no lazy mode and rejects `spec-ctrl=eager-fpu=1`.
2. The L2 cache of an Intel E-core cluster (12th-gen and later hybrid CPUs). E-cores in a cluster share an L2 cache. Xen 4.19.6 and 4.22.0 read CPU topology only from CPUID leaf 0xB, not 0x1F, so `smt=off` doesn't keep two qubes off the same cluster. Not measured: no hybrid CPU was available.
3. Speculation on locks (XSA-453): lock hardening is compiled in but off by default (`spec-ctrl=lock-harden` turns it on). The cost test was inconclusive: it couldn't separate a cost of about 1% from differences between boots, except a four-thread `sched_yield` loop under the HWP `performance` preset, which was 2.7 to 2.9% slower.
4. The CPU clock across cores (HWP). Two cooperating qubes on different cores passed data through clock changes at 5 bit/s (63 or 64 of 64 bits in 18 runs with the default HWP request). `cpufreq=hwp:hdc=no` made no consistent difference, and the HWP `performance` preset didn't close it either (59 to 64 of 64). With a fixed `xenpm set-cpufreq-cppc desired:35`, neither receiver decoded the payload; only that one level was tried and power use was not measured. This is a covert channel between cooperating qubes, which the Qubes OS documentation says it can't prevent.

## What is requested (only these two)
- R4.3: turn on eager FPU switching by default in the R4.3 Xen build (`spec-ctrl=eager-fpu=1`, for example in the built-in command line of qubes-vmm-xen `release4.3`). Not for `main`: Xen 4.22 has no lazy mode and rejects the option. Cost on the tested Xeon: none measurable.
- Hybrid Intel CPUs: keep qubes from sharing an E-core cluster by default, for example with one CPU pool or scheduling unit per cluster, or topology support in Xen. Not measured; from the source.
- Lock hardening and the clock channel: no default change proposed. Documenting them as opt-in settings is a separate choice.

## Value to a user
- Users of AMD systems on R4.3 (lazy FPU by default there) and of Intel 12th-gen and later hybrid laptops and desktops get the same per-core separation that `smt=off` is meant to give.

## Corrections to the first version (say once, plainly)
- The first version said the FPU signal needs `CR4.PKE=0`; it doesn't (the guest had PKRU enabled in XCR0 in every run).
- It proposed `spec-ctrl=eager-fpu=1` without a release; it applies only to R4.3.
- It listed HDC as a coupling of cores; turning HDC off made no consistent difference.

## Links
- Measurement comment on this issue: https://github.com/QubesOS/qubes-issues/issues/11369#issuecomment-7690500383
- Re-check record with every log, the probe sources and the commands: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/16daf53b4c9db97dfa199ef2c0cb858d319ee1fb/proofs/QubesOS__qubes-issues__11369-recheck/README.md (it replaces the first record's HWP `performance` and lock-hardening figures).

## Fold (one, short, plain summary such as "Decisive lines from the re-check"), verbatim selected output lines from the comment's folds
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
Explain in one line above it: boots b1 and b4 had `spec-ctrl=eager-fpu=0`, s0 and b5 the stock command line, b2 `cpufreq=hwp:verbose,hdc=no`; "dstock", "dperf" and "ddes35" are the default HWP request, `performance` and `desired:35`; chance is 32 of 64. Mark the fold as selected lines.

## Notes for the writer
- Plain words first in each item; code names only where a reader must type or find them.
- A community user found the first text hard to read; keep each item to two or three short sentences.
- Don't mention or answer anyone; a reply to the comment is handled separately.
- Last line, exactly: Written with AI assistance: AI models wrote the probes, ran the measurements on Qubes OS 4.3.2 on bare metal, read the Xen source and wrote this text, with nothing checked by hand.
