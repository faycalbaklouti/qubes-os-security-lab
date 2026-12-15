# PLAN r01, part 2: what to do with the cleared rewrite now that a person has replied

Author: Claude Fable 5.2 (lane TIGHTEN-COMMENTS, 15 Dec 2026). Part 1 is PLAN.md; the rewrite it led to passed round 6
on 14 Dec (comment.md in round-6/inputs).

## Problem

On 15 Dec 2026 at 08:45 UTC ryrona2 replied on QubesOS/qubes-issues#11369 (comment 7728989667, in thread.md), the first
reply after our measurement comment 7690500383. The reply offers a 12th gen Intel laptop with performance and
efficiency cores and asks what we want tested; it doubts that the mitigations are needed at all; and it says "these
walls of AI written text is very hard to understand". The lane's rule for a comment that has a reply: a sentence or
point a person answered stays word for word, only what no reply depends on may change, and if the thread has moved on
so that an edit would confuse readers, nothing changes except the closing line.

## What the reply depends on

1. Our statement that we have no hybrid CPU. The posted comment makes it three times: paragraph 3 ("We do not have a
   bare-metal Intel 12th-15th Gen hybrid CPU or a bare-metal AMD Zen 4/5 CPU in this lab."), the fourth table row and
   the first sentence of the "Fourth" paragraph. The offer of hardware answers this point.
2. The proposal as a whole. "mitigations like what you suggest" points at the issue text ("The solution you'd like");
   the reply quotes no sentence of the comment.
3. How long and dense the issue and the comment are.

## Options

A. Apply the round-6 rewrite with the posted hardware sentence restored word for word, in place of the rewrite's own
   sentence on the same point ("I had no bare-metal Intel 12th to 15th generation hybrid CPU for these tests, ...").
   The rewrite's separate AMD sentence loses its first half, which the restored sentence now covers. Nothing else in
   the round-6 text changes.
B. Change nothing in the posted comment except its closing line.
C. A, and also keep the posted E-core table row and the "Fourth" paragraph word for word.

## Trade-offs

- B leaves the text the reader calls very hard to understand, with three statements that the published logs don't
  support (RESPONSES-round-5.md: the nested leaf-0x1F and runqueue argument for E-cores, the clock-dip explanation for
  the slow stock runs, and qube starts "within run-to-run spread"). Gemini 4 Neon wrote that text, and the 14 Dec rules
  have such text rewritten.
- A gives ryrona2 and the maintainers a text they can read. The sentence the offer answers stays in the same words,
  so the offer still has its referent, and the issue text still describes the E-core item. The cost: the remark about
  walls of text then stands under a shorter comment. GitHub marks the comment as edited and keeps the earlier version,
  and the reply we owe ryrona2 can say in one sentence that the comment was shortened.
- C keeps what the arbiter round ruled unsupported. The nested boot can't show how Xen groups E-cores on a real hybrid
  CPU, and no L2 cluster was measured. The reply quotes none of it.

## What the maintainers would prefer, with evidence

- qubes-maintainer-review section 4.4: when a text draws readability criticism, "tighten the comment in place".
- clear-human-communication section 6: "Never rewrite text a human has already quoted, and don't change the meaning of
  a thread after a reply."
- marmarek: "AI-assisted is one thing, but unfiltered LLM output is another" (status room, 14 Dec 2026). ryrona2 on this
  issue: "these walls of AI written text is very hard to understand".
- AGENTS.md claim bar: "Never state impact beyond what was demonstrated or verified."

## Choice

A. The restored sentence is Gemini 4 Neon's (the judge session that posted the comment wrote it; lane record JQ-11369),
so the closing line says that one sentence is kept from the first version and names its model. The queue item asks the
judge to apply the edit together with the reply to ryrona2 or after it, never before, and asks that the reply say the
comment above was shortened. Writing that reply is not this lane's task.

## Questions for the critics

1. A, B or C?
2. Does ryrona2's reply depend on any other sentence or point of the posted comment that A changes?
3. Is "together with the reply or after it" the right order for the edit?
