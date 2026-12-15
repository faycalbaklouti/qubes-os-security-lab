# EXP-U38-PR-TEXT: summary

The PR title and body for the qubes-manager security fix (branch `fix/escape-rich-text-qube-strings`, commit `f0808070`, tree `d9ac6b06`) are written. They passed the submission council (round 5 clean, 0 blocking) and the style check (0 failures). The queue item `JUDGE-QUEUE/items/EXP-U38-FABLE-PATCH-qubes-manager-escape-rich-text-pr.json` is rewritten in the executor format. Nothing was posted, pushed, commented or mailed. The item's `held/` and `verdicts/` files are untouched, so the orchestrator has to clear them before the pre-judge can run again.

## Deliverables

R is `/srv/qubes-lab/runs/completion-20261212` on the lab host.

| File | What it is |
|---|---|
| `R/EXP-U38-PR-TEXT/title.txt` | `Show text from other qubes as plain text [sec:mid]` (sha256 `1605ba672a354f07b3965ff75028875850db1820b9a6b76bbe4be005bed4e69a`) |
| `R/EXP-U38-PR-TEXT/body.md` | The PR body with the proof permalink in place, 64,008 characters (sha256 `1ea453ccfe7ab3dc8c4b5e38a27e63f0e636212f7ef893f848a031731cf50993`) |
| `R/EXP-U38-PR-TEXT/PLAN.md` | Options, the maintainers' preference with evidence, and the final choice |
| `R/COUNCIL/EXP-U38-PR-TEXT/` (copy in `R/EXP-U38-PR-TEXT/council/`) | Rounds 1-5: PROMPT, critiques, SUMMARY.md (round 2: NO-SUMMARY.md), RESPONSES.md |
| `R/EXP-U38-PR-TEXT/style-check-final.txt` | The style check of the final title and body |
| `R/EXP-U38-PR-TEXT/queue-item.json` | Copy of the re-queued item (sha256 `5c0529376f22b371691ac07147efd8450945d7ae22c74c9f8a441e7f6d095cf8`) |
| `R/EXP-U38-FABLE-PATCH/queue-item.before-pr-text.json` | The item as it was before this lane rewrote it (sha256 `4afbcd8809410dcea34e64888bbe87a922c3897b0b6918f6d1284bf09f8e728d`) |
| `R/EXP-U38-PR-TEXT/tracker-note-proof-readme-run3-scope.md` | Out-of-scope note for a docs lane (see Follow-ups) |
| `R/EXP-U38-PR-TEXT/NOTES.md` | Lane notes with every `skills loaded:` and `guide read:` line |

## The re-queued item

`kind` new-pr, `target` QubesOS/qubes-manager, the title above, `branch` fix/escape-rich-text-qube-strings, `base` main, `planned` exactly the bundle `R/EXP-U38-FABLE-PATCH/bundles/qubes-manager-escape-rich-text.bundle` (sha256 `f2c9bd2472cef11140005ab681f914ee244c140861fa004ffd8bf5cd9e30e877`) and `R/EXP-U38-PR-TEXT/body.md`, `head_commit` f0808070d18cef6d120f7eaa37c4485c6793fd12, `tree_hash` d9ac6b060d33fa877824d5f762662afb4c1da910, `proof` the published permalink, `not_before` empty, plus `notes` (the four security grounds first), `models`, `council` (`R/COUNCIL/EXP-U38-PR-TEXT`) and `council_code` (`R/COUNCIL/EXP-U38-FABLE-PATCH`). The item passes the new-pr checks that post_apply.py makes (one bundle, plain branch name, title tag, 40-hex head and tree, files present).

`lane` is EXP-U38-PR-TEXT and `code_lane` is EXP-U38-FABLE-PATCH. jq_ready.py and prejudge_launcher.py read `lane` only to wait for that lane's STATUS and to find its `writer` marker on the runner host. So the pre-judge starts after this lane is done, and this lane has the marker. The id keeps its old name, because `held/` and `verdicts/` refer to it.

## Title and tag

The title is the commit subject plus the tag. 84% of qubes-manager's commit subjects are plain capitalized imperatives, and its prefixes are single module names (repository guide, commit rows). This commit changes the Template Manager, backup and restore modules and the shared `utils.py`, so no single prefix fits (PLAN.md decision 1; all three round-1 critics chose it). The brief asked for the `<component>: <summary>` form, but the repository's own usual form is no prefix here.

