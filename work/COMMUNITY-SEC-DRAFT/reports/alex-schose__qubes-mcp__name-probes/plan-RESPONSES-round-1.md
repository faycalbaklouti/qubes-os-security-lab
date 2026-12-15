# Responses to council round 1 (plan), alex-schose/qubes-mcp

Round: `/srv/lanes/council/COMMUNITY-SEC-DRAFT-qubes-mcp/round-1/` (3 valid critiques, 14 blocking points). Author: Claude Fable 5.2. Each point is answered as accepted (with the change) or rejected (with the reason and its evidence). The revised plan is `PLAN.md`; the plan the critics read is `PLAN-round-1.md`.

## GPT 6.3 Astra

Blocking:

1. Steps and an expected result are missing. Accepted. Decision 5.3 adds version and setup, the calls as the run made them, one sentence of expected behaviour with its source, then the output.
2. The name-probe claim is broader than the trace. Accepted. A lead's `qubes.GetDate` answers alike for a missing name and an outside qube; only `qubes.Notifications` separates every existing name from AI space. Decision 8 requires the text to say what each caller learns per service, and the boundary quote is replaced by the design's own list of accepted name tests (`CLAUDE.md:48-54`).
3. "The boundary is the lead's firewall (A8)" overstates. Accepted. The lead's own firewall stays locked, and both steps are documented (`CLAUDE.md:478-482`, `:1170-1172`). The text says the hub can write the clone's firewall, when that adds reach, cites the treatment of an old lead (`--keep-old`) and of a member's clone, and asks whether the same should hold for a lead's clone. The tag stays `sec:low`: the cross-family review set it, and all four grounds are filled from the run.
4. The fold and the tested change are not identifiable; the prototype must not read as a ready fix. Accepted. The fold holds the calls and complete output. Each proof page links the before, after and reverted traces and describes the tested change exactly. The issue calls it a prototype and offers a PR; report 3 says its tried rules are not a finished fix and names the four failing tests.

Non-blocking:

1. "We have no account in either". Accepted, deleted. Decision 1 gives the reason that holds: a trace reads badly in a forum post and a thread can't be closed per finding.
2. "What the maintainer would prefer" claims too much. Accepted. The section is now "What we infer the maintainer would prefer", and decision 2 says the repository has no filing rule.
3. Three issues, the gate observation as a related limitation. Accepted, as planned.
4. "The same fix closes it". Accepted. Decision 8 says only some options close the gate gap.
5. For the menu report the reason to wait is the prototype, not a design question. Accepted, decision 3.
6. Don't repeat one observation in the opening, in `Shown:` and in the example. Accepted. `Shown:` names what ran and on what; the example carries the lines.
7. Menu wording, both keys, the limit, the related Qubes items. Accepted with one change: the text links only our open PR QubesOS/qubes-desktop-linux-common#84 (state checked on its page today). It says nothing about how QubesOS/qubes-issues#11324 was closed, see Opus blocking 3.
8. "Claims held back" becomes "Limits to state". Accepted, decisions 7 and 8.
9. Titles, priority, model line from the records. Accepted. The model mix was counted from the transcripts today (`/srv/lanes/<lane>/out.jsonl`): the audit lane ran on Gemini 4 Neon (117 messages) and Claude Fable 5.2 (34), the verifier on Gemini 4 Neon (42), the review on Claude Opus 5.5 (41). The line names the prototype's model as its own step.
10. One proof folder, three pages, re-check before posting. Accepted, decisions 10 and 11.

## Claude Opus 5.5

Blocking:

1. Decision 6 mixed dropped claims with limits that must be stated. Accepted. Decisions 7 (dropped) and 8 (stated) are separate lists.
2. Report 3's boundary quote overstates the promise. Accepted, see GPT blocking 2.
3. The reference to QubesOS/qubes-issues#11324 misleads. Accepted. Our submissions list records it as self-closed (`R: self-closed`), but the visible text no longer mentions the issue at all, so no reader can take its state for a maintainers' decision. PR #84 is named as ours and open.

Non-blocking:

