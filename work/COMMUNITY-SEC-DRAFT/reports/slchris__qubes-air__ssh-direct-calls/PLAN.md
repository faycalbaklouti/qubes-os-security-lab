# Plan: security reports for slchris/qubes-salt-config and slchris/qubes-air

Revised after council round 1. `RESPONSES-round-1.md` answers each point. The first version is `PLAN-round-1.md`.

## Problem

Both Qubes Air policies allow a local qube that may use RemoteVMs to call the relay's transport service itself. dom0 then never applies the prompt and the per-target rules that it applies to a call addressed to a RemoteVM.

- qubes-salt-config `08470ce`, `salt/mgmt/remotevm/grpc-policy.sls:160-162`, `qubesair.GrpcProxy`: sec:mid. A run on Qubes OS 4.3.2 with the released v0.2.3 `relay-call` and agent showed four direct calls reaching the agents.
- qubes-air `0fc61e9`, `dom0-scripts/policy.d/30-qubes-air.policy:68`, `qubesair.SSHProxy`: sec:low. The same run showed two direct calls reaching the relay's SSH transport, where a stub stood in for `ssh`.

The duplicate search found no report of either problem in the two repositories, in our submissions list or in the judge queue. The queued drafts are older than the cross-family review, which lowered the SSH finding to low and removed three claims.

## Decisions

