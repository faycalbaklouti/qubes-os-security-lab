# Responses to council round 8: EXP-U52-ver-qubes-salt-config-grpcproxy-bypass

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: clean (3 valid critiques, 0 blocking points). ai-gateway/gemini/gemini-4-neon: ready. openai/gpt-6.3-astra and the slot named anthropic/claude-fable-5-2, answered by claude-opus-5-5: ready after the non-blocking changes. The independent critiques are those of openai/gpt-6.3-astra and ai-gateway/gemini/gemini-4-neon. The round-8 text is kept as `issue-round-8.md`.

Three points correct a claim. I took those three and declined the points that only reword a correct sentence. Round 9 confirms them.

## openai/gpt-6.3-astra

1. T7, "with rules from both Qubes Air policies". Kept, as you say.
2. W4/T7, proof index, "makes the same decisions as the hand-written test policy". Fixed with your wording: "agrees with the hand-written test policy on the cases compared".
3. Title, opening and priority. Kept.
4. Scope and omissions. Kept.
5. Evidence placement. Kept.
6. S2, "Deleting the allow rules on lines 160-162 closes the bypass, and the deny on line 165 stays." Declined: wording only, and the checker reports it only as a low-level prompt.
7. W7/S3, "It can also reach" and "The default configuration isn't affected". Kept, as you say.
8. Disclosure. Kept.
9. Posting prerequisites. Kept; POSTING.md item 1.

## ai-gateway/gemini/gemini-4-neon

1. W7, "It can also reach the desktop socket". Declined: "It" is the subject of the sentence before, the compromised qube, as openai/gpt-6.3-astra notes.
2. W7, "which source qube it would see" in the sentence on note `[C1]`. Declined: wording only; the note is about the source that dom0 would see, and the sentence before names dom0.
3. S2, the sentence on deleting lines 160-162. Declined, as point 6 above.
4. T7, the desktop guide sentence and its link. Fixed: the sentence now begins "The [example in the desktop guide]", and the link covers lines 30-39, so it includes the snippet that adds the grant.
5. Posting steps. Kept; POSTING.md items 1, 6 and 7.

## anthropic/claude-fable-5-2 slot (answered by claude-opus-5-5)

1. The round-8 wording on the test policy. No change.
2. T7, "The test agent ran inside `relay`". Fixed with your wording: "Two test agents, one per RemoteVM, ran inside `relay`, each with Exec enabled for `/usr/bin/id` and FileCopy for one test directory." The proof index lists the two agents, and the run-1 fold shows the second one.
3. W7, "There the policy defaults Exec to `ask`". Declined: "There" refers to calls through the RemoteVM, which the sentence before names.
4. S2, the sentence on deleting lines 160-162. Declined, as above.
5. The run-2 test policy. No change; the proof page keeps the sentence that names the parser run as the evidence for the exact deletion.
6. Length. No change.

## Checks

`style-check.txt`: 0 failures, 1 warning (the `Models used:` line). Proof page `grpc.md`: unchanged, 0 failures. Proof index: 0 failures.
