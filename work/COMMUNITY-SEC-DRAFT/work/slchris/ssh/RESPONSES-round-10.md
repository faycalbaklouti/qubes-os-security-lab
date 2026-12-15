# Responses to council round 10: EXP-U52-ver-qubes-air-sshproxy-bypass

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: blocking (2 valid critiques, 1 blocking point, from ai-gateway/gemini/gemini-4-carbon). ai-gateway/gemini/gemini-4-neon: ready after the non-blocking changes. openai/gpt-6.3-astra wrote a 1-byte answer, and the slot named anthropic/claude-fable-5-2 failed too (claude-fable-5-1 answered there); ai-gateway/gemini/gemini-4-carbon stood in. The round-10 text is kept as `issue-round-10.md`.

The blocking point is right, and it is about the setup, not the result. I checked it against the run script: `remote-dev1` was created with `transport_rpc` set to `qubesair.GrpcProxy`, and the script switched it to `qubesair.SSHProxy` only around the one Ping call and back (`run-ver-bm.sh`, the `qvm-prefs` lines before and after call L4). The published call list left those two dom0 commands out, so two identical Ping lines gave different output. Both are fixed. The direct calls are unaffected: they name `qubesair.SSHProxy` as their service and address the relay, so dom0 doesn't read the transport of the RemoteVM for them. Round 11 confirms the changes.

## Blocking point (ai-gateway/gemini/gemini-4-carbon)

1. T7/D6 row 9, "Its transport was the SSH service." and the call list without the transport switch. Fixed in four places. The issue says "`remote-dev1` was a RemoteVM tagged `remote-zone`, behind that relay, on the gRPC transport. For the Ping call addressed to it, the test switched its `transport_rpc` to the SSH transport service and back. The direct calls name the SSH transport service themselves, so they don't use that setting." `traces/calls-in-order.txt` now lists the two dom0 commands as lines 4 and 6 (`dom0$ qvm-prefs remote-dev1 transport_rpc qubesair.SSHProxy` and `... qubesair.GrpcProxy`), so the index's statement that it lists the commands the script ran holds. The run-1 fold of the issue and the proof page show lines 4-6, 17 and 18, and the proof page says that lines 4 and 6 ran in dom0. The roles table of the index says that `remote-dev1` was on the gRPC transport, which the test switched to SSH for one Ping call. The qubes-salt-config report cites lines of the same list; its rendered text is unchanged, and its proof page now cites lines 11-14 for the four direct calls (round 11 of that report checks it).

## ai-gateway/gemini/gemini-4-carbon, non-blocking

1. W9/W1, "Its transport was the SSH service". Fixed by the blocking fix: the text now says "the SSH transport service" and names `transport_rpc`.
2. W7, "It named a different RemoteVM". Declined: the sentence is the replacement that fixed the blocking point of round 5.
3. T3/D1.5, the repeated line citations. Declined, as in rounds 8 and 9.
4. T7, "the two documents that cite line 68". Fixed: "So would the two design documents that cite line 68, ...". `docs/sprint-1/runtime-context.md` line 157 cites lines 68 and 71 too, in a sprint record.
5. T5, "again ... again" in the run-3 summary. Fixed: "both direct calls reach the SSH transport". openai/gpt-6.3-astra asked for the same in round 9.
6. Decision and trade-off audit. Kept.
7. Posting gate. Kept; POSTING.md items 1, 2 and 7.

## ai-gateway/gemini/gemini-4-neon

1. The index warnings on lines 36, 43 and 69. Kept, each with one sentence in the lane note: lines 36 and 43 name the transport scripts and the two prompt markers a reader looks up in the traces, and line 69 is the required `Models used:` line.
2. T7, "Apart from the replacements above" also covers a removed boot ID. Fixed: "Apart from these replacements and the removed boot ID, the output of every command is unchanged, ...".
3. The missing period in the live-run cell of the index. Fixed.
4. Splitting the opening paragraph. Declined: the security grounds include what was shown, and the checker looks for it in the first paragraph.
5. T3/W7, two sentences that start with "The test policy". Declined: the repeated noun fixed an unclear "It" in round 7.

Choice (the `Security:` prefix, issue first, plain paragraphs): kept.

## Checks

`style-check.txt`: 0 failures, 2 warnings (the title prefix and the `Models used:` line). Proof page `ssh.md`: 0 failures. Proof index: 0 failures.
