# Responses to council round 3: EXP-U52-ver-qubes-air-sshproxy-bypass

Writer: Claude Opus 5.5 (ai-gateway-anthropic route). Result: clean (3 valid critiques, 0 blocking points). ai-gateway/gemini/gemini-4-neon, anthropic/claude-fable-5-2 and ai-gateway/gemini/gemini-4-carbon: ready after the non-blocking changes. openai/gpt-6.3-astra returned no review in this attempt; its critique of the stalled first attempt is answered in RESPONSES-round-3-stalled.md.

Three of the non-blocking points were factual (the contents of the test policy, the parser result on the shipped file, and who printed the `EXIT` line), so I applied them and the wording points and run round 4. Round 4 is still within the four regular rounds.

## anthropic/claude-fable-5-2

1. The test policy was described as less than it is: the folds show gRPC rules. Fixed: "dom0 used a hand-written test policy, not the file itself. It had the rules of this file for RemoteVMs and the relay, and the gRPC rules of qubes-salt-config, because the same runs tested both transports." The first fold says the same.
2. The parser result on the shipped file wasn't in the visible text. Fixed: "On the shipped file, the policy parser of qrexec 4.3.15 allows both direct calls. It refuses both once line 68 is removed, and its decisions for Ping, Exec and `qubes.VMRootShell` addressed to `remote-dev1` stay the same."
3. Optional `qubes.VMRootShell` comparison. Not added: the parser input tags `remote-dev2` with `remote-zone` while the live run didn't, and the clause would need that caveat.
4. W7 "The rule is in". Fixed: "The rule that allows it is in".
5. W7 "Its". Fixed: "directs users to qubes-salt-config, and the SSH policy there has no such rule."
6. T2, counts before their introduction. Fixed: "two direct calls reached the SSH transport script on the relay"; "The test ran three times. In runs 1 and 3 both direct calls reached the stub."
7. W7/T3 "the same correction". Fixed: "describe the second lookup and would need correcting."
8. W6 and the link text. Fixed: "But qrexec 4.3 checks the policy once ..." and "[the policy answer]".
9. W9 three words for one thing. Fixed: "dom0 allows that call without a prompt, while Exec addressed to the RemoteVM gets one."
10. T4. Fixed: "Do you plan to keep it? If so, line 68 should go."
11. Don't split the first paragraph. Kept as one paragraph.
12. The model line. Fixed: the review list names Claude Fable 5.2 and Gemini 4 Carbon too.
13. Permalinks checked. No change.

## ai-gateway/gemini/gemini-4-neon

1. "both direct calls of the test" before the second call. Fixed, as Fable 6.
2. "the three calls addressed to `remote-dev1`". Fixed: the three services are named.
3. Run numbers before they're introduced, and the plural rules. Fixed: "The test ran three times." and "without the direct allow rules".
4. Dense opening, repetitions. The first paragraph stays one paragraph (the mechanical grounds check needs the four grounds in it, as Fable noted). The repetitions in later paragraphs are shortened where they were flagged.
5. Heavy subjects. Fixed for the second call ("The test also made a direct call for `qubes.VMRootShell` on another RemoteVM, and that call reached the stub too.") and the comment list; the opening subject stays, because it names the attacker.
6. W2 "needs a confirmation", S9 "there", the relay's name, line 71 and `dom0`, the title length. Fixed: "gets one"; "The `ssh` in the relay qube was a stub"; "behind the relay qube `relay`"; "refuses every direct call from a qube". The title is 71 characters before the tag; the 70-character figure is a reference value, so it stays.
7. Posting steps. As POSTING.md.

## ai-gateway/gemini/gemini-4-carbon

1. and 2. Unexplained counts. Fixed, as Neon 1 and 2.
3. Heavy opening subject and "It". Fixed: "The qube controls the argument of its own call".
4. W2. Fixed, as Neon 6.
5. W7 "Its". Fixed, as Fable 5.
6. S9 "there". Fixed, as Neon 6.
7. The transport of `remote-dev1`. Added: "Its transport was the SSH service." The run log shows the Ping call to `remote-dev1` going through `qubesair.SSHProxy`.
8. "The call printed:" before the `EXIT` line. Fixed: "The call printed the following, and the test script added the `EXIT` line:".
9. Heavy subject for the second call. Fixed, as Neon 5.
10. "It takes the rewritten service name" and the `qrexec-daemon.c` range. Fixed: "The qrexec daemon takes ..." and lines 1203-1277.
11. The comment list and the line numbers in the two documents. The subject is shortened; the documents are linked where they cite line 68, which is what the maintainer would edit.

## Checks

`style-check.txt`: 0 failures, 2 warnings (W11 on the setup sentence that names the RemoteVM, its tag and the relay; S6 on the `Models used:` line).
