1. The author is withdrawing the PR because successive revisions still missed cases where qmemman needs to correct a qube's memory target. They want to discuss rate-limiting the existing balance check before making another attempt.

2. With the proposed change, a small `maxmem` adjustment can go unapplied, or a qube can remain above its limit after another qube fails to return memory in time. Main corrects both cases on the next update.

3. The PR excludes Xen's free memory from the decision to balance when memory is plentiful. The author is closing it without merging and keeping the rework local.

4. The original motivation for excluding free memory is not stated. The author is withdrawing the change because it introduces regressions and another revision would give the reviewer a moving target.

5. Before reconsidering the change, I'd ask what problem the optimization solves, how often the existing check runs, and whether rate-limiting it would still correct both cases within an acceptable time.

6. “Written with AI assistance (the rework, the reproductions in a test container and this comment by Claude Opus 5.5, reviews by GPT 6.3 Astra, nothing checked by hand).”

7. No. There is no “Testing and verification” section. I'd open the linked proof page if I were taking part in the design discussion, particularly to see how to reproduce the remaining case.
