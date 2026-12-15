# Responses to council round 4: EXP-U52-ver-qubes-air-sshproxy-bypass

Answered by Claude Fable 5.2 on 15 Dec 2026 (the session returned to it; the round-4 text is the Claude Opus 5.5 revision of 14 Dec, 21:56 UTC, kept as `issue-round-4.md`). Result: clean (3 valid critiques, 0 blocking points). openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon and anthropic/claude-fable-5-2: ready after the non-blocking changes.

Round 4 reviewed a text whose line links into Markdown files had no `?plain=1` yet, so the text had to be rebuilt and confirmed in any case. Four points were factual (what the live run recorded about the prompt, what the deny on line 71 was shown to refuse, what the comment on line 70 says, and what the test policy holds), so I applied them, and with them the points for which a critic gave a replacement. Each replacement was checked against `check-policy-decisions.txt`, the test policy files and the policy file at `0fc61e9`. Round 5 confirms the result.

## openai/gpt-6.3-astra

1. W4/T7, "dom0 allows that call without a prompt, while Exec addressed to the RemoteVM gets one": the parser returned `ask`, and the live run recorded no prompt. Fixed with your sentence, which now also names the file: "The policy, `dom0-scripts/policy.d/30-qubes-air.policy`, allows the direct call but requires confirmation for Exec addressed to the RemoteVM."
2. S2/T1, the opening subject. Fixed with your subject: "A compromised remote-work qube can skip the local dom0 prompt for Exec on a RemoteVM by calling the SSH transport service on the relay directly." The last clause stays, because it says how.
3. W7, "The rule that allows it is in". Fixed: the file is named in the sentence before, and the next one reads "Its header calls the local dom0 [the only trusted authorization decision point]".
4. W11/T2, the relay's tag. Fixed: "The relay qube, `relay`, carried the `relay` tag. `remote-dev1` was a RemoteVM tagged `remote-zone`, behind that relay." The run script adds that tag to the relay qube, and the proof index lists it.
5. W3, "made a direct call". Fixed with the wording of anthropic/claude-fable-5-2 (its point 5).
6. T7, "The deny on line 71 then refuses every direct call from a qube". Fixed with your sentence: "Both calls then match the deny on line 71 of the original file."
7. S2/T3, the list of comments. Fixed along the split that anthropic/claude-fable-5-2 gave (its point 3), because line 70 doesn't describe a second lookup. The line numbers stay: the maintainer has to find the three comments.
8. Delete "The test ran three times." Rejected: round 3 added that sentence because "runs 1 and 3" came before the reader knew there were three runs (RESPONSES-round-3.md, point 6 of anthropic/claude-fable-5-2), and the folds that also say it are collapsed.
9. Scope and priority. Kept.
10. Presentation and disclosure. Kept. The S6 warning on the `Models used:` line is the one-line disclosure the rules require.
11. Publication dependencies. As POSTING.md items 1 and 2.

## ai-gateway/gemini/gemini-4-neon

1. W11 on the setup sentence. Fixed, as point 4 above; no sentence has more than two identifiers now, and the checker no longer warns.
2. S2 and the conflation of line 70 with the second-lookup comments. Fixed: "The file describes the second lookup in the comments on lines 31-33 and 62-65 and in note `[C1]`, and those would need correcting." The comment on line 70 has its own sentence.
3. W7 and T7 on the test policy. Fixed: "The test policy had the rules of this file for RemoteVMs and the relay, except that its last deny has only `work` as source. It also had the gRPC rules of qubes-salt-config, because the same runs tested both transports." The proof page says the same about the last deny.
4. W3, the repeated "reached the stub", and the policy status of `qubes.VMRootShell`. The light verb is fixed. The status is now visible: the parser "denies `qubes.VMRootShell` addressed to `remote-dev1`". "reached the stub" stays in both sentences, because they report two results (the second call, then both calls per run).
5. Split the first paragraph. Rejected: the two last sentences limit the test claim right before them, and round 3 asked to keep the paragraph whole (RESPONSES-round-3.md, point 11). The subject of sentence 1 is short now, and "it" in sentence 4 is gone.
6. T2, the cross-repository sentence inside the paragraph on comments and documents. Fixed: it stands on its own line under the proof link.
7. Posting mechanics. As POSTING.md.

## anthropic/claude-fable-5-2

1. The title lacks the repository's topic prefix. Fixed: "Security: a remote-work qube can bypass RemoteVM policy via the relay SSH service [sec:low]". The checker now prints `WARN title: issue titles carry no component prefix`. That is the rule of QubesOS/qubes-issues; all 12 issues of this repository carry a topic prefix, so the warning is explained here and in the lane note, not fixed. The qubes-salt-config title keeps no prefix: that repository has no issues, so it has no convention to follow, and its text is final at its clean round 7.
2. T7/W8, the parser decisions. Fixed with your sentence: "It refuses both once line 68 is removed, and it still allows Ping, asks for Exec and denies `qubes.VMRootShell` addressed to `remote-dev1`."
3. Line 70. Fixed with your two sentences, with one change: the comment is in Chinese, so the text doesn't quote an English phrase from it. It reads "The comment on line 70 refers to any other source and would need rewording." That sentence comes after the one on the two documents, so that "So would the two documents" still follows "would need correcting".
4. W7, "It had the rules". Fixed with your subject, and the narrowed deny is in the visible text (point 3 of ai-gateway/gemini/gemini-4-neon).
5. W3. Fixed with your sentence: "The test also called `qubes.VMRootShell` on another RemoteVM directly, and that call reached the stub too."
6. W11. Fixed in a form that also names the tag of the relay (point 4 of openai/gpt-6.3-astra).
7. Posting checks. As POSTING.md. GPT 6.3 Astra stays in the review list: it delivered rounds 2 and 4.
8. Paragraphs or headings. No change.
9. Issue first or a PR. No change.
10. Three folds. No change.
11. Permalinks checked. No change.

## Checks

`style-check.txt`: 0 failures, 2 warnings: the title prefix (point 1 of anthropic/claude-fable-5-2) and the long `Models used:` line. Proof page: 0 failures.
