# Responses to council round 1 (plan), slchris/qubes-salt-config and slchris/qubes-air

Round: `/srv/lanes/council/COMMUNITY-SEC-DRAFT-slchris/round-1/` (3 valid critiques, 11 blocking points). Author: Claude Fable 5.2. The revised plan is `PLAN.md`; the plan the critics read is `PLAN-round-1.md`.

## GPT 6.3 Astra

Blocking:

1. "shown end to end with the v0.2.3 binaries" overstates. Accepted. The phrase is gone. Two checks made in this lane narrow the gap the critic names: the tested `qubes-air-agent` (sha256 `ce4a7cc0...`) is the file inside the release package whose hash `config.jinja:709` pins, and `relay-call` matches `config.jinja:665` (`own-check-release-binaries.txt`). The text still says the live run used a hand-written copy of the rules and agents inside the relay qube.
2. One proof folder would carry the earlier README's unsupported claims. Accepted, decision 9. The README is written fresh, the earlier one and the patches are not published, and each issue links its own page.
3. No expected result, no tested configuration, policy experiment and patch not told apart. Accepted, decisions 4.3 and 4.5. The text says "with those lines removed from the test policy", not "with the fix".
4. Model line placement. Accepted. `Models used:` comes just before `Written with AI assistance.`

Non-blocking:

1. "None exists and none is announced". Accepted: "Neither repository advertises a private reporting channel."
2. "Nothing is reported". Accepted: "The duplicate search found no report of either problem."
3. Posting order and the reciprocal link. Accepted, decision 2.
4. Ask about the SSH transport, don't ask the maintainer to confirm an observation. Accepted, decision 4.5.
5. A behavioural regression test. Accepted as a requirement for the PR lane (SUMMARY.md); the issue text only says a PR would come with a test.
6. Qualify the prose precedent. Accepted, decision 4 option B.
7. Explain the cause once, with permalinks. Accepted, with the change Gemini 4 Neon asks for: the qubes-air issue also carries one sentence of cause.
8. "Each report states its own test limits". Accepted, in Trade-offs.
9. Limits next to their observations; no remote execution over SSH was shown. Accepted, decision 7.
10. The fold includes the legitimate call and the restored policy. Accepted, decision 4.6.

## Claude Opus 5.5

Blocking:

1. Issue first leaves the fix waiting on a maintainer who has not answered outside issues. Out of scope for this lane, recorded as its own follow-up. Checked: qubes-air #2 to #6 (22 Jul 2026) are open with no reply. The lane brief asks for a report that offers a PR, and no patch exists yet that Claude Fable 5.2 wrote and that passed a three-run test, so "a PR follows" would promise work this lane cannot do. Decision 3 names PRs at once as the better end state, and SUMMARY.md asks an implementation lane to prepare both companion PRs without waiting for a reply.
2. Who writes the proof README, and with which corrections. Accepted, decision 9. The tracker has no earlier copy of the old folder (checked in the tracker checkout today), so nothing public needs a retraction.
3. The old drafts must be retired. Accepted, decision 10: both queue items are rewritten in place.

Non-blocking:

1. The evidence for two issues. Accepted, decision 2 restates it as precedent. One part is not taken over: the gRPC issue does not name qubes-air files to correct. The current `docs/grpc-transport-design.md` already says the remote has no second qrexec policy (line 22) and cites a relay rule only for SSHProxy (lines 158-160), which belongs to the SSH issue.
2. Cite #2 to #6 for the channel. Accepted, decision 1. The duplicate record lists them; #4 and #5 touch the same components and report other flaws.
3. Read the repository's `AGENTS.md`. Done; its test and gate rules are passed to the PR lane in decision 3.
4. Render the policy and compare. Accepted and done. `checks/rendered-policy-stock.txt` is what the state renders for one caller, and qrexec 4.3.15's own parser allows the direct call on it and refuses it once lines 160-162 are gone, while the call through the RemoteVM still resolves to the relay (`checks/policy-decisions-grpc.txt`).
5. Which limitation is visible. Accepted, decision 7.
6. A version clause. Accepted, decision 4.3.
7. Draft the titles. Accepted, decision 5. The suggested titles carry file names as a prefix; the norms file (`ISSUES.md` s. 3) and Gemini 4 Neon ask for none, so the drafts use the caller as subject.
8. Two fixed terms. Accepted: "the relay's gRPC transport service (`qubesair.GrpcProxy`)" once, then the service name; "a direct call" for a call addressed to the relay.
9. Quote the Chinese original with a gloss. Accepted, decision 4.2.
10. Line 164 in one clause. Accepted, decision 8.
11. Closing line and models from the records. Accepted. Counted today from `/srv/lanes/<lane>/out.jsonl`: the audit ran on Gemini 4 Neon (96 messages); the verifier on Claude Fable 5.2 (28, intake) and Gemini 4 Neon (37, the run and verdicts); the review on Claude Opus 5.5 (59).
12. All 12 qubes-air issues use headings. Noted in decision 4 option B; plain paragraphs stay, as all three critics choose.

## Gemini 4 Neon

Blocking:

1. The proof folder: fresh README, corrections, mapping, the test output, no internal terms. Accepted, decision 9. The test suite was re-run in this lane (141 of 141 both ways) and its output is in `checks/`. The script's probe codes and run labels are removed by a recorded mapping. One part is kept on purpose: the index states that KSM was off, because our proof rule requires every proof to say so; the issue texts and folds don't mention it.
2. The fix scope is 160-164 with the comments, not 160-162. Accepted, decision 8, which separates the bypass (160-162) from the harmless line 164 and lists the comments.
3. The visible-text contract. Accepted, decisions 4.1, 4.2, 4.3 and 7: no setting or service name in sentence 1, every slot of the grounds including what the attacker controls and on what system, one limitation sentence, versions limited to Qubes OS 4.3.2, qrexec 4.3.15 and the target commit or release.
4. The qubes-air issue needs its own cause sentence, and each fold only its own calls. Accepted, decisions 2 and 4.6.

Non-blocking:

1. The reason for issue first. Accepted, decision 3.
2. AI policy check and disclosure. Accepted. qubes-air `AGENTS.md` governs development by people and agents and has no rule on reports; qubes-salt-config has none. Both lines close each text.
3. Which call is the visible example. Accepted: the direct Exec call.
4. Full paths and permalinks. Accepted.
5. Title bounds. Accepted, decision 5; the SSH title claims only what the caller skips.
6. Two inaccuracies in the plan. Accepted, decision 2 and Trade-offs.
7. D0 defects in the plan. Accepted; the plan is rewritten in short sentences.

## Decision

All three critiques choose 1A, 2A and 4A. Two choose 3A; Claude Opus 5.5 wants PRs without waiting, which is recorded as a follow-up because this lane has no tested patch to send.
