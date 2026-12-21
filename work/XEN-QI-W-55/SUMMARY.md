# XEN-QI-W-55 summary (attempt 2: hold fix)

Result: `R/JUDGE-QUEUE/items/XEN-QI-55-edit.json` was updated in place to answer the pre-judge hold of automatic round 1. It is an issue-edit of QubesOS/qubes-issues#11420, with `"priority": "security"` and no title change. Nothing was posted. R = /srv/qubes-lab/runs/completion-20261212.

## What changed since the held version

The new body is the live body of #11420 again (`R/XEN-QI-W-55/live-body.md`, identical to the GitHub snapshot of 07:41Z). It keeps the nine command-level steps, the image-scan output and its legend, the shipped-driver log fold, the win-pv-devel archive URL, and both caveats: the storage qube can't choose which pages it gets, and the marked buffer was never changed. Only these changes were made, all from FACTS.md:

- Release line: 4.3.0-1 is named as the `current-testing` package, and 4.2.2-1 in `current` as untested.
- Additional information: 4.2.2-1 uses the older `054c2e534d01`, whose source has the same re-read, so a leak there is unknown. R4.4 development pins `db1af4dede92` too. A fixed driver could go in before 4.3.0-1 reaches `current`.
- Upstream: master was still `df4cd2c55715` (11 Nov) on 21 Dec, and the 16 Dec win-pv-devel report has no public reply.
- The Advisory 67 permalink (583df300) sits next to the proof link.
- One sentence beyond the four, required by D4.1 and taken from FACTS Security grounds: Windows qubes aren't created by default, and dom0 provides a Windows qube's own disks.
- "The shipped driver" became "the driver from (or in) 4.3.0-1" in three places, because the body now names two packages (council round 2).
- The disclosure keeps the live sentence's facts and names the writer and reviewer of this update.

`diff -u live-body.md planned/body.md` on the lab host shows every change.

## Files

- Body: `R/XEN-QI-W-55/planned/body.md`, sha256 `5355810a514bca6bce2f0b67086e780af38ada3b23030fa3ec4ac37e97b8a7e8` (= round-3 cut-body.md).
- Plan: `R/XEN-QI-W-55/PLAN.md` (options, maintainers' preference, decision after round 2).
- Council: `R/COUNCIL/XEN-QI-55-edit/round-2` (plan, blocking with 2 points, answered) and `round-3` (issue, RESULT clean), each with RESPONSES.md. Round 1 is the held version.
- Style check: 0 failures, 1 warning. The S6 warning is on the disclosure sentence, which must stay one sentence; the answer is in NOTES.md.
- Facts: `R/XEN-QI-W-55/FACTS.md`, unchanged (sha256 `ab23917e...`).

## Open points for the judge

1. This lane didn't open the advisory or proof pages (brief). Please check that the advisory page at 583df300 carries the version facts (4.2.2-1 and `054c2e534d01`, the R4.4 pin), because the body cites no other source for them.
2. The proof and log links stay at c37a852b, as FACTS allows, and the advisory link uses 583df300.
3. Please re-check the upstream state and the win-pv-devel thread before posting, and compare against the live issue in case it changed after 07:41Z.
4. The disclosure names GPT 6.3 Astra as the reviewer, which matches the round-3 critic.

## Models per step

| Step | Model |
|---|---|
| Fact sheet, kind and priority | XEN-QI-PRIO-20261221 priority judge (model not recorded in FACTS-55.final.md) |
| Live body (finding, tests, original text) | earlier lanes; not re-checked here |
| Hold-fix plan, body edit, RESPONSES, item update | ai-gateway-anthropic/claude-opus-5-5 (this lane, attempt 2; one turn was declined and rerun on the same route) |
| Council round 2, plan critic | openai/gpt-6.3-astra |
| Council round 3, cut critic and reader | openai/gpt-6.3-astra |
| Held first version (superseded) | claude-opus-5-5 (prose_writer.py) and anthropic/claude-opus-5-5 (attempt 1); council round 1 openai/gpt-6.3-astra |

No Gemini or GPT model wrote any part of the text. GPT 6.3 Astra's cuts were deletions and short rewordings, which this lane accepted.

## Deviations from the brief

- The body was edited by hand from the live body instead of with prose_writer.py, because the hold asks for the live body's parts to stay exact.
- Rounds 2 (plan) and 3 (issue) used `--context live-body.md` (and FACTS.md in round 3), as the hold asks.

## Hold-fix attempt 3 (21 Dec, answer to automatic round 2)

The pre-judge asked for two steps: a Claude docs lane updates Advisory 67 (advisories/02-outside-threat-model-worth-fixing/67-MEDIUM-OPTIN-xenvbd-live-sector-size-change-leaks-windows-qube-memory.md) with the 4.2.2-1 / xenvbd 054c2e534d01 and R4.4 pin db1af4dede92 facts, and then this lane points the advisory permalink in body.md at that commit. On 21 Dec, tracker main (origin and the lab checkout) is 6d30ee71f005, the advisory has no commit after the earlier docs rewrites, and it contains neither 054c2e534d01 nor db1af4dede92. So the target commit doesn't exist yet. This lane has read-only access to the tracker and doesn't write advisories, so the docs update needs the orchestrator to start a docs lane. Once it lands, the only change here is the advisory permalink SHA in planned/body.md (plus body_sha256 in the item, and a re-run of style-check). The rest of the body stays as the judge said. The item file was left untouched, so it isn't re-judged with the same body.

Model for this step: ai-gateway-anthropic/claude-opus-5-5 (check of the tracker state, notes only; no text written).

## Attempt 4 (answer to the round-2 hold)

- The advisory link now points at tracker f1890b5f. Every claim the judge listed is on that page. One unlinked date, "(11 Nov)", was dropped. The new body's sha256 is eec3fa04...84bc on both hosts.
- Open for the orchestrator: council.py refused round 4 (round cap). Round 3 was clean, and the change since then is two lines (round3-to-final.diff). See the item's `council_round4` field.
- Models: link update and check by ai-gateway-anthropic/claude-opus-5-5 (this lane). No council critic ran in this attempt.

## Attempt 5 (2026-12-21, answer to the round-3 pre-judge hold)
- The orchestrator accepted round 3 for the two-line change (ORCHESTRATOR-DECISIONS.md, 2026-12-21 09:53 UTC), so no fourth council round ran. The open point from attempt 4 is closed.
- The body is unchanged: planned/body.md sha256 eec3fa049537ca88a67d44f1c3f87a168bd9c3c611ea1109497b9b1644fa84bc, checked before the re-queue.
- Updated JUDGE-QUEUE/items/XEN-QI-55-edit.json in place (updated_at 2026-12-21T09:56:51Z): removed `council_round4`, added `orchestrator_decision` (file, entry time, body sha256, diff path) and `hold_fix_round3`. No other field changed.
- Models: item update by claude-opus-5-5 (this lane, attempt 5). No text was written and no council critic ran in this attempt.
