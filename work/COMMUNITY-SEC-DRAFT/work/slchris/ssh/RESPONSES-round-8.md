# Responses to council round 8: EXP-U52-ver-qubes-air-sshproxy-bypass

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: clean (3 valid critiques, 0 blocking points), all three "ready after the non-blocking changes". The critic slot named anthropic/claude-fable-5-2 was answered by claude-opus-5-5, the model that made the round-7 and round-8 edits; the independent critiques are those of openai/gpt-6.3-astra and ai-gateway/gemini/gemini-4-neon.

The issue text is final as round 8 reviewed it: `issue.md` is unchanged. Two points correct a claim on the pages behind the link, and I fixed both there. Round 9 confirms the two pages with the same issue text.

## openai/gpt-6.3-astra

1. W1/T7, "bypass RemoteVM policy" in the title. Declined: the opening sentence says at once that the policy is the local dom0 prompt, and the paragraph says a remote Qubes host still applies its own policy (as in round 5).
2. T1/T2, a new paragraph at "I tested this on Qubes OS 4.3.2". Declined: the security grounds include what was shown, and the checker looks for it in the first paragraph.
3. T7, proof index, "makes the same decisions as the hand-written test policy". Fixed with your wording from the qubes-salt-config round: "agrees with the hand-written test policy on the cases compared". The test policy doesn't carry sections C to E, so the old sentence claimed too much.
4. T2/T3, the repeated line references in the parser paragraph. Declined: wording only.
5. Evidence placement. Kept.
6. The question on the SSH transport. Kept.
7. Publication and disclosure. Kept; POSTING.md items 1 and 2.

## ai-gateway/gemini/gemini-4-neon

1. W1/W9, "Its transport was the SSH service." Declined: wording only. The opening paragraph names the SSH transport service on the relay, and the sentence describes the setup of the RemoteVM.
2. T7/D6 row 9, the proof page omits the gRPC rules of the test policy. Fixed: the proof page now says "The test policy also had rules from the gRPC policy of qubes-salt-config." after the sentence on sections A and B, as the issue does.
3. The warnings on the proof page and index. Kept, with one sentence each in the lane note: the S11 warning on the proof page and the two W11 warnings on the index are on sentences that name files and services a reader compares with the source, and the S6 warnings are on the required `Models used:` line.

## anthropic/claude-fable-5-2 slot (answered by claude-opus-5-5)

1. T7/T2, a sentence on what the tagging difference means. Declined, as in round 6: it would add an inference the paragraph doesn't need.
2. D1.5/T3, the repeated line references. Declined: wording only.
3. W9/D1.5, "the policy asks for confirmation". Declined: the file and the test policy both ask, so the sentence is true of either.
4. T7, why the comment on line 70 would be wrong. Declined: wording only.
5. Council record. Recorded above; "Claude Opus 5.5" is already in the `text by` part of the `Models used:` line.

Choice (the `Security:` prefix, issue first, plain paragraphs): kept.

## Checks

`style-check.txt`: 0 failures, 2 warnings (the title prefix and the `Models used:` line). Proof page `ssh.md`: 0 failures. Proof index: 0 failures.