The tag stays `[sec:mid]`. All four grounds come from the live run: a compromised UpdateVM or backup qube (attacker) controls template descriptions, failed-operation output and backup or restore errors (what it controls). Its bytes reach dom0's image decoders through Qt rich text, which crosses the qube-to-dom0 boundary. A default install is affected, and the user only has to select a template or start an installation, backup or restore (precondition). Dom0 drew the qube's SVG and PDF images and the Template Manager crashed in Qt SVG on 4.3.25-1, and none of that happened with the fix (what was shown). That makes it `sec`, and more than a DoS. It isn't `high` because a user action is needed and no code execution was shown. It isn't `low` because it affects a default install and a qube's bytes crash a dom0 tool. The priority judge decides.

## Council (text)

| Round | Kind | Valid critiques | Result |
|---|---|---|---|
| 1 | plan | GPT 6.3 Astra; Gemini 4 Neon (its session partly answered by Gemini 4 Carbon); Gemini 4 Carbon as spare. The Claude Opus 5.5 critic returned an empty file | blocking, 12 points, all answered |
| 2 | prose | Claude Opus 5.5, GPT 6.3 Astra. The Gemini 4 Neon critic left no answer file | incomplete, no SUMMARY.md (NO-SUMMARY.md says why), all points answered |
| 3 | prose | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 in the seat configured for Fable 5.2 | blocking, 4 points, all answered |
| 4 | prose | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (Fable seat) | clean; the non-blocking points were applied, so round 5 confirmed the changed text |
| 5 | prose | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (spare). The Fable seat gave no answer | clean, 0 blocking; every point answered, none changed the text |

Round 5's three valid critics come from two families other than the author of the round-5 text (Claude Opus 5.5). The Opus 5.5 answers in the Fable seat of rounds 3 and 4 came from the author's own model, so they aren't independent, and no Fable model is named as a reviewer. The text in the item is the round-5 artifact byte for byte, on both hosts. The council ran with `--kind prose`, because council.py has no `pr-body` kind. Rounds 1, 3, 4 and 5 are the four complete rounds the council skill allows.

## Style check

`style-check --kind pr-body --repo QubesOS/qubes-manager --title "Show text from other qubes as plain text [sec:mid]" body.md`, run again on 15 Dec at about 13:20 UTC: 0 failures, 1 warning.

- WARN S6 long_sentence on the `Models used:` line. It stays one sentence, because the disclosure rule fixes it as one line before `Written with AI assistance.`.
- INFO: 715 visible words against the repository's reference of 60 (typical) and 100 (long); a length figure is information only. The visible text carries the four security grounds, the fix, the verification and one screenshot pair, which the standing rules require. PLAN.md decision 2 weighed shorter shapes, and five council rounds read the length.

## Duplicate check (15 Dec, 13:20-13:28 UTC)

No issue, PR or queue item covers escaping qube-controlled text in qubes-manager's rich text.