1. Two documented behaviours a maintainer will cite. Accepted, decision 8 and the text.
2. Report 2's boundary sentence is abstract. Accepted. The text says which file changed: a PNG in the menu-icon directory of a qube outside AI space, recoloured in the AI qube's label colour. It says the run used test PNGs.
3. Report 3's first sentence had exit codes and a conflict with the notice. Accepted. Sentence 1 states the effect; codes are in the table.
4. Report 1's first sentence. Accepted.
5. Capture the "Denied" notice before posting. Rejected for this lane: it needs a new run on a bare-metal host with a desktop session, which a writing lane does not start. The claim stays one clause marked as read from the rulebook and from qrexec (`Deny` defaults to `notify=True`, `qrexec/policy/parser.py:1113-1115` at v4.3.15). SUMMARY.md lists the capture as a follow-up for a verification lane.
6. The tested diffs are held back. Accepted in the second form the critic offers: each page describes the tested change exactly (behaviour, and for report 3 the rule lines) and says why the code is not shown. The reason is the standing rule that code by the model that wrote the prototypes does not go into anything a maintainer reads (workspace rules, 14 Dec).
7. Closing disclosure line. Accepted. `Models used:` is followed by `Written with AI assistance.`
8. Who writes. Accepted, decision 11.
9. Direct questions. Accepted, decision 5.5.
10. "gateway" and British spelling. Accepted. `CLAUDE.md` uses "colour".

## Gemini 4 Neon

Blocking:

1. Not every fix option closes the anonymity-gate gap. Accepted. Checked in the code: `_clone_slot()` returns no slot for any lead, so the clone gets no `qmcp-anon` under the `--keep-old` rule or a carried firewall lock. Decision 8 and the text say only a refused or network-less clone closes it.
2. The planned fix for report 3 breaks the repository's shape tests and adds a `@dispvm:` distinction. Accepted. Verified here: with the tried rules and the tests unchanged, 4 of 13 tests in `tests/test_policy.py` fail (`test_sources_are_ours`, `test_every_rule_is_load_bearing`, `test_stock_matrix`, `test_permissive_matrix`); on 1.2.0 all 13 pass. Decision 9 turns the fix paragraph into two options with their costs.
3. No visible reproduction commands and versions. Accepted, decision 5.3.
4. After and reverted results for withheld prototypes. Partly accepted. The internal count ("nine normal-use checks") and the green check line leave the visible text. One sentence about the tested change stays, because the lane brief asks for it ("say a fix is ready and offer a PR; don't include patches") and two critics ask for an exact description instead of removal. The proof page carries the traces and the exact description, so the sentence can be checked against a log; the code itself comes with a PR.
5. Per-issue traces, no internal labels, KSM state only in the index. Accepted, decision 10. The run script's section tags and lane names are removed by a recorded mapping; the two non-security findings are not in the folder.
6. 23% of the audit lane's model mix was unnamed. Accepted, see GPT non-blocking 9.
7. Decision 6 mixed two lists. Accepted, see Opus blocking 1.

Non-blocking:

1. Titles from the operator's side, naming the agent, about 70 characters, no code names. Accepted, decision 6.
2. A closing question for reports 1 and 3, one limitation sentence. Accepted, decision 5.5.
3. Full paths with permalinks; `menu-items` triggers the menu refresh by itself. Accepted. Verified at qubes-desktop-linux-common v4.3.1: `qubesappmenusext/__init__.py:202-209` handles `domain-feature-set:menu-items`, and `qubes.UpdateAppMenusFor` runs `qvm-appmenus --update --force`. (The critic's line numbers pointed one handler higher.)
4. Quote splice, one commit per version, PR #1 merged. Accepted. `CHANGELOG.md:12-13` reads "Every commit ships a version. One commit, one version"; PR #1 was merged on 8 Jun 2026.
5. Pre-post check with Discussions, the sentence-1 rule, the table bound, spelling. Accepted. The Discussions page was fetched today and holds no discussion.
6. D0 defects in the plan's own prose. Accepted. The plan is rewritten in short sentences without semicolon chains.

## Decision

Option 1A, 2A, 3A in all three critiques. The revised decisions 4 to 11 carry the changes above. Where critics disagree (blocking 4 of Gemini 4 Neon against blocking 4 of GPT 6.3 Astra and non-blocking 6 of Claude Opus 5.5), the lane brief and the two critics who ask for an exact description decide.
