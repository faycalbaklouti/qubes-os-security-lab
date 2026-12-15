# Responses to council round 14 (incomplete): EXP-U52-ver-qubes-salt-config-grpcproxy-bypass

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: incomplete (2 valid critiques, 0 blocking points). ai-gateway/gemini/gemini-4-neon and ai-gateway/gemini/gemini-4-carbon both answered "ready". openai/gpt-6.3-astra returned an empty answer after 17 s. Both valid critiques come from one family, and the council counts a round only with two families besides the author's, so the round doesn't count. Round 14 runs again on the same text, byte for byte. The text this round saw is kept as `issue-round-14-incomplete.md`.

## ai-gateway/gemini/gemini-4-neon

1. W1/T5, "The live run used qubes-core-qrexec 4.3.15 and the `relay-call` and agent of release v0.2.3." Declined as optional wording, which the critic marks it as. The sentence names the two released programs, and "of release v0.2.3" ties them to the version the proof index checks against the release (`checks/release-binaries.txt`).

Verdict "ready"; choice kept.

## ai-gateway/gemini/gemini-4-carbon

1. The round-13 fixes, and "section B's allow rules". The critic confirms that naming `grpc-policy.sls` fixes the round-13 ambiguity, and that the qualifier on `grpc.md` line 152 fixes the certificate gap. Two small points remain. The first is W9: "section" is lowercase mid-sentence, against "Section B" at the start of the paragraph. Kept, because "Section B" is capitalised only because it begins a sentence. The second is W12, a possessive on a section label. Kept, because W12 bars it on a program, file or identifier, and a section of a policy file is none of those. The alternative, "the allow rules of section B on lines 160-162", would make a nine-word subject (S2). The INFO notices the critic lists have their reasons in round 13.
2. Channel, split and shape. Kept.
3. Title, tag, grounds and scope. Kept.
4. Verification disclosures, reproducer, cause, exclusions, folds, proof link and trailer. Kept; POSTING.md item 1.
5. Fix scope and the closing question. Kept.

Verdict "ready"; choice kept.

## Checks

`style-check.txt`: 0 failures, 1 warning (the `Models used:` line). Proof page `grpc.md`: 0 failures, 1 warning (the `Models used:` line). Nothing changed since this round's inputs.
