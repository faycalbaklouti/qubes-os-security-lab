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