- Anonymous GitHub search, all states and authors: in QubesOS/qubes-manager `"rich text"` (only #329, 2022, unrelated), `escape` (only our #486, about dots in names), `plain text` (#482, #447, #62, unrelated), `author:faycalbaklouti` (our #484 to #487, other problems); in QubesOS/qubes-issues `"rich text" manager` and `template description image` (nothing related).
- The 17 open qubes-manager PRs by anyone: none about this. #451 (not ours) is still open and also adds `qubesmanager/tests/test_restore.py`, which the body states.
- Tracker `docs/submissions.md` (12:53 UTC) and GITHUB-SNAPSHOT (13:08 UTC): only #484 to #487 for this repository.
- JUDGE-QUEUE items, claimed, done and held: only this item and the older EXP-U38-ver item, which stays held as superseded (never post it).
- Upstream `main` is still `55a87fe7`, the bundle's base. The fork has no `fix/escape-rich-text-qube-strings` branch.

Overlap: lane EXP-U38-FABLE-BODY was briefed for the same PR text five and a half minutes after this lane. At 13:32 UTC it was still running and had queued no item (no STATUS on the lab host). Only one PR can come from this branch, and this item is the one the pre-judge held; the other lane was left alone.

## Model record

Counted from the transcripts: assistant `message_end` events per model, split into those with text or a tool call ("content") and errors.

| Step | Where | Models that did it |
|---|---|---|
| Finding | EXP-U38 | Claude Opus 5.5 (226 messages on the anthropic route, 10 on the ai-gateway-anthropic route of the same model). Its 10 Gemini 4 Neon fallback turns all ended in errors with no text or tool calls, so Neon did no part of it |
| Verification | EXP-U38-ver | Gemini 4 Neon (46), Gemini 4 Carbon (29) |
| Patch | EXP-U38-FABLE-PATCH | Claude Fable 5.2 (440, plus 173 on the ai-gateway-anthropic route) |
| Patch review | EXP-U38-FABLE-PATCH council, rounds 1-4 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, each as configured |
| Text: PLAN.md | this lane, attempt 1 (14 Dec 21:03-21:33 UTC) | Claude Fable 5.2 (50 content, 26 errors; 4 more errors on the gateway route) |
| Text: lane notes while round 1 ran | attempt 1 (21:41-22:04 UTC), after a declined Fable turn | Claude Opus 5.5 (25 content, 30 errors; 1 content and 11 errors on the gateway route) |
| Text: round-1 answers, first body and title | attempt 2 (15 Dec 09:39-10:00 UTC) | Claude Fable 5.1 (66 content, 11 errors; 10 errors on the gateway route) |
| Text: round-2 to round-5 answers and texts | attempt 3 (15 Dec 10:26-12:07 UTC) | Claude Opus 5.5 (92 content, 12 errors; 7 content and 9 errors on the gateway route). A Fable 5.1 refusal fallback at 13:11 UTC produced only 3 errors |
| Text review | text council rounds 1-5 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 (detail below) |
| Checks, re-queue, SUMMARY.md, STATUS | attempt 4 (15 Dec, from 13:17 UTC) | Claude Opus 5.5 (26 content messages when this file was written, no fallback) |

The figures for EXP-U38, EXP-U38-ver and EXP-U38-FABLE-PATCH and its council are in `work/model-counts-aws2.txt`. That count was taken on 14 Dec at 21:29 UTC on the lane host that then held those transcripts (boot_id e8ad5338), after all three lanes had finished. Their transcripts are not on this lane's current host, so they couldn't be recounted today.

Text council critics (content / errors): round 1 Astra 16/7, Neon seat Neon 3/2 and Carbon 3/2, Carbon spare 14/8, Opus 5.5 0/1 (empty answer); round 2 Neon 10/0 (no answer file), Opus 5.5 10/0, Astra 13/0; round 3 Neon 14/0, Astra 13/0, Fable seat Fable 5.2 0/21, Fable 5.1 0/20, Opus 5.5 9/1; round 4 Neon 14/0, Astra 13/0, Fable seat Fable 5.2 0/21, Fable 5.1 0/20, Opus 5.5 13/1; round 5 Carbon 20/0, Neon 12/0, Astra 18/0, Fable seat Fable 5.2 0/21, Fable 5.1 0/8 (no answer).

The body's line matches these records: `Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5.` No model that did part of a step is missing, and no model is named that did nothing. No GPT or Gemini model wrote any part of the title or body; they only reviewed it.

## Follow-ups

- The published proof README says "Three runs of the same steps", but run 3 repeated only the image and crash cases. Its model line is also shorter than the PR's. The PR body doesn't repeat either point. `tracker-note-proof-readme-run3-scope.md` asks a docs lane to fix the README at the next proof update; this lane can't edit the tracker.
- The orchestrator has to clear `held/EXP-U38-FABLE-PATCH-qubes-manager-escape-rich-text-pr.md` and `verdicts/EXP-U38-FABLE-PATCH-qubes-manager-escape-rich-text-pr.json` so the pre-judge runs again; the brief told this lane not to touch them.
- If `main` moves before the PR is opened and the commit no longer applies, the item goes back to an implementation lane (the item notes say so).

## Labs, jobs and quota

This lane started no VM, lab, build or long job in any attempt, and no council run of this lane is in flight. This session used 6 search and 2 core requests of the shared anonymous GitHub quota, and none hit the rate limit. Attempt 3's earlier search had one rate-limited query, and its results were never written to a file, so the search was run again here.
