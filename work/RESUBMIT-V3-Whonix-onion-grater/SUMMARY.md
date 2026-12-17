# RESUBMIT-V3-Whonix-onion-grater: SUMMARY

Lane run 16 Dec 2026, 00:41-03:47 UTC, on Claude Opus 5.5 (the writer gate found Fable 5.2 unavailable; family.note). The PR's code author for this revision. Nothing was pushed, posted or mailed.

| PR | keep or rewrite | commits | diff against `master` before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [Whonix/onion-grater#16](https://github.com/Whonix/onion-grater/pull/16) `[sec:mid]` | rewrite (one security commit; the four non-security changes of the old first commit leave the PR) | 1 (`e86e28f2`, tree `763c7a60`, unsigned); the repository keeps no tests, so there is nothing to split | before `3 files changed, 345 insertions(+), 112 deletions(-)`; after `1 file changed, 84 insertions(+)` | real Whonix <version> gateway + 2 workstations (KVM), two full runs on the final tree: 40_bisq A got master 37/38, fix 0/0, reverted 37/39 (image 3:14.4-1: 39/38); 40_onionshare 34/34, 0/0, 34/34; owner events, stem `await_publication`, `--complain`, default profile and browsing unchanged; 4 `--debug` runs: 0 of B's own events dropped. dist-ai CI suites PASS (core, e2e 15/15) on master and fix; harness 43/43 fix, 19/43 master and reverted | `proof-for-publish/Whonix__onion-grater__16-r2/` (README by Claude Opus 5.5, style-check 0 FAIL) | `JUDGE-QUEUE/items/RESUBMIT-V3-Whonix-onion-grater-PR-16.json` (kind `pr-revision`) |

## Decision (details in PR-16/DECISION.md)

The old head bundled seven changes; four are not security fixes, one (`GETINFO onions/current` filtering) is a no-op because Tor answers `onions/current` per control connection, and the `HS_DESC` fix sat on a module-level table with a lock, a condition variable and a 1-second hold. The revision keeps only the `HS_DESC` fix, in `FilteredControlPortProxySession` next to `client_streams`: upload events only to the connection that added the onion, lookup events only to a connection whose `HSFETCH` Tor accepted, `FAILED` by reason, other actions to no remote client, ownership dropped on a successful `DEL_ONION`, last 1000 lookups. Council: plan (round 1, "C, revised"), patch (round 2, 3 blocking points answered with code and wording), shape on tree `763c7a60` (round 3, "ship"), all GPT 6.3 Astra.

## Text

`PR-16/body.md` (306 visible words): written by Claude Opus 5.5 in the clean-context writer session that `prose_writer.py` sets up (writer card, FACTS.md, the patch, the three most recent merged Whonix/onion-grater PR bodies). Cut-only prose round, council item `RESUBMIT-V3-Whonix-onion-grater-PR-16-body` round 1 (the code item had used its three rounds): GPT 6.3 Astra applied 11 cuts and its reader test restated the lead; RESULT clean. Then the author restored one word a cut removed ("This was shown on ...", the demonstration part of the security grounds; without it `style-check` fails), moved `Fixes #15` to the end and added the disclosure sentence. `style-check --kind pr-body`: 0 failures, 0 warnings (`PR-16/style-body.txt`). The Testing and verification fold has five sentences; one plain fold quotes the decisive lines; full logs are on the proof page (`https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ba1947ff4d4f24f70c10b662f8165ee5fb5c7467/proofs/Whonix__onion-grater__16-r2/README.md`).

`prose_writer.py` itself timed out three times at its 1800 s limit (high, high, medium thinking). Its writer session had finished after about 3 minutes (`agent_end` with the final text), but the omo process stayed alive running memory reflection and the tool waits for the process to exit, so it dropped a finished text. The body comes from the same session started by hand with the tool's command, environment and `PROMPT.md` (`PR-16/writer-manual.jsonl`), taken with the tool's own rule (last assistant text, Claude models only).

## Duplicate checks

- #16 itself: no other PR or queue item covers it (snapshot, `docs/submissions.md`, JUDGE-QUEUE items/held/done: only the earlier body edit D4qw and the retitle SEC-KIND-XFAM, both done).
- Issue #15: lane RESUBMIT-V3-ISSUES-other-1 is rewriting #15 now (its `work/ISSUE-onion-grater-15/FACTS.md` narrows #15 to the `HS_DESC` problem, drops the other three items and the wrong listing claim, and points to #16). That matches this revision, so this lane queues no issue-edit for #15 (no duplicate). `PR-16/ISSUE15-FACTS.md` holds what #15 must say to match; the judge of #16 should apply that lane's #15 edit in the same session so `Fixes #15` stays true.

## Model record (from this lane's transcript and the council records)

| Step | Model |
|---|---|
| Finding and first harness check of the leak (earlier audit lanes, 3-12 Dec) | Claude models; the tracker's advisory 49 records reviews by Claude Fable 5.2 and Gemini 4 Carbon; the earlier e2e records of #16 name no model |
| Decision, PLAN, code, commit message, harness extension, both e2e runs and the debug runs, proof README, FACTS, push.md, queue item, this summary | Claude Opus 5.5 (all assistant messages of this lane's session: anthropic/claude-opus-5-5; no refusal fallback) |
| Plan, patch and shape review | GPT 6.3 Astra (council rounds 1-3, one critic each) |
| PR body | Claude Opus 5.5 (writer session; `MODEL.txt`: claude-opus-5-5) |
| Prose cut round and reader test | GPT 6.3 Astra |
| PR title (16 Dec hold answer): plan section and choice | Claude Opus 5.5 |
| PR title: plan round and cut-only prose round with reader test | GPT 6.3 Astra (council `RESUBMIT-V3-Whonix-onion-grater-PR-16-title`, rounds 1 and 2) |

## Answer to the pre-judge's hold (16 Dec, 06:16-06:25 UTC, Claude Opus 5.5)

The hold said the item had no `title_file`, so the live title "Group regex anchors, isolate opt-in profiles, fix merger [sec:mid]" would stay. The item now has `title_file` `PR-16/pr-title.txt` with "Restrict HS_DESC events to the client's onions and lookups [sec:mid]". That is the item's `new_title` and the commit subject plus the tag, and push.md and FACTS.md already name it.

- Plan: a title section in `PR-16/PLAN.md` (options: commit subject, symptom title, keep the live title). Council plan round 1 by GPT 6.3 Astra was clean with no blocking points. Its one non-blocking point, an unsupported claim about merged PRs, is fixed in the plan, and `round-1/RESPONSES.md` answers it.
- Prose: the cut-only round 2 was clean, and the reader restated the title. The one edit offered ("Restrict" to "Limit") was not taken, because the title has to stay equal to the commit subject (D2.1, check 11) and changing that would change the commit and bundle the pre-judge passed. `round-2/RESPONSES.md` says so.
- `style-check --kind pr-body --repo Whonix/onion-grater --title <title> body.md`: 0 failures, 0 warnings (`PR-16/style-body-title.txt`).
- The queue item was updated in place, and the old copy is kept as `.before-title-file-20261216`. The change adds `title_file`, the title files and council records in `planned`, `council_record_title`, a `models.title` key and a line in `notes`. The code, commit, tree, bundle, body and proof are unchanged, and nothing was pushed or posted.

## Answers to every WARN

- Commit message (`style-commit-msg.txt`): `S11 dash_semicolon` on `--complain`: the literal command-line option; kept.
- Shape (`style-shape.txt`): `size` 84 changed lines, 46 of them code: the fix needs recording, deciding and dropping, and no smaller change keeps Bisq 2, Haveno and OnionShare working (dropping all `HS_DESC` events for remote clients would break them). `same-stmt` `response_rewriter = _response_rewriter`: the file's way of chaining response rewriters, twice on `master`; each installs a different rewriter (the shape critic agreed).
- Proof README (`style-proof-readme.txt`, 0 failures, 17 warnings): `models-line` (the per-step model list is on the proof page, which is where it belongs); 14 × `W11 identifier_density` in the sentences that list the exact commands, their replies and the files of the record (a reader types or opens them; the prose sections around them name the behaviour in words); 2 × `S6 long_sentence` on the fixed-form `Models used:` line and the disclosure sentence.
- PR body (`style-body.txt`): 0 warnings.
- Proof README, after the last edit: 0 failures, 22 warnings, the same three kinds as above (W11 in the sentences with exact commands, replies, files and source commits; the models-line note; the two fixed-form closing lines).

## For the orchestrator

- Whonix's org-wide pull request template (`Whonix/.github/PULL_REQUEST_TEMPLATE.md`) has a "Mandatory Checklist: Legal agreements accepted" box. Ticking it is a statement by the account owner, so the body leaves it out; the user decides whether to add it. Merged PRs #11 (and the current #16) have no checklist.
- Non-security parts of the old head are tracker notes (`PR-16/TRACKER-NOTES.md`): regex anchors (no shipped profile affected), `DEL_ONION` of detached Cwtch onions (unconfirmed lead, needs a demonstration), `onions/current` (no bug; #15's claim was wrong), `DisableNetwork` (DoS only), merger bugs (reliability). Follow-up: an `HS_DESC` isolation test for `org-ai-assisted/dist-ai` would be its own submission.
- Not run with this tree: Qubes-Whonix (the leak was shown there before with 3:14.4-1; same code path). KSM was on at the KVM host (no timing claims).
- GitHub API: the shared anonymous quota ran out while fetching example issues; the repository has only one other issue (#12, read from the web page), so the issue examples were not needed after the #15 edit went to the other lane.
- Cleanup: the three Whonix VMs, their overlays, the downloaded Whonix images and this lane's run dir on e2e1 are deleted (no `rv3og` process left, nbd devices free); the test container image on aws2 is removed. The run records are in the proof folder on the lab host.
- Tool note: `prose_writer.py` waits for the omo process to exit, and that process keeps running after `agent_end` (memory reflection; `reflection sandbox unavailable ... bwrap not found`), so every slow run loses a finished text at the 1800 s timeout. Reading the stream until `agent_end`, or using `e.stdout` of the `TimeoutExpired`, would keep the text. Not changed by this lane.
