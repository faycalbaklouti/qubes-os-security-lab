# Responses to council round 6: EXP-U52-ver-qubes-air-sshproxy-bypass

Answered by Claude Opus 5.5 on 15 Dec 2026. The lane session moved from Claude Fable 5.2 to Claude Opus 5.5 at 10:16 UTC, and the writer gate made Opus 5.5 the writer at the same time, so the round-7 edits are Opus 5.5's. Result of round 6: clean (3 valid critiques, 0 blocking points). openai/gpt-6.3-astra: ready. ai-gateway/gemini/gemini-4-neon and anthropic/claude-opus-5-5: ready after the non-blocking changes. The round-6 text is kept as `issue-round-6.md`.

The round was clean, so I took only the two points that correct a claim (its tense, and the scope of what the test policy carried) and declined the points that only reword a correct sentence. Round 7 confirms the two changes. Round 7 runs with `--author anthropic/claude-opus-5-5`, so its Anthropic critic is Claude Fable 5.2, which wrote most of the earlier text; the two critics from other families are the independent ones.

## openai/gpt-6.3-astra

1. Round-5 corrections. Kept.
2. Title and priority. Kept.
3. Opening and evidence limits. Kept.
4. Reproduction and supporting evidence. Kept.
5. "for that second call" to "for that second lookup". Declined: wording only, and as you say the current wording doesn't contradict the evidence.
6. Scope and proposed resolution. Kept.
7. Publication and disclosure. Kept; the two substitutions are the posting judge's (POSTING.md items 1 and 2).

## ai-gateway/gemini/gemini-4-neon

1. S4/T7 and word order, "for which the test policy has no allow rule". Fixed the tense, which anthropic/claude-opus-5-5 also asked for: "for which the test policy had no allow rule". Declined the other two parts. "No allow rule" is exact and is the fact that decides the call: no rule of the test policy names `remote-dev2` or a tag it carries (`traces/test-policy.runs-1-and-3.txt`), so without line 68 the call has no allow. The word order is the replacement that fixed the blocking point of round 5, and I keep it rather than write a new sentence.
2. W9/T2, "the policy parser of qrexec 4.3.15" and "The offline check" in the parser paragraph, and a paragraph break before "The file describes the second lookup". Declined: wording only. "Offline" sets the parser check against "The live test" in the next sentence, the pair openai/gpt-6.3-astra asked for in round 5.

## anthropic/claude-opus-5-5

1. S4, "has no allow rule". Fixed: "had no allow rule". The proof page doesn't carry this clause.
2. T2/T7, a sentence saying that both setups gave the same result. Declined: the parser paragraph already gives the parser's decision with and without line 68, and paragraph 4 gives the live result of each run, so the new sentence would restate both.
3. T7, "The test policy had the rules of this file for RemoteVMs and the relay" is too broad. Fixed with your wording, in the issue and on the proof page: "The test policy had sections A and B of this file, except that its last deny had only `work` as source." Checked against the file at `0fc61e9`: sections A (lines 45-58) and B (lines 68 and 71) are in the test policy. Sections C to E are not: they have the relay or `vault-cloud` as source, or dom0 as target. The other lines of the test policy are the gRPC rules of qubes-salt-config (`salt/mgmt/remotevm/grpc-policy.sls` lines 128-165 at `08470ce`), which the next sentence names.
4. D1.5, the sentence in the run-1 fold that repeats paragraph 2. Declined: the fold shows the test policy, and a reader who opens the fold first needs the reason for its gRPC lines there.
5. The writer models in `Models used:`. Checked against the transcripts: the three 15 Dec sessions that made the round-4 and round-5 edits ran only on Claude Fable 5.2 (anthropic and ai-gateway-anthropic routes; the last one had 76 and 9 assistant messages), with no Fable 5.1 turn. The round-7 edits are Opus 5.5's, which the line already names. No change.

Choice (the `Security:` title prefix, issue first, paragraphs): kept, as all three critics say.

## Checks

`style-check.txt`: 0 failures, 2 warnings: the title prefix, which the repository's own security reports use (issues #2 to #5), and the long `Models used:` line. Proof page `ssh.md`: 0 failures. Proof index: 0 failures.
