# Responses to council round 7: EXP-U52-ver-qubes-air-sshproxy-bypass

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: clean (3 valid critiques, 0 blocking points), all three "ready after the non-blocking changes". The critic slot named anthropic/claude-fable-5-2 was answered by claude-opus-5-5, the model that made the round-7 edits, so the independent critiques of this round are those of openai/gpt-6.3-astra and ai-gateway/gemini/gemini-4-neon. The round-7 text is kept as `issue-round-7.md`.

Four points correct the scope of a claim, and one of them is an ambiguity my round-7 edit introduced. I took those four, each with the wording a critic gave or with wording that removes the claim, and declined the points that only reword a correct sentence. The same overstatement as Neon's point 1 was in the qubes-salt-config report and in the shared proof index, so both are corrected too, and that report gets its own confirmation round. Round 8 confirms the changes here.

## openai/gpt-6.3-astra

1. T7, proof page, "It denies every other service to a RemoteVM." Fixed with your wording: "It denies services that the preceding rules don't cover." The file allows Ping and Status before that line (lines 45 and 48).
2. T7, the run-2 summary, "Ping addressed to the RemoteVM works as before". Fixed with your wording: "Ping addressed to the RemoteVM still reaches the SSH transport".
3. Title and priority. Kept.
4. Opening and evidence. Kept.
5. Verification and scope. Kept.
6. Resolution. Kept.
7. Publication and disclosure. Kept; the substitutions are POSTING.md items 1 and 2.

## ai-gateway/gemini/gemini-4-neon

1. T7/W7, "It also had the gRPC rules of qubes-salt-config". Fixed: the test policy had only part of those rules, in a hand-written form, so the sentence now says "The test policy also had rules from the gRPC policy of qubes-salt-config, because the same runs tested both transports." The run-1 fold says "rules from the gRPC policy". Repeating "The test policy" answers the "It" part. The shared proof index said "one hand-written file with the rules of both policies" and the qubes-salt-config report "a hand-written test policy with the rules of both Qubes Air policies"; both now say "rules from".
2. The `TRACKER_SHA` and `SALT_CONFIG_ISSUE_URL` tokens. No change; POSTING.md items 1, 2 and 7.

## anthropic/claude-fable-5-2 slot (answered by claude-opus-5-5)

1. T7, "I expected dom0 to refuse the direct call." Declined: the comments of the file (lines 31-33 and 62-65) say line 68 is meant for the rewritten call, so a refused direct call is what the file intends, and the next sentence names the Exec rule that the direct call skips.
2. T2/S11, the second direct call. Declined: the sentence is the replacement that fixed the blocking point of round 5, where a call addressed to the relay was described as a call on the RemoteVM. The parser paragraph says that the shipped file denies `qubes.VMRootShell` addressed to a RemoteVM.
3. W9/W1, five terms for one thing. Declined: wording only. The title mirrors the title of the qubes-salt-config report, and "the SSH transport script" names the program on the relay that printed the output.
4. T3/S7, the short sentences of paragraph 2. Declined: wording only.
5. T2, a paragraph break before "The file describes the second lookup". Declined, as in round 6.
6. W7, "except that its last deny had only `work` as source" fits two denies. Fixed, in the issue and on the proof page: "with one change: the deny on line 71 had only `work` as source".
7. W4, "would need correcting". Declined: the last paragraph leaves the decision to the maintainer, and "would" says what follows once line 68 goes.
8. The cited lines. No change.

Choice (the `Security:` prefix, issue first, plain paragraphs): kept.

## Checks

`style-check.txt`: 0 failures, 2 warnings: the title prefix, which the repository's own security reports use (issues #2 to #5), and the long `Models used:` line. Proof page `ssh.md` and proof index: 0 failures.