1. Channel: public GitHub issues (A). Neither repository advertises a private reporting channel: no SECURITY.md, private vulnerability reporting off. Outside security reports in qubes-air are public issues (#2 to #6, filed 22 Jul 2026, open, no reply). Option B, waiting for a private channel, has nothing to wait for.
2. Number and place: two issues, each in the repository where its fix lands (A).
   - The qubes-salt-config issue explains the cause in full.
   - The qubes-air issue states the cause in one sentence, has its own grounds and example, and links the first issue for the qrexec references.
   - Option B is one issue in qubes-air naming both files. It files the sec:mid finding away from the repository that has the bug.
   - Option C is both issues in qubes-air, where all 12 existing issues are. qubes-salt-config has 92 PRs and no issue, but issues are enabled there, and the readme of qubes-air calls it the only source for the Qubes-side states.
   - Evidence for A: the maintainer pairs changes across the two repositories as items that link each other (PRs qubes-air #90 and qubes-salt-config #3), and he writes one issue per work item (qubes-air #114 to #120, which name their dependencies in prose). These are precedents, not a rule.
   - Order: the judge posts the qubes-salt-config issue, puts its URL into the qubes-air issue, posts that, then adds the qubes-air URL to the first issue with one in-place edit.
3. Issue first, PR offered (A). No patch exists that Claude Fable 5.2 wrote and that passed a three-run test, so an issue is what can go out now. Option B, PRs at once, is the better end state: outside issues here have had no reply for five months, and the maintainer acts through PRs. SUMMARY.md records that as a follow-up for an implementation lane, which also has to follow `AGENTS.md` of qubes-air (test first, a negative test at the security boundary, `make pre-commit`, `make audit`).
4. Shape: plain English paragraphs, no headings (A).
   1. What a qube can do. Sentence 1 has no file, service or setting name.
   2. `Security grounds:` the attacker and what it controls, the project's own statement about where authorization lives (the Chinese original with an English gloss, linked), the precondition with the defaults that limit it, then `Shown:` and on what.
   3. Versions in one clause. The direct call as the run made it. One sentence of expected behaviour. At most six verbatim output lines, with the refusal after the allow lines were removed.
   4. Cause: dom0 asks the policy once and runs the rewritten service on the relay. Permalinks to qrexec v4.3.15 and to the maintainer's own sentence in `salt/mgmt/remotevm/policy.sls:8-10`.
   5. Fix direction, what was tested and how, one limitation sentence, the PR offer. The qubes-air issue asks one question: delete the SSH transport or keep it.
   6. One fold with this repository's own calls from the three runs, including the legitimate call that still works. One link to this issue's proof page.
   7. `Models used: ...`, then `Written with AI assistance.`
   - Option B is the `##` headings that all 12 issues in qubes-air use. The maintainer's own are work plans with acceptance criteria; an outside reporter should not write those for him. His PR texts (#90, #3, #8, #9) are plain paragraphs.
5. Titles, about 70 characters before the tag, the caller as subject, no file or setting name:
   - `An allowed caller can skip the RemoteVM prompt by calling the relay's gRPC transport directly [sec:mid]`
   - `A remote-work qube can skip the RemoteVM prompt by calling the relay's SSH transport directly [sec:low]`
6. Dropped claims: that the bypass runs `qubesair.UnlockData` or `qubesair.RekeyData` (the agent refuses them); the `qubesair.ConnectTCP` remark (intended design); "zone tags"; "shown end to end"; anything about `qubes.StartApp`, `qubesair.Deploy` or the bootstrap services (not run); the remarks about the SSHProxy script's argument handling (not security).
7. Limits to state. gRPC issue: the defaults leave Exec, FileCopy and the desktop off, a test listener stood in for Xpra (inside `Shown:`), and one sentence says the live run used a hand-written copy of the rules with both agents inside the relay qube. SSH issue: a stub stood in for `ssh`, so nothing ran on a remote host, and the readme no longer lists the script that installs this file as the install path.
8. Scope of the fix. gRPC: lines 160-162 are the bypass. Line 164 (`@adminvm`) is never matched by a legitimate call either and is harmless. The comments on lines 11-12 and 157-159 describe the wrong assumption. The deny on line 165 stays. SSH: line 68, the comments on lines 27-33 and 62-65, note `[C1]` on lines 153-154, and `docs/grpc-transport-design.md:158-160`, which cites line 68.
9. Evidence: one proof folder, written fresh by Claude Fable 5.2, with an index and one page per issue. It holds the run log under role names without the script's probe codes, the policy that the Salt state renders for one caller, the decisions of qrexec 4.3.15's own parser on that rendered policy and on the shipped SSH policy (both run in this lane), the test-suite run (141 of 141, with and without lines 160-162), and the check that the tested binaries are the released ones. KSM state is on the index only. The earlier lanes' README and patches are not published.
10. The two queue items are rewritten in place, so no item points at the old drafts.

## Trade-offs

Two issues cost a second notification and repeat one sentence of cause. Each can be closed by the PR in its own repository, and each states its own test limits. Issue first costs a round trip for a three-line deletion.

## What we infer the maintainer would prefer

Companion items that link each other, one per repository, in plain English prose.

## Choice

1A, 2A, 3A, 4A, and decisions 5 to 10 as written.

## Changes after council round 2

`RESPONSES-round-2.md` in each report folder answers every point. What changed against the decisions above:

- No `Security grounds:` label. The grounds open the first paragraph: the attacker, what it controls, the boundary, the precondition and what was reproduced.
- Titles name the transport: "Allowed callers can bypass RemoteVM policy via the relay gRPC service [sec:mid]" and "A remote-work qube can bypass RemoteVM policy via the relay SSH service [sec:low]".
- StartApp and the zone-tag angle are out of the visible text. The second RemoteVM appears only in the folds and on the proof pages.
- The live run is described as what it was: a hand-written test policy, the agents inside the relay qube, a listener in place of Xpra, a stub in place of `ssh`. The parser runs on the shipped policy text are named separately.
- The gRPC text states the agent's own limits: Exec runs only allow-listed programs; UnlockData and RekeyData stay with the console. The desktop stream is not on the agent's service list; it opens for any relay certificate when the remote runs Xpra.
- Fix scope, gRPC: delete lines 160-162, the comments on lines 12 and 157-159, adjust the count on line 9; lines 163-164 can go too; keep line 165. Fix scope, SSH: delete line 68, keep the deny on line 71, correct the comments on lines 31-33, 62-65 and 70 and the two documents that cite line 68.
- One fold per run, each with the complete trace of that report and the test policy that was active.
- The salt-config report has no sibling line; the qubes-air report links to it through `SALT_CONFIG_ISSUE_URL`, filled by the judge after posting the salt-config report first. The proof link carries `TRACKER_SHA` (`POSTING.md`).
- Each text ends with one direct question: a PR offer as a question for salt-config, "Do you plan to keep it?" for the SSH transport.
- Writer: Claude Fable 5.2 wrote both texts. After the model switch at 18:47 UTC Claude Opus 5.5 changed three words in the gRPC text ("both test agents" to "the test agents"); its model line says so.

## Changes after council round 3

- gRPC: "desktop socket" instead of "remote desktop"; lines 163-164 are no longer proposed in the issue; the tests sentence covers lines 160-162 only; the `[C1]` note is quoted as it reads; the agent's limits name the FileCopy directories and the desktop stream rule; the salt-config head moved to `44d565d` without changing any cited file.
- Writer: Claude Opus 5.5 revised the gRPC text after the model switch at 18:47 UTC.

## Changes after council round 4

This section is in the plan copy of the qubes-air report only; the qubes-salt-config report was final before it.

- Title: `Security: a remote-work qube can bypass RemoteVM policy via the relay SSH service [sec:low]`. All 12 issues of qubes-air carry a topic prefix, and the outside security reports #2 to #5 use `Security:`. The qubes-salt-config title keeps no prefix, because that repository has no issues and so no convention.
- The visible text separates policy decisions from observed behaviour: the policy "requires confirmation" for Exec addressed to the RemoteVM (parser result), and no prompt was captured.
- The test policy is described with its one difference from the file: its last deny has only `work` as source.
- The parser sentence gives the three decisions that stay the same, and the line-71 sentence covers the two calls that were checked.
- The comment on line 70 is listed apart from the comments that describe a second lookup.
- Every line link into a Markdown file carries `?plain=1`.
- Writer: Claude Fable 5.2 again from 15 Dec 2026; round 5 runs with `--author anthropic/claude-fable-5-2`. Claude Opus 5.5 wrote the revisions of rounds 3 and 4, so an Anthropic critic in round 5 may be reviewing its own earlier wording.

## Round 11 decision (15 Dec, Claude Opus 5.5)

- Title: `Security: a remote-work qube can bypass local RemoteVM policy via the relay SSH service [sec:low]`. "local" says which policy the direct call skips; a remote Qubes host still applies its own (openai/gpt-6.3-astra, round 11). Prefix and tag unchanged.
- Affected installs, issue and proof page alike: the policy file in dom0 and the SSH transport service on the relay; the transport setting of the RemoteVM plays no part in a direct call (round 11 blocking point).
