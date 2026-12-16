# Council EXP-U57-11369-FABLE-A2-reply, round 1 (reply, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 37 s |
| reader reply.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.md

Cut text: `/srv/lanes/council/EXP-U57-11369-FABLE-A2-reply/round-1/cut-reply.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Thanks for the offer, but I have no test for your laptop yet." WITH "Thanks for offering. I have no test for your laptop yet."
- REPLACE "You're right that the text was hard to follow." WITH "You're right, it was hard to follow."
- REPLACE "the lock-hardening cost I gave" WITH "my reported lock-hardening cost"
- REPLACE "In one, the load on one core changes the clock of another core." WITH "In one, load on one core changes another core's clock."
- REPLACE "I tested that only between two cooperating qubes." WITH "I tested this only with two cooperating qubes."
- REPLACE "So this issue asks whether Xen can wall off CPU resources that qubes share when they're risky for side channels." WITH "So this issue asks whether Xen can isolate shared CPU resources that pose a side-channel risk."
- REPLACE "says Qubes OS can't prevent all leaks between qubes." WITH "says it can't prevent all leaks between qubes."
- REPLACE "Xen switches FPU state eagerly by default on the Xeon I tested, so I turned lazy switching on for the test." WITH "Xen defaults to eager FPU switching on the tested Xeon, so I enabled lazy switching."
- REPLACE "A qube could also tell when another qube on that core was running AVX2 or OpenSSL SHA-512 work and when it was idle." WITH "A qube could also distinguish AVX2 or OpenSSL SHA-512 work from idle time in another qube on that core."
- REPLACE "The E-cores in your laptop share an L2 cache within each cluster, and `smt=off` doesn't keep two qubes off one cluster at the same time." WITH "Your laptop's E-cores share an L2 cache per cluster, and `smt=off` still lets two qubes run on the same cluster simultaneously."
- REPLACE "So that shared cache is probably another risk area." WITH "That cache is probably another risk."
- DELETE "at all"

### Reader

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
