1. The reply corrects two earlier claims and explains how qubes can learn about activity in other qubes through shared CPU resources. It also explains why the author's FPU test doesn't apply to the volunteer's laptop and why there's no laptop test to run yet.

2. One qube's CPU load can affect another core's clock, though the author tested that only with cooperating qubes. On systems using lazy FPU switching, a qube can also tell whether the previous qube on the same core used AVX registers. The latter affects some Qubes R4.3 configurations, including AMD by default, according to the reply. The suggested E-core cache risk is untested.

3. No code change is proposed. The author corrected an earlier comment and reports that eager FPU switching removed the measured signal on the tested Xeon.

4. Eager switching removed the signal without a measurable performance cost on that Xeon. The reply gives no proposed fix for the clock channel.

5. There's nothing to merge here. Before deciding whether to change the R4.3 default, I'd want results from an AMD system where lazy switching is already the default, including the performance cost of switching eagerly. I'd also ask what decision the author wants from Qubes maintainers given that Xen 4.22 has already removed lazy switching.

6. I would have skimmed these sentences:

   > You're right, it was hard to follow.

   > Qubes OS disables SMT by default for the same reason.

   > The [Qubes OS documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html) says it can't prevent all leaks between qubes.

   > At 200 bit/s they passed 60 and 62 of 64 when the sender stayed busy during each 0 bit.

   > Some newer chips have E-cores but no Hyper-Threading : [Lunar Lake](https://en.wikipedia.org/wiki/Lunar_Lake) and [Arrow Lake](https://en.wikipedia.org/wiki/Arrow_Lake_%28microprocessor%29) outside its U series.

   > On those, `smt=off` has nothing to turn off.

   > Written with AI assistance (this reply by Claude Opus 5.5, first measurements by Gemini 4 Neon, re-check and source reading by Claude Opus 5.5, a source check by Claude Fable 5.2, plan by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5).

7. There is no “Testing and verification” section to open. If there were one, I'd open it to see how the author measured the performance cost and distinguished another qube's workload from idle time.
