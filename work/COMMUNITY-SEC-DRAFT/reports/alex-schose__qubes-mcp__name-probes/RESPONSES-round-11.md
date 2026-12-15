# Responses to council round 11: EXP-U43-ver-qubes-mcp-policy-oracles-issue

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: blocking (3 valid critiques, 1 blocking point, from openai/gpt-6.3-astra). ai-gateway/gemini/gemini-4-neon and ai-gateway/gemini/gemini-4-carbon: ready. The slot named anthropic/claude-fable-5-2 was answered by claude-opus-5-5 with a routing line only and counts as failed. The round-11 text is kept as `issue-round-11.md`.

The blocking point is right: the second fold stated two live results that it doesn't show. I fixed it with the replacement you gave, and took the one point that corrects a claim on the proof page. The other points only reword correct sentences and are declined. Round 12 confirms the changes.

## Blocking point (openai/gpt-6.3-astra)

1. The second fold said that a first rule change left two sets of calls as before and that reinstalling 1.2.0 brought back the first result, without either trace. Fixed with your wording: the fold now reads "This run tried the hub as a target in place of the stock template. The proof page also links the first prototype and reinstall runs." The proof page links both traces (`traces/name-probes.after-first-prototype.txt` and `traces/name-probes.reverted-1.2.0.txt`).

## openai/gpt-6.3-astra, non-blocking

1. Title, priority and opening. Kept.
2. W7, "It only needs to control the target of its own qrexec calls." Declined: "It" is the agent, the subject of the two sentences before.
3. T1/T2, a new paragraph at "The README says". Declined: the security grounds include what was shown, and the checker looks for it in the first paragraph.
4. The notice, journal and random-name sentences. Kept.
5. Reproduction, table and cause. Kept.
6. W9/S3, "has the same shape as the default rule of Qubes 4.3". Declined: wording only; the next sentence of the proof page says stock Qubes wasn't run.
7. S3/S6, the sentence on the rule with the source `@tag:anon-vm`. Declined: wording only.
8. W7/S6/T7, "The other two object to the deny for `@tag:anon-vm`". Declined: the sentence gives the reasons of the two tests, and the proof page names each test with its lines.
9. T7, "With the prototype rules, four of the 13 tests ... fail". Declined: the proof page says which rules that run used, without the unrelated lines of the build.
10. T7, proof page, "for each name in the table below". Fixed with your wording: "for the caller, service and target combinations shown below". The qube tagged `anon-vm` made only its control date call, not one per name.
11. Options, scope and question. Kept.
12. Proof link and disclosure. Kept.
13. Repository attribution. Noted; the text cites only the project's own documents for its design rules.

## ai-gateway/gemini/gemini-4-neon

1. The singular "catch-all deny" over two linked lines. Declined: as you say, clear enough as written; the proof page names both lines.
2. Posting gate. Kept; POSTING.md items 1 and 7.

## ai-gateway/gemini/gemini-4-carbon

1. to 4. No change, as you say.

Choice (two options and one question per service, no recommendation): kept.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page `name-probes.md`: 0 failures. Proof index: unchanged, 0 failures.
