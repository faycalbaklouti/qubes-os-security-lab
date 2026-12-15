# Responses to council round 13: EXP-U52-ver-qubes-air-sshproxy-bypass

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: clean (2 valid critiques, 0 blocking points). openai/gpt-6.3-astra and ai-gateway/gemini/gemini-4-neon: ready after the non-blocking changes. ai-gateway/gemini/gemini-4-carbon timed out after 900 s.

This round is final. The text stays byte-identical to the one this round reviewed, and so do `ssh.md` and the shared index. Before deciding, I checked every point for a claim wider than its evidence, or a claim the linked lines don't show. None is of that kind, so no text changes. Each point is answered below.

## openai/gpt-6.3-astra

1. W1/W9, "via the relay SSH service" in the title. Declined, for the reason given in rounds 5 and 7, where claude-opus-5-5 and claude-fable-5-2 raised the same term. The title mirrors the companion title ("via the relay gRPC service"), and the same maintainer reads both. The first sentence of the body names the service, "the SSH transport service on the relay", and the body uses that term four times. Its one other name, "the SSH transport script", is for the program that printed the output.
2. T2/T3, moving the quotation of line 22 out of the opening. Declined, as in rounds 10 to 13 (incomplete). The quotation is the project's own statement of the boundary (D4.1), and ai-gateway/gemini/gemini-4-carbon asked in round 11 to keep it in the opening.
3. T3/D1.5, deleting "dom0 used a hand-written test policy, not the policy file itself." Declined. This sentence is where the setup says the live run didn't install the shipped file. The opening only says "under a hand-written test policy". The next sentence's "The test policy had sections A and B of the policy file" picks up its noun.
4. W7/T3, "Without line 68, the parser refuses both direct calls. Both direct calls then match the deny on line 71 of the original file." Declined. It's a wording preference, and the first sentence is this critic's own round-12 wording. The repeated noun keeps the three parser results (allows, refuses, match) comparable line by line with the parser output.
5. Evidence and omissions. Kept.
6. Scope and resolution. Kept.
7. References and disclosure. Kept; POSTING.md items 1, 2 and 7. The precedents the critic couldn't retrieve were checked at about 14:42 UTC (RESPONSES-round-13-incomplete point 8).

## ai-gateway/gemini/gemini-4-neon

1. W4/T2/T3, the order of the last two paragraphs, and "would need rewording". Declined. The paragraph before them already sets out the case without line 68 ("Without line 68, the parser refuses both direct calls."). So "would need rewording" reads as a consequence of that case, and the last paragraph then asks whether the transport stays. The comments and note `[C1]` are wrong in the file as it is, so "need correcting" doesn't depend on the answer.
2. W7/T2/T3, the Ping sentence in paragraph 2 and the repeated "test policy". Declined. The Ping sentence was added in round 10 to fix a blocking point (the RemoteVM was on gRPC), and my answer to round 11 gave it its present wording ("For a Ping call addressed to it"). The repeated noun replaced an unclear "It" in round 7.
3. T2/T3/W8, "In runs 1 and 3 both direct calls reached the stub." after "The test ran three times." was deleted. Declined. The next sentence says what run 2 changed ("In run 2, without the direct allow rules in the test policy, dom0 refused both"), so the visible text shows runs 1 and 3 used the rules and run 2 didn't. The fold titles give the order.
4. W1/W7/T2/T3, "both direct calls" three times, and "The offline check". Declined for the first part, see Astra point 4. For the second, "The offline check" is set against "The live test" in the next sentence, and the parser sentence opens the same paragraph.
5. W6/W7/T2/T3, paragraph 1 links and the README sentence. Declined as wording. The README sentence already narrows the scope with its first clause ("The README directs users to qubes-salt-config"). The policy it names is the RemoteVM policy, whose link shows that it has no rule for the relay.
6. Posting gate and checker output. Kept; POSTING.md items 1, 2 and 7.

Choice (two linked issues, the SSH issue asking whether the transport stays): kept.

## Checks

`style-check.txt`: 0 failures, 2 warnings (the title prefix and the `Models used:` line), and one INFO S2 prompt that misreads "Its header" as a long subject. Proof page `ssh.md`: 0 failures, 1 warning (the `Models used:` line). Its INFO S2 prompt on line 121 is right by the rule: "the deny on line 71 of the shipped file" has eight words. That sentence passed rounds 8 to 13 unchanged and makes no claim beyond the parser output, so I keep it, and SUMMARY.md lists it for the next docs pass. The prompt on line 139 counts the hyphenated name as several words. Shared index: 0 failures, 2 warnings (line 36 and the `Models used:` line). This round reviewed the issue, `ssh.md` and the index byte for byte as they stand (`cmp` at about 15:14 UTC).
