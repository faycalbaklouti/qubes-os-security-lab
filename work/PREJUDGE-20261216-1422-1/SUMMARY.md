# PREJUDGE-20261216-1422-1: verdicts

Judge: Claude Opus 5.5 (anthropic/claude-opus-5-5, not a fallback), 16 Dec 2026 14:23-14:35 UTC. I wrote none of the judged code or text, posted nothing and left no claims under JUDGE-QUEUE/claimed, held or done.

| item | decision | reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-core-admin-PR-1000-rules | hold | The code is ready: tree 4a031e18 spells out `.rules` as ben-grande asked, and the reason for not moving the check into `Firewall.save()` holds in the code. The proof page (tracker aac253af) doesn't match attribution.json: it says the finding model isn't named and leaves out the verification. attribution.json names Gemini 4 Carbon for the finding, Kimi K3 and Claude Opus 5.5 for the verification, and Claude Opus 5.5 plus Gemini 4 Carbon for the replaced first commit. Fix (lane RESUBMIT-V3-core-admin): fill the item's models record from attribution.json, republish the page with models_step.py, re-point the body's proof link and requeue with the same tree. | pr-body 0 FAIL, 2 WARN; commit-msg 0/0 on both commits; shape 0 FAIL, 0 WARN |
| REV-193-MARMAREK-A2-revision-icccm | hold | The code is ready: tree 04b30a80 does what marmarek asked (`handle_unmap()` plus `XWithdrawWindow()`) and matches the clean shape round. (1) The session that wrote the commits, tests and proof page ran entirely on Claude Fable 5.1 (173 of 173 assistant messages), but the item, DECISION.md and the published proof page (badb581a) credit Claude Opus 5.5. (2) The body round's reader quoted four non-disclosure sentences, but RESPONSES.md says none, so "XWithdrawWindow() does both." and the xfwm4 reparent sentence stay unjustified. Fix (lane REV-193-MARMAREK-A2): correct the models record and proof page, delete or justify the quoted sentences, and requeue with the same tree. | pr-body 0 FAIL, 2 WARN; commit-msg 0/0 on both commits; shape 0 FAIL, 1 WARN |

## The WARNs, one sentence each
- PR 1000 body, W12 possessive ("the template's rules ... the disposable's directory"): this is in text that is already posted and that the 06:30Z verdict approved, and it doesn't change the hold.
- PR 1000 body, S6 semicolon ("have no `firewall.xml`; their rules have to be set again"): same already-posted text, and splitting it would be a writer's change, not the judge's.
- PR 193 body, S6 long sentence on the security-grounds sentence: the lane restored this sentence because a cut had removed the "what was shown" ground, so its length carries a required fact.
- PR 193 body, S6 long sentence on the disclosure: the disclosure rule asks for exactly one sentence.
- PR 193 shape, size WARN (32 changed non-test lines against e8336df4): 22 of them are the pure move into `handle_unmap()` that marmarek asked for, and the rest is one call and its comment. The lane's own log reported 0 WARN.

## Evidence
- Live reads (anonymous API) at 14:31Z: #1000 head 04f9be8b, last comment by another person 14:05:06Z (ben-grande); #193 head e8336df4, last 12:57:34Z (marmarek, an edit of 4946180773).
- Bundles fetched and checked on aws2: both heads, trees and diffs equal the shape-round inputs byte for byte. The commit messages match those inputs too.
- Transcripts read on aws2: /srv/lanes/RESUBMIT-V3-core-admin/attempt-5/out.jsonl (46 of 46 claude-opus-5-5) and /srv/lanes/REV-193-MARMAREK-A2/out.jsonl (173 of 173 claude-fable-5-1, 13:05:50Z-14:12:31Z). No item needed a lanes4 transcript.
- The style-check outputs are in this folder: style-1000-*.txt and style-193-*.txt.
- No council round was re-run.

## Notes for the orchestrator
- The earlier post verdict for #1000 (06:30Z) didn't compare the proof page's model table with attribution.json. The page posted then (e6bda377) probably has the same omission.
- The paired reply items (RESUBMIT-V3-core-admin-PR-1000-rules-reply, REV-193-MARMAREK-A2-reply-icccm) weren't judged here. They should wait until their revisions go out.

## Model record (this lane)
| step | model |
|---|---|
| all checks, verdicts, this summary | Claude Opus 5.5 (anthropic/claude-opus-5-5) |
