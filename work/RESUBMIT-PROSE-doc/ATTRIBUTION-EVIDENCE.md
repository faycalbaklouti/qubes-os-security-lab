# Where the model line of QubesOS/qubes-doc#1787 and #1788 comes from

Internal record for the council and the judge, written by the lane RESUBMIT-PROSE-doc (Claude Fable 5.2) on 14 Dec 2026. It is not posted anywhere.

## Earlier steps: the attribution record and the session records behind it

`RESUBMIT-ATTRIB/attribution.json` on the lab host (generated 2026-12-14T14:51Z; on aws2 it is `/srv/lanes/RESUBMIT-ATTRIB/work/attribution.json`) has one entry per item. Its `steps` for both pull requests:

| Step | #1787 | #1788 | Evidence in the entry |
|---|---|---|---|
| finding | Claude Opus 5.5, lane EXP-U28, session st_01a27016, 295 messages, share 1.0 | the same | session-counts |
| verification | Claude Fable 5.2, lane EXP-U28-ver, session st_01a27308, 213 messages, share 1.0 | the same | session-counts |
| patch (first head) | Claude Opus 5.5 (the patch file was in EXP-U28) | Claude Fable 5.2 (the patch file was in EXP-U28-ver) | session-counts |
| review (first head) | Gemini 4 Neon (lane EXP-U28-DOC-GEMINI-REVIEW, 23 messages) and Claude Opus 5.5 (judge JQ-EXP-U28-DOC) | the same | session-counts and self-report |
| text (first body) | Claude Fable 5.2 (planned body in EXP-U28-ver) and Claude Opus 5.5 (judge) | the same | session-counts and self-report |

I checked the two finder and verifier entries against the session list they were counted from, `RESUBMIT-20261214/omo-local-sessions.json` on the lab host (read on 14 Dec 21:05 UTC):

```
task st_01a27016  "TASK: Run audit lane EXP-U28 from the next-phase plan of the Qubes OS security audit, end to end. ..."
  models: anthropic/claude-opus-5-5 73, ai-gateway-anthropic/claude-opus-5-5 222   (295 assistant messages, one model on two routes)
  2026-12-13T15:46:41Z to 2026-12-13T18:11:02Z
task st_01a27308  "TASK: Adversarially verify the findings of audit lane EXP-U28 ..."
  models: anthropic/claude-fable-5-2 213
  2026-12-14T05:30:52Z to 2026-12-14T13:48:40Z
```

So the finder is Claude Opus 5.5. The code lane's FACTS.md and the two published proof READMEs still say that the record doesn't name the finder's version. They were written from the judge's done record ("audit and verification by Claude models") without the session list. The attribution lane's own hand check of #1787 agrees with its entry (`RESUBMIT-ATTRIB/SUMMARY.md`, table "Hand check of 10 items").

## This rework

| Step | #1787 | #1788 | Record |
|---|---|---|---|
| verification (the published runs) | Claude Fable 5.2 | Claude Fable 5.2 | code lane RESUBMIT-CODE-doc, SUMMARY.md: 809 of 809 assistant message records are anthropic/claude-fable-5-2 |
| patch (the commit that ships) | Claude Fable 5.2 wrote commit a7918c81 and its message. Its two changed lines are the two policy lines of the first patch: the code lane's DECISION.md says "Decision: rewrite (shrink). The two policy lines stay; the explanation the PR adds after example 1 goes." | Claude Fable 5.2 wrote commit 8fd757e1: "Both hunks of the PR head are replaced." (DECISION.md) | code lane DECISION.md, SUMMARY.md "Who wrote what" |
| review | council RESUBMIT-doc-1787, rounds 1 to 3: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5. Council RESUBMIT-PROSE-doc-1787: GPT 6.3 Astra, Claude Opus 5.5 and Gemini 4 Carbon answered in round 1 (Gemini 4 Neon returned nothing). | council RESUBMIT-doc-1788, rounds 1 to 3: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5. Council RESUBMIT-PROSE-doc-1788: the same three. | each round's SUMMARY.md |
| text | Claude Fable 5.2, this lane. The body on the PR is replaced as a whole. | the same | lane transcript, counted at the end |

## The lines

A step names every model whose work is in the item as it will stand after the judge's action.

- #1787: finding by Claude Opus 5.5, verification by Claude Fable 5.2, patch by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2. Claude Opus 5.5 is in the patch step because the two lines that ship were first written in its patch and the code lane kept them. It is not in the text step: no sentence of the first body is kept.
- #1788: finding by Claude Opus 5.5, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2. Gemini 4 Neon wrote the verification loop of the first head in its review; none of those lines is in the new commit, so it has no patch step. It is named as a reviewer.

The reviewer lists are final only when the last council round of each item is in.

## Session 2 (15 Dec 2026): who changed the text, and the reviewers added

- The writer gate moved this lane from Claude Fable 5.2 to Claude Opus 5.5 at 10:04 UTC (`family.note` on the writer host: "writer model anthropic/claude-fable-5-2 -> anthropic/claude-opus-5-5 (writer gate)"; `/srv/lanes/.fable.state` on aws2 at 10:24 UTC: "up ... anthropic/claude-opus-5-5"). Session 2 runs on Claude Opus 5.5 (`PI_MODEL` claude-opus-5-5, routed through `anthropic` and, after a provider fallback at about 10:22 UTC, `ai-gateway-anthropic`: one model on two routes).
- Session 1 (`attempt-1/out.jsonl` on the writer host): 501 assistant messages from claude-fable-5-2 and 30 from claude-opus-5-5. Every edit of the two bodies and of the answer files in session 1 was made by claude-fable-5-2 (the last at 22:04:37 UTC); the 30 Opus messages came after it and changed no text.
- Session 2, Claude Opus 5.5: in #1787 two sentences of paragraph 2 (one became two), one of paragraph 3 and the note of fold 1; in #1788 sentence 2, one sentence of paragraph 2, two of paragraph 3 and two of paragraph 4; both model lines. Answers: `COUNCIL/RESUBMIT-PROSE-doc-1787/round-4.incomplete-first-attempt/RESPONSES.md` and `COUNCIL/RESUBMIT-PROSE-doc-1788/round-3/RESPONSES.md`. So the text step of both items is Claude Fable 5.2 and Claude Opus 5.5.
- Reviewers added: #1788 round 3 had a valid critique by Gemini 4 Carbon (spare critic). Round 4 of both items runs with `--author anthropic/claude-opus-5-5`, which takes Claude Opus 5.5 out of the critics; its critics are in its `SUMMARY.md` and are added to the review step if they are not named yet.

Lines as they stand before round 4:

- #1787: Models used: finding by Claude Opus 5.5, verification by Claude Fable 5.2, patch by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.
- #1788: Models used: finding by Claude Opus 5.5, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

## Round 4 of both items (15 Dec 2026, `--author anthropic/claude-opus-5-5`)

Valid critiques by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon in both rounds, with actual models as configured (`round-4/SUMMARY.md`: gpt-6.3-astra, gemini/gemini-4-neon, gemini/gemini-4-carbon). Claude Fable 5.2 answered empty in both and is not named. All three were already in the review step, so neither line changed after round 4, and both rounds judged exactly the bytes that go out (#1787 `14e6d89f...`, #1788 `a9f6393d...`).
