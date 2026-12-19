# SUMMARY: PREJUDGE-20261219-0413-1 (19 Dec 2026)

| Item | Decision | Reason | style-check |
|---|---|---|---|
| REV-1047-BEN-R2-pr1047-revision (QubesOS/qubes-core-admin#1047, pr-revision, priority maintainer) | hold | Code, tree 2cd66334, carried commit and councils pass. The attribution is false: prose_writer.py's log says claude-fable-5-1 wrote the two new body sentences, but the item's `models` record and the body's disclosure say Claude Opus 5.5 wrote the text. Lane REV-1047-BEN-R2-20261219 should name Fable 5.1 as a text writer in both, re-run style-check and requeue. | commit-msg: 0 FAIL on all 12 commits (prefix WARN on vm/adminvm:, ext/pci: x2, ext/block:). shape: 0 FAIL, 4 WARN (size, old-tests, private, lead; from earlier unchanged commits or the body). pr-body: 0 FAIL, 11 WARN (the same 11 as the posted body: lead, T1, W12 x3, S6 long sentence, S6 semicolon x5 on the disclosure line). |

Verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/REV-1047-BEN-R2-pr1047-revision.json (pr_head_seen 93d29d8e, last_other_activity_seen 2026-12-19T03:41:00Z).

## How the hold can be cleared
The fix is small. In the item's `models` record, the "PR text changes" entry should say Claude Fable 5.1 (prose_writer.py) wrote the two sentences and GPT 6.3 Astra cut them. The body's last line should name Claude Fable 5.1 next to Claude Opus 5.5 as a writer of this text. Then the lane re-runs style-check --kind pr-body and requeues with the new body sha256. Nothing in the code or the bundle needs to change.

## Follow-up for the reply judge (not my item)
REV-1047-BEN-R2-reply-cache has the same error. council-logs/prose-writer-reply.log says `WRITER-OUT reply.writer.md model=claude-fable-5-1`, but replies/reply.final.md says "reply written by Claude Opus 5.5". It depends on this revision anyway.

## Evidence
- Transcript of lane REV-1047-BEN-R2-20261219 on aws2 (/srv/lanes/.../out.jsonl): 445 assistant messages, all anthropic/claude-opus-5-5; no Gemini. The lane ran on aws2, so lanes4 doesn't matter here. prose_writer.py (lines 61-62, 119) collects the models from the assistant messages of its own run, so its "model=claude-fable-5-1" line names the model that actually wrote the text.
- Bundle verified in a scratch clone (log: bundle-check.log here): range-diff "=" for commits 3-12; carried 0dd22196 = fe4b39ea by author, date, message sha256 334032f3 and patch-ids; fe4b39ea is not on main.
- Councils: plan r1 (2 blocking points, both answered), patch r1 and r2 clean, shape r1 ship for 2cd66334, body r1 clean; body.final.md = the cut text with PROOF_URL replaced. The critic was openai/gpt-6.3-astra in every round.
- Final anonymous API read at the time of the verdict: PR open, draft, head 93d29d8e; the newest activity by a person is ben's review 6421327904 at 03:41:00Z.

## Models used for each step
| Step | Model |
|---|---|
| Every check, the style-check runs, the verdict and this summary | Claude Opus 5.5 (anthropic/claude-opus-5-5; all 63+ assistant messages in this lane's transcript, no fallback) |

Scratch clone under /srv/lanes/PREJUDGE-20261219-0413-1/work on aws2 is deleted after this run.
