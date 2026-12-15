# Responses to council round 4: EXP-U52-ver-qubes-salt-config-grpcproxy-bypass

Writer: Claude Opus 5.5 (after the model switch at 18:47 UTC), revising Claude Fable 5.2's text. Critics of round 4: openai/gpt-6.3-astra (0 blocking, ready after non-blocking changes), ai-gateway/gemini/gemini-4-neon (0 blocking, ready after non-blocking changes), anthropic/claude-fable-5-2 (1 blocking). Round 4 was the last regular round, so the revised text goes to one arbiter round (round 5) with a question about the open point, as the council skill prescribes.

## anthropic/claude-fable-5-2

Blocking
1. "a hand-written copy of the rules of `08470ce`" misdescribes the test policy. Fixed with the index's own wording: "dom0 had a hand-written test policy with the rules of both Qubes Air policies, which uses tags for the caller and the relay." The fold shows that policy in full.

Non-blocking
1. Norm files. Noted; the text follows the repository's own record.
2. Decisions to keep. Kept.
3. Facts checked. Noted.
4. The default verdict. Fixed with your sentence: "The default configuration isn't affected: the console is the only caller, and Exec and FileCopy are off on the agent."
5. The desktop guide sentence. Fixed with your rewrite: the guide "adds a second caller and grants it the desktop of one RemoteVM. A direct call needs no grant, so that caller isn't limited to the granted desktop."
6. "No grants means deny" as the source. Not added; the guide's example lines stay linked, and the sentence above states the limit that the direct call bypasses. One more link in that paragraph would make it heavier without a new fact.
7. The bridge sentence. Fixed with your wording: "On the rendered policy, the policy parser of qrexec 4.3.15 allows the direct call. Without those lines the parser refuses it, and calls addressed to a RemoteVM resolve the same either way."
8. The closing question versus sending the PR. Kept as a question. No patch exists yet; a PR needs a patch written by Claude Fable 5.2 in an implementation lane and its own three-run test. SUMMARY.md records the follow-up and the reasons for not waiting long.
9. The grounds sentence in the precondition paragraph. Fixed: the `ask` default and its reason moved into the expectation sentence.
10. S7. Fixed: two sentences.
11. One name for the service. Fixed: "the gRPC transport service of the relay (`qubesair.GrpcProxy`)" in paragraph 1.
12. "the desktop socket of the remote". Fixed: "of that RemoteVM".
13. Two pronouns. Fixed: "which source qube it would see", "runs that service on the relay".
14. Split phrasal verb. Fixed: "look up the rewritten call".
15. Tautology. Fixed: "The qube `work` was an allowed caller."
16. Diff narration. Fixed: the comment sentence is gone; the deny sentence stays in one clause because it tells the maintainer what remains.
17. FileCopy directories on the proof page. Fixed: `agent_filecopy_roots` (config.jinja line 719) is on `grpc.md`.
18. The relay UUID. Fixed: the index says the UUID is left as printed.
19. to 22. Plain paragraphs, three folds, style-check items, tag and title, posting gate. Kept as you advised.

## openai/gpt-6.3-astra

1. Title and priority. Kept.
2. Split the two effects. Fixed.
3. Preconditions. Fixed in two sentences (Fable 10), with the default verdict.
4. "any CA-signed relay certificate". Fixed.
5. Setup subject. Fixed as Fable 15.
6. Expected and actual. Kept.
7. The `[C1]` sentence. Fixed: "Note `[C1]` on line 158 assumes that second lookup and leaves open only which source qube it would see." The proof page uses the same wording.
8. Test coverage. Fixed with your wording, on the page too.
9. Fix scope. Kept: lines 160-162 only.
10. Fold summaries. Fixed: "Exec, FileCopy and the desktop socket succeed" and "the same three results return".
11. Proof link and disclosure. As `POSTING.md`.

## ai-gateway/gemini/gemini-4-neon

1. FileCopy in the setup. Fixed: "with Exec enabled for `/usr/bin/id` and FileCopy for one test directory".
2. Plural agents. Fixed: "The test agent ran inside `relay`"; the second agent appears only in the folds, with the second RemoteVM.
3. Tense and forward reference. Fixed: paragraph 2 states the console-only services as an agent limit in the present tense; the observed refusal moved to the run-2 paragraph.
4. The guide phrasing and the FileCopy `ask` default. The guide sentence is fixed as Fable 5. The FileCopy default is not added to the visible text: the expectation sentence is about Exec, which is the visible example.
5. Pronouns. Fixed as Fable 13, and "The qube addresses its call ..." in paragraph 1.
6. Heavy subject and repeated noun. Fixed: the section link sits on the subject's words, and "The qube `work`".
7. Singular and plural. Fixed: "direct allow rules" and "the allow rules on lines 160-162"; the comment sentence that could sweep in line 163 is gone.
8. The FileCopy reference on the proof page. Fixed as Fable 17.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line.
