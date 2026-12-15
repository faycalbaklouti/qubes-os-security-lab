# Responses to council round 2: EXP-U52-ver-qubes-air-sshproxy-bypass

Text author: Claude Fable 5.2; Claude Opus 5.5 made no change to this text after the model switch at 18:47 UTC. These responses are by Opus 5.5. Critics: openai/gpt-6.3-astra, anthropic/claude-opus-5-5, ai-gateway/gemini/gemini-4-neon. References are to the round-3 text.

## openai/gpt-6.3-astra

Blocking
1. The grounds were outside the opening paragraph. Fixed. Paragraph 1 opens with "A compromised local qube tagged for remote work", says what it chooses, that dom0 allows the call without a prompt even for services it denies through the RemoteVM, names the policy file and the boundary its header states, gives the precondition and says what I reproduced and where it stopped. The checker exits 0 (`style-check.txt`).
2. Live test and shipped policy confused. Fixed. The setup says "dom0 used a hand-written test policy with the rules of this file for RemoteVMs and the relay, not the file itself." Line 68 is named only for the shipped file and the parser check. The live result says "Without the direct allow rule in the test policy", and the fold summaries say "direct allow rules".
3. Expected conflated two decisions. Fixed: "I expected dom0 to refuse the direct call, so that Exec reaches the transport only through the RemoteVM, where dom0 asks."
4. `SIBLING_URL` and `PROOF_URL`. Fixed in form: `SALT_CONFIG_ISSUE_URL` is the URL of the qubes-salt-config report, which the judge posts first; `TRACKER_SHA` is the commit of the published proof folder (`POSTING.md`). The two qrexec permalinks are now in this issue, so it stands on its own.

Non-blocking
1. Name the transport in the title. Accepted: "A remote-work qube can bypass RemoteVM policy via the relay SSH service [sec:low]" (71 characters before the tag).
2. "Any RemoteVM and any service". Accepted: "choose the RemoteVM and the service in the argument".
3. Name the policy at first reference; the bilingual quotation. Accepted: the path is named in paragraph 1, and the link to line 22 sits on the English words "the only trusted authorization decision point".
4. The readme sentence. Accepted: "The readme now sends installs to qubes-salt-config, and the SSH policy there has no such rule", with the readme link.
5. "The run made these calls" and "The run printed". Accepted: "In `work`:" and "The call printed:", then one sentence that explains the stub marker.
6. Visible examples repeat the fold. Accepted: one call and its output are visible, the second case is one sentence, and all three runs are folded.
7. Cause with several references. Partly accepted: line 68, the two-layer comments, `[C1]` and the two qrexec links stay, because without them the issue does not stand on its own.
8. The fix mixes remedy and documentation. Kept as short sentences, because two other critics asked for the exact locations: the maintainer needs to know that two documents cite line 68 and would go stale.
9. The conditional offer. Accepted: "Do you plan to keep it?"
10. Separate reports, plain paragraphs. Kept.
11. Disclosure. Kept; the model line comes from the lane and council records.

Choice (separate issues, issue first, leave keeping or removing SSH to the maintainer): as the text.

## anthropic/claude-opus-5-5

Blocking
1. The issue did not say which policy the live run used. Fixed, as Astra 2.

Non-blocking
1. Title without SSH. Accepted.
2. Only the prompt was mentioned. Accepted: "dom0 allows that call without a prompt, also for services it denies when they are addressed to the RemoteVM", and the `qubes.VMRootShell` case is one sentence after the example.
3. W11 in the bypass sentence. Accepted.
4. The readme sentence. Accepted, with the link to lines 109-110.
5. Expected did not follow. Considered. The expectation is about the direct call, which the fix refuses; through the RemoteVM the file asks for Exec and denies the rest, and the sentence says so.
6. S11 in the `[C1]` sentence. Accepted: split, and the note is described precisely as leaving open which source dom0 uses.
7. Fix scope. Accepted: comments on lines 31-33, 62-65 and 70; both documents named with links; lines 27-30 untouched.
8. W12 on the parser and the regression result. Accepted: "I checked the deletion with the policy parser of qrexec 4.3.15 on the shipped file. Without line 68 it refuses both direct calls, and calls addressed to a RemoteVM resolve as before."
9. One direct question. Accepted, with the question Astra proposed, because whether to keep the transport decides whether a PR is wanted at all.
10. The fold summaries said "line". Accepted.
11. The Chinese quote. Replaced by an English link text, as Astra 3; the original line is one click away.
12. Check before posting. In `POSTING.md`.

Choice (2A, 3A, 4A; sec:low): as the text.

## ai-gateway/gemini/gemini-4-neon

Blocking
1. `security-grounds` FAIL. Fixed, as Astra 1.
2. Evidence-tier conflation. Fixed, as Astra 2.
3. The file path was not visible. Fixed: named in paragraph 1.
4. Fix scope. Fixed: the deny on line 71 stays; comments on lines 31-33, 62-65 and 70; both documents named.
5. D0 warnings. Fixed: the checker reports none.

Non-blocking
1. Title. Accepted.
2. The setup omitted the two RemoteVMs. `remote-dev1` is introduced in the setup; `remote-dev2` appears in the sentence about the second case and in the fold.
3. Expected. Accepted, as Astra 3.
4. `[C1]`, the qrexec permalinks, the placeholders. Accepted.
5. Light verb, personified file, the positive parser result. Accepted.

Choice (1A, 2A, 3A, 4A): as the text.
