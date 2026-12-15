# Responses to council round 2: EXP-U52-ver-qubes-salt-config-grpcproxy-bypass

Text author: Claude Fable 5.2. After a model switch at 18:47 UTC, Claude Opus 5.5 made one edit to it: "both test agents" became "the test agents" in the setup paragraph. These responses are by Opus 5.5. Critics: openai/gpt-6.3-astra, anthropic/claude-opus-5-5, ai-gateway/gemini/gemini-4-neon. References are to the round-3 text.

## openai/gpt-6.3-astra

Blocking
1. The opening fails the security-grounds check. Fixed. Paragraph 1 opens with "A compromised qube on the list of allowed RemoteVM callers", says what it can do and how, names the dom0 prompt it skips, gives the precondition and says what I reproduced. The checker exits 0 (`style-check.txt`).
2. Live test policy conflated with the rendered policy. Fixed. The setup paragraph says the live run used a hand-written copy of the rules, with the agents inside the relay qube and a listener in place of Xpra. "asks first" is gone. Paragraph 1 cites the policy line that sets Exec to `ask`, and the proof page shows the parser result on the rendered policy.
3. StartApp exceeds the scope. Fixed: removed. The visible claim covers Exec, FileCopy and the desktop socket. The trace headers are now plain descriptions of each call. The case of the second RemoteVM appears only in the fold, where one sentence says the test policy has no rule for it, and on the proof page, which adds that every real RemoteVM carries the tag.
4. Evidence references unfinished; the fold was an excerpt. Fixed. Three folds hold the complete gRPC sections of each run, with the test policy that was active. The proof link carries one token, `TRACKER_SHA`, which the judge fills when the folder is published (`POSTING.md`, PROOF-RULES.md step 5). The sibling sentence is gone from this issue.

Non-blocking
1. Name gRPC in the title. Accepted: "Allowed callers can bypass RemoteVM policy via the relay gRPC service [sec:mid]".
2. Heavy subject and unclear pronoun. Accepted: "It addresses its call to the relay instead of the RemoteVM and names the RemoteVM and the service in the argument."
3. S11 in the policy quote. Accepted: the link sits on "because it runs a command on the remote".
4. "This matters once" and "The defaults have neither". Accepted: both preconditions are named, and the desktop guide is linked as the documented non-default setup.
5. The "Shown:" sentence. Accepted: versions are in the setup paragraph, one sentence says what I reproduced, and the qualification about the listener is in the setup paragraph.
6. Setup and "The run made this call". Accepted: roles and versions are separate, and "In `work`:" introduces the command.
7. The sentence after removal. Accepted: two sentences, at most two identifiers each.
8. Cause and fix carry too much navigation. Partly accepted. The policy permalink, the single-lookup explanation and the two qrexec links stay, so the issue stands alone, which a critic of the sibling report asked for. The SSH comparison is gone from this issue.
9. The line 164 claim. Changed rather than dropped, because two other critics asked for a decision on it: "Lines 163-164 can also go: the calls of dom0 itself resolve through the RemoteVM without them." Evidence: the parser run on the rendered policy without lines 160-164 (`checks/policy-decisions-grpc.txt`, third block) still resolves the `qubes.GetAppmenus` call of dom0 to the relay, and so did the live run 2. The proof page says that this is a policy resolution, not a full menu sync.
10. "141 tests". Accepted: "The existing tests pass with and without the lines." The count is on the proof page.
11. The offer. Accepted: "Should I open a PR with the deletion and that test?"
12. Folds, proof link, disclosure. Kept.

Choice (separate cross-linked issues, issue first, plain paragraphs): as the text.

## anthropic/claude-opus-5-5

Blocking
1. StartApp. Fixed, as Astra 3.
2. The agent-side limit was missing. Fixed: "The agent keeps its own limits: it runs only the programs on its Exec allow list, and in the test it refused UnlockData and RekeyData, which it keeps for the console." The setup says Exec was enabled for `/usr/bin/id`.

Non-blocking
1. The second RemoteVM. Accepted: out of the visible text, explained in the fold and on the proof page.
2. Verification three times. Accepted: one sentence on the reproduction, the example with its run-2 result, and in the fix paragraph only the parser check of the deletion and the test suite.
3. Three limitation sentences. Accepted: one sentence in the setup paragraph names the hand-written rules, the agents inside the relay qube and the listener. The defaults sentence stays as a precondition.
4. Line 164 undecided. Accepted, with the wording you proposed and the evidence named in Astra 9.
5. Point to the existing test harness. Accepted: "A regression case fits the two existing policy tests, `tests/test_qubesair_policy.py` and `tests/check_desktop_policy_parser.py`."
6. Cite `[C1]`. Accepted: "Its comment marks that as open, in note `[C1]` on line 158."
7. Near-identical titles. Accepted: each names its transport.
8. Literal placeholders. Accepted: no sibling line here; the qubes-air report links back to this one, and the judge fills its URL after posting this one first.
9. to 13. The D0 rewrites. Accepted in substance: short subject for the grounds, "It addresses its call to the relay", no frame before the reproduction sentence, at most two identifiers per sentence, no possessive on a program, a direct question.

Choice (post now, send the PR without waiting): partly. The issue asks one direct question about a PR. A PR needs a patch written by Claude Fable 5.2 and its own three-run test, which is outside this writer lane; SUMMARY.md records it as a follow-up and notes your argument that the maintainer has not answered outside issues for months.

## ai-gateway/gemini/gemini-4-neon

Blocking
1. `security-grounds` FAIL and two paragraphs repeating each other. Fixed: one opening paragraph, no label, no code name in sentence 1.
2. Wrong line numbers in the fix. Fixed: "The comments on lines 12 and 157-159 describe the second lookup and would go too, and the group count on line 9 would change. Lines 163-164 can also go". Line 165 stays.
3. StartApp. Fixed, as Astra 3.

Non-blocking
1. Four D0 warnings. Fixed: the checker reports none.
2. Possessives, "We", light verb, anaphora, test count. Fixed.
3. Heavy subjects, narration, labels, missing setup fact, "both agents". Fixed: the setup names Exec enabled for `/usr/bin/id`, the labels are gone, and "both test agents" is now "the test agents".
4. Two limitation sentences. Fixed: one sentence.
5. Expected skipped why a direct call should be refused. Fixed: "I expected dom0 to refuse a call that names the relay itself, so that Exec reaches an agent only through the RemoteVM, where dom0 asks."
6. Title length and terms. Accepted: 69 characters before the tag, names gRPC, says "bypass".
7. Line 1271 missing from the daemon link. Fixed: the link covers lines 1203-1271.
8. Placeholders and posting order. Accepted, as Opus 8.

Choice (1A, 2A, 3A now with 3B to follow, 4A): as the text, with the PR follow-up recorded in SUMMARY.md.
