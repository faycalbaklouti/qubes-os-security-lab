# Round 5 responses (shape), EXP-U35-F07

RESULT: clean (3 valid critiques, 0 blocking points; gemini-4-neon, gemini-4-carbon and claude-fable-5-2 all say "ship").

Reviewed and shipping tree: 798e8e38ebae66c3985c215412445c2cccc4ee20 (commit 3e917e432994e574d2e19345cb61130eae45f021
on virglrenderer main 8b5ac358b3cb84253f0b853c5dcf22c1633a5af2), recorded in TREE.txt in this folder. The code was
written by anthropic/claude-opus-5-5, so the shape verdicts that count come from other families. No edit after this
round; any later edit needs a new shape round. `git diff --shortstat 8b5ac358 3e917e43`: 1 file changed, 11
insertions(+), the same as round 4 on the old base.

## openai/gpt-6.3-astra (failed)

Its answer file is empty (1 byte, 17:42:46Z). Counted as not done; council.py ran the spare gemini-4-carbon.

## ai-gateway/gemini/gemini-4-neon (ship; other family, counts as the shape review)

No points. Its answer 5 records the one behaviour beyond the described effect: mismatched shareable blobs are rejected
too, as in all five sibling backends. That is intended; no change.

## anthropic/claude-fable-5-2 (ship; same family as the author, not counted as the shape review)

N1 the free is the only line beyond the msm/asahi block: kept. If a maintainer asks for parity with msm, the free line
  and the "Unlike them ..." sentences go together; the queue notes say so.
N2 the norms files describe QubesOS repositories: noted; this repository's merged code and MRs are the evidence used.
N3 no proof for tree 798e8e38 in the inputs: the harness and the CI jobs run on this tree before anything is queued;
  RESULTS-r5.md records them.
N4 guard-only proof rows: the MR text shows only the two harmful cases and the controls; the README lists the other
  rejected cases as "rejected with the patch and accepted without it", without claiming harm.
N5 no AMD GPU run: the MR stays a Draft with one sentence on what is untested.
N6 same family: noted.

## ai-gateway/gemini/gemini-4-carbon (spare; ship; other family, counts as the shape review)

No points. Its answer 4 confirms the free stays (the lookup has removed the object from the blob table, and the
context teardown from 7251c124 frees only what is left in the context's tables). Its answer 5 records the same
behaviour beyond the described effect as Gemini 4 Neon: mismatched shareable blobs are rejected too, as in all five
sibling backends. No change.
