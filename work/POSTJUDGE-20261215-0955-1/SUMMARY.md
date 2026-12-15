# POSTJUDGE-20261215-0955-1: summary

One item judged. It's a security comment on someone else's open PR, and the verdict is post.

| Item | Kind, target | Decision | Reason | Style check |
|---|---|---|---|---|
| EXP-U41-01-FABLE | comment, QubesOS/qubes-core-admin#1013 | post | A malicious backup restored in paranoid mode sets `sriov-pool`, and with the PR dom0 then assigns a VF to the restored template's disposables. The restore policy otherwise refuses that assignment. It was shown live on Qubes OS 4.3.2 with an emulated igb NIC and confirmed by another model family. The text is the clean round-9 artifact plus the published proof permalink. The thread hasn't moved since 12 Dec. | `--kind comment --sec`: 0 FAIL, 1 WARN |

The verdict file is `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/EXP-U41-01-FABLE.json`. It approves body sha256 f8b064b8b555a6b38477bfbdb4b4bd90796f31dd84b5cf13489828512dc75b3b, with grounds_check pass and priority `sec:low, agrees`.

The only WARN is S6 (long sentence) on the `Written with AI assistance (...)` line. That line has to be one sentence that lists every step and model.

## What I checked at the final read (2026-12-15 10:04 UTC)

- **PR state:** the PR is open at head b4f3f4ce. It has 7 comments and 1 review, and the last activity is Zrubi's comment at 2026-12-12T10:23:40Z. No comment has been added since then, and none of the comments is ours. The only timeline event by us is the cross-reference from the tracker proof commit 078ae753.
- **Issue #9963:** QubesOS/qubes-issues#9963 is still open, so the comment's sentences about it are still correct.
- **Duplicates:** `docs/submissions.md` (07:25 UTC) has no entry about #1013 or SR-IOV. The two earlier EXP-U41 comment items are held and superseded, and neither of them is in `done` or `claimed`.
- **Proof page:** the README at tracker commit 078ae753 answers HTTP 200. Its sha256 equals the lane's artifact, 0530da8a. It shows both journal lines and every fact the comment states.
- **Code claims:** I read the code in the lab's clones.
  - `qubesadmin/backup/restore.py` sets every feature from the backup without a filter.
  - `85-admin-backup-restore.policy` allows `admin.vm.feature.Set *` and has no device rule.
  - At the PR head, `qubes/ext/sriov.py` reads the template's `sriov-pool` and assigns the VF as `required`.
- **Council:** round 9 is clean: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 all answered ready. The live comment.md differs from the round-9 input only on the proof line, where `TRACKER_PROOF_URL` became the permalink.

## Steps and models, from the transcripts on aws2

| Step | Model (assistant messages) |
|---|---|
| Finding (EXP-U41) | Gemini 4 Neon (229) and Claude Fable 5.2 (135) |
| Verification (EXP-U41-ver) | Claude Opus 5.5 (69), GPT 6.3 Astra (50), Claude Fable 5.2 (3) |
| Writer lane, attempt 1 (texts superseded) | Claude Opus 5.5 (108), Claude Fable 5.2 (56, two routes) |
| Writer lane, attempt 2 (final comment.md, live runs) | Claude Fable 5.2 (200, two routes), Claude Opus 5.5 (110, two routes) |
| Writer lane, attempts 3-5 | Claude Fable 5.2 only; every turn ended in error and nothing was written |
| Writer lane, 15 Dec finish (one README sentence, round 9, queue item) | Claude Fable 5.1 (48) |
| Review (council) | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, Claude Fable 5.2, per each round's SUMMARY.md |
| This judgement | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |

No Gemini span appears in the writer lane. The Gemini-written comment in EXP-U41 belongs to the held, superseded item. The comment's disclosure line leaves out Claude Fable 5.1. That model changed no sentence of comment.md; on 15 Dec it only re-read the code claims. I count that as a re-check, not a step that needs disclosure.

No mail item was among my items, so the mail judge has nothing from this lane.
