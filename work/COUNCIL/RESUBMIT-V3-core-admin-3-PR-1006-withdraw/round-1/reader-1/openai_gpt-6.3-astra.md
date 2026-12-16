1. The author is withdrawing the qmemman balancing change because it misses memory adjustments that main handles correctly. They propose discussing whether to run the existing check less often instead.

2. With the proposed change, a qube can keep the wrong memory target indefinitely after a small `maxmem` change. Main corrects it on the next update.

3. The PR skips counting Xen's free memory when memory is plentiful. The author is closing it without pushing the reworked commits.

4. Repeated reviews found more cases where skipping the count produced incorrect targets. Rate limiting might preserve the existing balancing decisions while reducing the cost of checking.

5. Nothing needs merging now. Before considering a replacement, I'd ask how long a memory adjustment could be delayed and whether the existing check is expensive enough to justify that delay.

6. I would have skimmed:
   - “I split the commits as you asked but haven't pushed the rework.”
   - “Written with AI assistance (the rework, the reproductions in a test container and this comment by Claude Opus 5.5, reviews by GPT 6.3 Astra, nothing checked by hand).”

7. No. There's no “Testing and verification” section in this comment. I'd open the proof link if I were evaluating the rate-limiting alternative, but the example already explains why the author is withdrawing the PR.
