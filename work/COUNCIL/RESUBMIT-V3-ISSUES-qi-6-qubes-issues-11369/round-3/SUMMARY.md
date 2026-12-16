# Council RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11369, round 3 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 40 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 98 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11369/round-3/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Qubes OS turns off simultaneous multithreading by default so that qubes don't share the threads of one core. The same reasoning applies to other CPU resources that qubes still share." WITH "Qubes OS disables simultaneous multithreading by default to keep qubes off sibling threads. Other shared CPU resources pose the same concern."
- REPLACE "Unless noted, all measurements used one bare-metal Intel Xeon E-2386G with `smt=off`, Qubes OS 4.3.2, Xen 4.19.6 and KSM off." WITH "Unless noted, tests ran on one bare-metal Intel Xeon E-2386G with `smt=off`, Qubes OS 4.3.2, Xen 4.19.6 and KSM off."
- REPLACE "My Xeon switches eagerly by default, so I forced lazy switching with `spec-ctrl=eager-fpu=0`." WITH "My Xeon defaults to eager switching, so I forced lazy switching with `spec-ctrl=eager-fpu=0`."
- REPLACE "I had no AMD machine to test." WITH "No AMD hardware was available."
- REPLACE "Speculation on locks (XSA-453): lock hardening is compiled into Xen but is off by default, and `spec-ctrl=lock-harden` turns it on." WITH "Speculation on locks (XSA-453): Xen builds in lock hardening but defaults it off. `spec-ctrl=lock-harden` enables it."
- REPLACE "The CPU clock across cores (HWP): two cooperating qubes on different cores passed data through clock changes at 5 bit/s." WITH "CPU clock (HWP): two cooperating qubes on different cores passed data through clock changes at 5 bit/s."
- REPLACE "I tried only that one level and didn't measure power use." WITH "I tested one level and didn't measure power use."
- REPLACE "The measurements are in [this comment](https://github.com/QubesOS/qubes-issues/issues/11369#issuecomment-7690500383)." WITH "[Measurements](https://github.com/QubesOS/qubes-issues/issues/11369#issuecomment-7690500383)."
- REPLACE "One way is to add `spec-ctrl=eager-fpu=1` to the built-in command line of qubes-vmm-xen `release4.3`." WITH "For example, add `spec-ctrl=eager-fpu=1` to the built-in command line on qubes-vmm-xen `release4.3`."
- REPLACE "This could use one CPU pool or scheduling unit per cluster, or topology support in Xen. This is based on the source alone." WITH "Options include one CPU pool or scheduling unit per cluster, or topology support in Xen. Source review only."
- REPLACE "I don't propose changing the defaults for lock hardening or the clock channel. Documenting them as opt-in settings is a separate choice." WITH "Keep the lock hardening and clock channel defaults. Whether to document opt-in settings is a separate question."

### Reader

1. This is a request to strengthen CPU isolation between qubes even when SMT is disabled. It proposes eager FPU switching on R4.3 and preventing different qubes from sharing an Intel E-core cluster. It also reports two other concerns but recommends leaving their defaults alone.

2. On systems where Xen switches FPU state lazily, including AMD systems on R4.3, a qube can detect whether the previous qube used AVX registers. It cannot read their contents. On Intel hybrid systems, different qubes can share an L2 cache despite `smt=off`. The latter concern was identified from source review only.

3. Enable eager FPU switching by default on R4.3 and change scheduling on hybrid Intel CPUs to keep each E-core cluster exclusive to one qube at a time. The scheduling implementation is still open.

4. Eager switching eliminated the observed AVX signal without measurable overhead on the tested Xeon. Xen 4.22 already removed lazy switching. Scheduling by cluster would account for the shared L2 cache that the current topology handling misses.

5. I'd ask for measurements on an AMD system that defaults to lazy switching, particularly the performance cost. For the E-core proposal, I'd want confirmation on hybrid hardware, a specific scheduling design and an estimate of how much CPU capacity users would lose. I'd also ask whether these two changes should be tracked separately.

6. I skimmed or would have skipped:

   - “Other shared CPU resources pose the same concern.”
   - “Speculation on locks (XSA-453): Xen builds in lock hardening but defaults it off.”
   - “`spec-ctrl=lock-harden` enables it.”
   - “My cost test was inconclusive.”
   - “They got 63 or 64 of 64 bits in 18 runs with the default HWP request.”
   - “Neither `cpufreq=hwp:hdc=no` nor the HWP `performance` preset closed the channel.”
   - “With a fixed `xenpm set-cpufreq-cppc desired:35`, neither receiver decoded the payload.”
   - “I tested one level and didn't measure power use.”
   - “(This section is for developer use only. Please do not modify it.)”

7. There is no “Testing and verification” section. I'd open “Decisive lines from the re-check” to see what supports the claim of no measurable FPU switching cost. That's the result most relevant to changing the default.
