# Responses to council round 12 (incomplete): EXP-U52-ver-qubes-salt-config-grpcproxy-bypass

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: incomplete (1 valid critique, 0 blocking points). openai/gpt-6.3-astra: ready after the non-blocking changes. ai-gateway/gemini/gemini-4-neon returned an empty answer, and ai-gateway/gemini/gemini-4-carbon stopped after its opening line. Both routes answered a test request at about 14:35 UTC. The round doesn't count, and round 12 runs again on the revised text. The text this round saw is kept as `issue-round-12-incomplete.md`.

## openai/gpt-6.3-astra

1. W4/S2, "A compromised qube that may call RemoteVMs": "may" could read as possibility. Fixed, but not with the critic's phrase: "A compromised qube allowed to call RemoteVMs can run Exec and FileCopy ...". "With permission to call RemoteVMs" would make the subject eight words long, the S2 limit. "allowed" is also the project's own word: the setting is `allowed_callers`, and the next paragraph says "an allowed caller".
2. T7, "In a real deployment every RemoteVM carries the `remote-zone` tag" called a universal claim the test record doesn't establish. Kept, because it is the maintainer's own statement and his code does it. Line 118 of `grpc-policy.sls` says "@tag:remote-zone is set on every one". `qubesair.RegisterRemoteVM` adds the tag (lines 104-108), and so does qubes-air's `create-remotevm.sh` (lines 119-120). To make it checkable, fold 1 of the issue and `grpc.md` now link line 118.
3. S6/T6, the change is stated twice, in the proposal and in the question. Declined. The question names the change because the same critic asked for that in round 11, so a maintainer can answer it without rereading. The proposal sentence also says what stays (the deny on line 165), and the question doesn't.
4. T7, saying where the evidence changes from live to offline. Fixed, with the decision kept in the same sentence: "Run offline on the rendered policy, the policy parser of qrexec 4.3.15 allows the direct call." The critic's sentence ("I also checked the rendered policy offline with the qrexec 4.3.15 parser.") would leave out the decision, or need one more sentence for it.
5. Evidence placement. Kept.
6. Disclosure and proof link. Kept; POSTING.md item 1.

Choice (a separate issue here, one question about a narrow PR, the dom0 decision left out): kept.

## Checks

`style-check.txt`: 0 failures, 1 warning (the `Models used:` line). Proof page `grpc.md`: 0 failures, 2 warnings (line 152 and the `Models used:` line).
