# RESUBMIT-V3-ben-grande-qusal: summary

Writer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`; Fable was unavailable at all three lane starts, see family.note). Critics: GPT 6.3 Astra (rounds 1-3 and 5, body prose rounds 1 and 2); Gemini 4 Neon via ai-gateway (round 4, after Astra returned an empty answer).
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T04:30Z, again 06:22Z and again in the third session (07:19Z, before any edit). Guide: there is no `references/repos/qusal.md`, so the repository's own CI files, `.shellcheckrc` and CONTRIBUTE.md were read instead (PR-148/DECISION.md).

| PR | keep or rewrite | commits | diff vs `main` before / after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| ben-grande/qusal#148 `[bug:mid]` | rewrite (the original code was Gemini-written, one commit held four changes, and the DNS fix piled up rules in `custom-forward`) | 1 -> 3 (`fix: validate WireGuard Endpoint in qvm-wireguard`, `fix: limit the no-DNS drop to client port 53`, `fix: let audio qubes receive audiovm events`); the `bitcoin-clinet` typo fix moved to a tracker note | posted head 5 files 41+/12-; revision 4 files 30+/13- (tree effefb88) | CI lints on each commit pass; harness 22/22 on effefb88 under mawk and gawk (main 15 failed, posted head 6, b7df35c0 3); end to end on bare-metal Qubes OS 4.3.2 on the final tree effefb88: every fix shows on its arm and goes away on its revert arm | proof-for-publish/ben-grande__qusal__148-v3/ (README, e2e.log, harness output, scripts, patch) | JUDGE-QUEUE/items/RESUBMIT-V3-ben-grande-qusal-PR-148.json (`pr-revision`, tree effefb88, head bbd72b9c, pr_head_seen 5d329b7a) |

## Records

- Decision: PR-148/DECISION.md (with the round-5 outcome). Plan: PR-148/PLAN.md. Facts: PR-148/FACTS.md (for effefb88 and its end-to-end run). Body: PR-148/body.md. Push steps: PR-148/push.md. The old hold note is PR-148/HOLD-after-round-4.md (resolved).
- Council, code item `RESUBMIT-V3-ben-grande-qusal-PR-148`: round 1 plan, round 2 patch, round 3 shape (830a88df, shrink), round 4 shape (b7df35c0, shrink, GRANT-ROUND-4), round 5 shape (effefb88, **ship**, GRANT-ROUND-5; TREE file in the round folder). Body item `RESUBMIT-V3-ben-grande-qusal-PR-148-body`: round 1 prose, clean; round 2 prose (cut-only, 16 Dec 09:37Z), clean, run after the pre-judge's hold because the round-1 body ticked the repository's checklist, including the licence box. The body now has no checklist (orchestrator decision of 09:17Z: no text of ours accepts a project's terms); tree, bundle and proof are unchanged. Each round has RESPONSES.md, and the lab host has copies under COUNCIL/.
- Round 5: no blocking points. Point 6 (no live run of the final tree) was answered by the end-to-end run. Point 7 (state the limits) was answered in FACTS.md and the body, which says the host check is a character allow-list.
- End-to-end run of 16 Dec 07:23 UTC, boot_id `7824a2b8-eb42-41a8-83e8-a7c58072aefd`, arms main, posted head, effefb88, revA, revB, revC, each with its commit and tree in the log. New case: a WireGuard qube that answers with two lines. On main, on the posted head and on revA, `qvm-wireguard` passes the value to `qvm-firewall`, which refuses it (`ValueError: Invalid IP address`); the qube is left paused with an empty firewall. On effefb88 the answer is refused before the qube is paused, and the firewall is unchanged. No wider rule was observed, so the text claims only "accepted and passed on".
- Prose round: 12 cuts taken. One fact was restored (the DNS drops moved from `custom-forward` to `custom-dnat`), and one wording was corrected (the network hook that `qvm-wireguard` runs); RESPONSES.md records both.
- Bundle: PR-148/qusal-pr148-r5-effefb88.bundle (head bbd72b9c91e155eaef686cb5ef965d0f34079efc, prerequisite main ec65bd82; `git bundle verify` ok). Author and committer are faycalbaklouti, the commits are unsigned and carry no tool trailers.
- Reply: none owed (ben's three threads of 11 Dec were answered on 12 Dec; no activity since 12 Dec 13:47Z). Title unchanged.
- Tracker note: PR-148/TRACKER-NOTE-bitcoin-client-tag.md.
- Lab use: on perf3bm the run created the throwaway qubes `e2e-q148-{wg,aud,cli,oth,net}` and one policy file. All were removed: the log ends `e2e-q148 qubes left: 0`, and a later check found 0 qubes and 0 policy files. START and END lines are in /root/e2e/SWAP.log. No package swap, no LOCK, KSM off.

## style-check

- Branch `--kind shape`: 0 FAIL, 1 WARN (35 changed non-test lines, over 30). There are three separate fixes, and the qvm-wireguard part parses, splits and checks one endpoint in two address forms; each line answers a case the critics reproduced. `--kind commit-msg`: 0 FAIL, 0 WARN on all three commits.
- body.md `--kind pr-body`: 0 FAIL, 6 WARN. Headings (2): the repository's PR template headings, as ben fills them in; its checklist section is left out on purpose. W11 (4): the config keys, events, chains and files a maintainer has to find in the diff. S6 on the disclosure: it must be one sentence.
- Proof README `--kind issue`: 0 FAIL, 6 WARN (W11: package versions, file names and paths the reader has to find; kept). The KSM mention was removed because the checker allows it only for timing or memory claims, and this test is neither.

## Models for each step (PR-148/models.json, also in the queue item)

| step | model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB) |
| verification | Claude Opus 5.5 (this lane: harness, end-to-end runs on 830a88df and on the final tree effefb88, round-4 repro); earlier Claude Opus 5.5 (I-qusal148, TR2d), Claude Fable 5.2 and Gemini 4 Carbon (advisory 56 review field) |
| code | Claude Opus 5.5 (this lane, all lines written again; the earlier code by Gemini 4 Carbon and Claude Opus 5.5 was not reused) |
| review | GPT 6.3 Astra (council rounds 1-3 and 5, body prose rounds 1 and 2); Gemini 4 Neon (round 4); earlier Claude Opus 5.5 (CJ-148) |
| text | Claude Opus 5.5 (body by prose_writer.py, then the cut texts of prose rounds 1 and 2 with restored wordings, and the checklist removal; proof README, commit messages) |
| kind judgement | Claude Opus 5.5 (`[bug:mid]` kept) |

## Hold fix, 16 Dec 12:08 UTC (automatic round 2)

The closing disclosure sentence of PR-148/body.md now ends "..., with nothing checked by hand, and the proof page lists the model for each step." That is true: no step of this PR was done or checked by a person. Restored as a required fact after the round-2 cut and recorded in that round's RESPONSES.md (aws2 and lab copies). No other word changed. style-check: 0 FAIL, the same 6 WARN. The item was updated in place. Tree effefb88 and the bundle are unchanged. Step and model: disclosure edit by Claude Opus 5.5 (this lane).
