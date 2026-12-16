1. This reply corrects earlier claims about CPU isolation and explains two ways information can pass between qubes. It also explains why the reported FPU results don't directly apply to the reader's laptop.

2. One qube's workload can affect another core's clock. On systems where Xen uses lazy FPU switching, a qube can also detect whether another qube previously used AVX registers on the same core. The reply identifies AMD and some other CPUs running Qubes R4.3 as affected by default. The shared E-core cache risk remains untested.

3. No code change is proposed. The author corrected an earlier comment and reports that switching Xen to eager FPU mode removed the observed FPU signal on the tested Xeon.

4. Eager switching removed the measured signal without a measurable performance penalty on that Xeon. The broader rationale is that Xen could isolate shared CPU resources for the same reason Qubes disables SMT by default.

5. There's nothing to merge yet. I'd ask whether the author wants eager FPU switching enabled by default on R4.3, and whether the result and performance measurements hold on an AMD system that uses lazy switching by default.

6. I would have skimmed or skipped these sentences:

   - “My comment was unclear.”
   - “Qubes OS disables SMT by default for the same reason.”
   - “The Qubes OS documentation says Qubes OS can't prevent all leaks between qubes.”
   - “At 200 bit/s they passed 60 and 62 of 64 when the sender stayed busy during each 0 bit.”
   - “Some newer chips have E-cores but no Hyper-Threading: Lunar Lake and Arrow Lake outside its U series.”
   - “There, `smt=off` has no effect.”
   - “Written with AI assistance (this reply by Claude Opus 5.5, first measurements by Gemini 4 Neon, re-check and source reading by Claude Opus 5.5, a source check by Claude Fable 5.2, plan by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5).”

7. There is no “Testing and verification” section in the rendered reply. I'd open one to check how the author measured the performance cost and distinguished the observed signal from ordinary workload variation.
