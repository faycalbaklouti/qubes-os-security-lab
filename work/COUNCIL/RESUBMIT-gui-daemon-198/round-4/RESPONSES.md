# Responses, council RESUBMIT-gui-daemon-198, round 4 (patch)

Written by Claude Fable 5.2 on 14 Dec 2026. Round result: clean (GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2; 0 blocking points). The round judged commit 7395373 (tree 8d6de2cc280870e02e35d5451f28c1c491e15bbf). The answers below changed the commit message only: commit a6e4c06, same tree. `git diff --shortstat origin/main` before and after: 2 files, 41 insertions, 33 deletions.

Outcomes: (a) fixed in the owner, (b) fixed with a new branch, (c) out of scope as a tracker note, (d) rejected with the reason.

## GPT 6.3 Astra

1. `-b` and `-n` help lines say "block on vchan I/O". (d) for this commit: the strings are user-facing names that nobody asked to change (C3.3), and two of three critics say to leave them. The PR text asks once whether they should change (FACTS, question 1).
2. `paplay` exit 124 only shows that the command was still running. Accepted: the result is narrowed. The proof page says that `paplay` in the qube ran for its 3 s without an error and that pacat-simple-vchan stayed connected; it doesn't claim that the samples reached the sink.
3. "the queue empties as fast as the qube reads". (a) in the message: "vchan_rec_callback() sends as much of it as fits when the qube reads".
4. "4 MiB with PipeWire". (a): "4 MiB in the PipeWire setup tested, about 24 s".
5. Paragraph 1 repeats the consequence. (a): the last clause is gone; "misses the QubesDB change".
6. "so that no vchan call waits for the qube" is too wide. (a): "so that a playback read can't stall the main loop either". The playback case is from reading libxenvchan (io.c 330-345), not from a run; FACTS says so.
7. Python microphone tests, legacy agent, `qubes.tests.integ.audio`. The Python tests: 9 of 9 pass on `main` and on the revision (`logs/pytest-mic.log`). The legacy ring sizes: run with the test program (see Fable 6). `qubes.tests.integ.audio` was not run; FACTS lists it under not covered.

## Gemini 4 Neon

1. A zero-length playback read logs "disconnected" and reconnects. (d), as the critic recommends: no new untested branch (C3.8); the path needs a qube that breaks the protocol, and reconnecting is a safe result.
2. Comma and repeated "recorded audio" in sentence 1, two referents for "it". (a): paragraph 1 rewritten.
3. Help text. Same as GPT 1.

## Claude Fable 5.2

1. "the queue" before it is introduced. (a): "The rest waits in the recording stream's queue, and vchan_rec_callback() sends as much of it as fits when the qube reads."
2. Claim wider than the evidence about discarding. (a): "still discards nothing while that queue has room ... audio recorded while it is full is lost. So after a long stall the qube first gets that old audio." The comparison with `main` (608,256 bytes against 4,777,984 in the 35 s run) is in FACTS for the PR text, not in the message.
3. Two referents and three propositions in one sentence. (a), with GPT 5.
4. Amend the message only. Done: tree 8d6de2cc unchanged.
5. Help lines. Same as GPT 1.
6. PulseAudio agent with its 8192-byte record ring. Partly done: the test program now serves the record vchan with the legacy sizes (`PA_GUEST_RINGS=legacy`), and the detach, slow-reader and triangle-wave cases ran with them on `main`, the revision and `main` again (`logs/t198h.log`). The real `pulseaudio-qubes` module was not installed; FACTS names it as the one untested item.
7. Smaller maxlength. Not changed here (C3.8); the number is in the message and FACTS has the question for the PR text (question 2).
8. Command flood delaying the QubesDB watch, present on `main`. (c): TRACKER-NOTES.md; one clause in FACTS.
9. Header comment word order. (d): no tree change for a nit; the critic says the same.

## Choice

All three choose the plan's option B with the playback flag, which is the commit.
