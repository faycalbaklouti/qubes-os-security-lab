# Responses to council round 9: EXP-U52-ver-qubes-salt-config-grpcproxy-bypass

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: clean (3 valid critiques, 0 blocking points). ai-gateway/gemini/gemini-4-neon: ready. openai/gpt-6.3-astra and the slot named anthropic/claude-fable-5-2, answered by claude-opus-5-5: ready after the non-blocking changes. The independent critiques are those of openai/gpt-6.3-astra and ai-gateway/gemini/gemini-4-neon. The round-9 text is kept as `issue-round-9.md`.

The round was clean, but the qubes-air round 9 blocked on two overstatements in the proof index that both reports share, so round 10 runs on this report too. In the same revision I took the points of this round that correct the scope of a claim, plus two small changes that two critics asked for. Wording-only points are declined.

## openai/gpt-6.3-astra

1. W4/T7, "calls addressed to a RemoteVM resolve the same either way". Fixed: "the calls addressed to a RemoteVM that I checked resolve the same either way". On the proof page: "the four calls through a RemoteVM resolve as before" (`checks/policy-decisions-grpc.txt` lists four).
2. W9, "A direct call needs no grant". Fixed: "needs no desktop grant".
3. S2/S6, the deletion sentence. Fixed with your wording, which several critics asked for in earlier rounds: "I propose removing the allow rules on lines 160-162 and keeping the deny on line 165."
4. to 9. Pronoun and passive, title, scope, evidence placement, disclosure, posting. Kept.

## ai-gateway/gemini/gemini-4-neon

1. T2/T3, "one per RemoteVM" before the second RemoteVM appears. Fixed with the wording of the Anthropic slot: "Each RemoteVM had its own test agent inside `relay`, with Exec enabled for `/usr/bin/id` and FileCopy for one test directory."
2. S2 and W7, the deletion sentence and "it would see". Both fixed: the deletion sentence as above, and "which source qube dom0 would see", in the issue and on the proof page.
3. Posting gate. Kept; POSTING.md items 1 and 7.

## anthropic/claude-fable-5-2 slot (answered by claude-opus-5-5)

1. D1.5, three sentences to cut. Declined: the sentence on UnlockData and RekeyData states what the direct call did not reach, a limit of the claim; the other two are wording.
2. Line 164 and the comments on lines 12 and 157-159. Declined: the proof page already says that line 164 rests on the same assumption and what the parser showed without it, and the question at the end leaves the scope of a PR to the maintainer.
3. Which clients call the transport service on the relay by name. Declined for this text: it was not checked here, so it goes to the lane that writes the PR (SUMMARY.md, follow-ups).
4. W9, "the remote". Declined: wording only.
5. T2, "one per RemoteVM". Fixed with your wording, as Neon point 1.
6. W1/T2, the sentence that starts with `remote-dev1`. Declined: wording only.
7. S2, the deletion sentence. Fixed, as Astra point 3.
8. Posting checks. Kept; the head was checked again on 15 Dec at 11:06 UTC (`DUPLICATE-SEARCH.md`).

## Checks

`style-check.txt`: 0 failures, 1 warning (the `Models used:` line). Proof page `grpc.md`: 0 failures, 8 warnings on sentences that quote rule lines and file names a reader compares with the source, and on the model line. Proof index: 0 failures.
