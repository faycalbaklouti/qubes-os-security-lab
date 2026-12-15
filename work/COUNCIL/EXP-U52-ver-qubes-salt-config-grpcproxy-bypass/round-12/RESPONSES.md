# Responses to council round 12: EXP-U52-ver-qubes-salt-config-grpcproxy-bypass

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: clean (3 valid critiques, 0 blocking points). openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon and ai-gateway/gemini/gemini-4-carbon: ready after the non-blocking changes. The round-12 text is kept as `issue-round-12.md`.

The round was clean. I checked every point for a claim wider than its evidence, or a claim the linked lines don't show. Two points are of that kind, so the report goes to one confirmation round, round 13. The first is on `grpc.md`, where two critics found the dom0 sentence wider than the run. The second is the fold introduction, which said "The calls of the test" but leaves out the SSH lines of the same list. Two precision points on the same page come along with them. Everything else is wording, answered below without a change.

## openai/gpt-6.3-astra

1. W1/S3/T7, "Run offline on the rendered policy, the policy parser of qrexec 4.3.15 allows the direct call." Declined. The sentence already says where the evidence changes: "offline" and "the rendered policy" come first. I wrote it from this critic's own point in round 12 (incomplete). ai-gateway/gemini/gemini-4-neon prefers the parser as the opening subject instead. Both are wording preferences.
2. W9/T7, "The calls of the test, in order." while the fold shows only the gRPC part. Fixed: "The gRPC part of the test, in order." The fold shows lines 1-3 and 7-16 of `traces/calls-in-order.txt`. The file's lines 4-6 and 17-18 are the SSH part, which the qubes-air report shows ("The SSH part of the test, in order: ..."). I didn't take "The gRPC calls in each run", because lines 2 and 3 are policy resolutions in dom0 (`qrexec-policy-exec`), not calls.
3. W4/T7, `grpc.md`, "The calls of dom0 don't need it either". Fixed with the critic's sentence. The paragraph now reads: "Line 164 allows dom0 to call the transport service on the relay directly, and line 163 says a menu sync needs that. In run 2 the test policy denied that direct call. The menu request from dom0 still resolved to the relay without that rule. For that request the run checked the policy resolution with `qrexec-policy-exec`, not a full menu sync." Run 2 has only that one request from dom0 (`calls-in-order.txt` line 3). ai-gateway/gemini/gemini-4-neon raised the same point.
4. The checker notices. Kept.
5. Title, opening, scope and the closing question. Kept.
6. Evidence placement. Kept.

Choice (a separate issue here, one question about a narrow PR, the dom0 decision left out): kept.

## ai-gateway/gemini/gemini-4-neon

1. W7/T2, "Without those lines" and "those rules" reach back past the parser sentence. Declined. "those lines" and "those rules" point to "the allow rules on lines 160-162", the only lines the paragraph proposes to remove. "line 165" is the one the paragraph keeps.
2. S6/W1, the fronted participle and "policy" twice. Declined, see Astra point 1.
3. The link on line 118 stops before line 119, which names `qubesair.RegisterRemoteVM`. Fixed in the issue fold and on `grpc.md`: both now link lines 118-119. Those two lines are one comment: "A: a caller may reach ANY RemoteVM — @tag:remote-zone is set on every one by qubesair.RegisterRemoteVM, so a newly provisioned qube is covered".
4. `grpc.md` line 152 (S6) and line 142 (T7/W7). Both fixed. Line 152 is split: "The agent opens it for any relay certificate when the remote runs Xpra. Its code comment says: "Any CA-signed Relay may open a GUI stream ... reached through dom0 policy on the local side" (...)". The checker no longer warns on it. For line 142, see Astra point 3. The follow-up sentence now names the check instead of starting with a bare "This".
5. Index line 36, W11. Declined. The index is shared with the qubes-air report, which is final at round 13 on this exact index. The sentence names the three transport scripts that a reader looks up in qubes-air.

Choice: kept.

## ai-gateway/gemini/gemini-4-carbon

1. W1/W7/T2, `grpc-policy.sls` isn't named in the visible prose. Declined. Paragraph 5's "Section B of the policy" links the file. The paragraph ends at "lines 160-162" of the same link, and the RemoteVM policy state is named as a separate file. A maintainer of this repository knows `grpc-policy.sls` by its section names, and the proof page names the file in the first line of its first section ("The rule").
2. T2/T3, the UnlockData and RekeyData sentence after the run-2 sentences. Declined, as for ai-gateway/gemini/gemini-4-neon in round 11 (point 2). It opens with its condition ("With the direct allow rules in place"), and runs 1 and 3 show the agent's refusal (lines 61-69 of each run log).
3. Title, tag, opening, defaults and agent limits. Kept.
4. Evidence placement, folds, proof link and dropped claims. Kept.
5. Root-cause references, narrow proposal, test-suite note and trailer. Kept.

Choice: kept.

## Checks

`style-check.txt`: 0 failures, 1 warning (the `Models used:` line). Proof page `grpc.md`: 0 failures, 1 warning (the `Models used:` line). Its one INFO S2 prompt (line 140) is the link inside the subject "The RemoteVM policy state". Proof index: unchanged since round 12.
