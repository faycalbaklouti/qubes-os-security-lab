# Council EXP-U57-11369-FABLE-A2-reply, round 2 (reply, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 49 s |
| reader reply.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.md

Cut text: `/srv/lanes/council/EXP-U57-11369-FABLE-A2-reply/round-2/cut-reply.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "You're right, it was hard to follow." WITH "My comment was unclear."
- REPLACE "my runs can't separate my reported lock-hardening cost from differences between boots" WITH "my tests can't distinguish the reported lock-hardening cost from variation between boots"
- REPLACE "In one, load on one core changes another core's clock. I tested this only with two cooperating qubes." WITH "Load on one core changes another core's clock. I tested this only with two cooperating qubes."
- REPLACE "In the other, lazy FPU switching in Xen lets a qube see whether the qube before it on the same core used AVX registers." WITH "Xen's lazy FPU switching lets a qube see whether the previous qube on that core used AVX registers."
- REPLACE "So this issue asks whether Xen can isolate shared CPU resources that pose a side-channel risk." WITH "So this issue asks whether Xen can isolate shared CPU resources that risk leaking data."
- REPLACE "Xen defaults to eager FPU switching on the tested Xeon, so I enabled lazy switching." WITH "On the tested Xeon, I switched Xen from its default eager FPU mode to lazy."
- REPLACE "Two cooperating qubes on one core then passed 64 of 64 bits at 20 bit/s in four runs." WITH "Two cooperating qubes on one core passed all 64 bits at 20 bit/s in four runs."
- REPLACE "Your laptop's E-cores share an L2 cache per cluster, and `smt=off` still lets two qubes run on the same cluster simultaneously." WITH "Your laptop's E-cores share L2 within each cluster. Even with `smt=off`, two qubes can run there simultaneously."
- REPLACE "On those, `smt=off` has nothing to turn off." WITH "There, `smt=off` has no effect."

### Reader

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
