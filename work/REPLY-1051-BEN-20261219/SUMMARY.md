# REPLY-1051-BEN-20261219

Answer to ben-grande's question on QubesOS/qubes-core-admin#1051 (issuecomment-7860767830): what the benchmark arm "sk2" is and what it includes.

## Result
Queued `JUDGE-QUEUE/items/REPLY-1051-BEN-20261219-sk2.json` (kind comment, priority maintainer) with `/srv/qubes-lab/runs/completion-20261212/REPLY-1051-BEN-20261219/reply.md` (sha256 21ff165e...):

> Yes, pr1046sk is main with #1046 and #1051. sk2 is a package of the #1051 revision you approved. Apart from the unit tests, the only change from sk was removing the unused `import qubes.vm.adminvm` after building sk and pr1046sk. sk2 restarted about as fast as sk, with a median of 2478 ms over 10 runs, and passed the same behaviour checks ([proof](...README.md#how-it-was-tested)).
>
> Written with AI assistance (benchmarks by Claude Opus 5.5, reply by Claude Fable 5.1 with edits by Claude Opus 5.5, reviewed by GPT 6.3 Astra).

## State check
Last comment on #1051 is ben's (2026-12-19T04:23:14Z), re-checked before queueing. The PR is open with head 2acbbdfb866d, approved by ben at 04:13:44Z. The head tree cd15dcee matches the tree of 94482949, the commit the sk2 package was built from. The commits were only re-signed at 13:51 on 18 Dec. No earlier reply for #1051 is in the queue.

## Facts checked
- Proof page at tracker 7c3e0fffd: the Behaviour paragraph and results/lab/ab-sk2/ab.log show 10 restarts, median 2477.7 ms, 2460.5-2538.1.
- Own package diff (pkgdiff.txt, from RPMs whose sha256 matches ab.log): sk and sk2 differ in non-test code only by `import qubes.vm.adminvm` in qubes/vm/qubesvm.py. pr1046sk has the #1046 changes plus that same import, so it was built from the earlier sort-key code too, and the reply says so.
- No duplicate: this is the first reply to this comment.

## Process
PLAN.md, FACTS.md, prose_writer.py draft (reply.v1.md), lane edit (reply.round1-input.md), council round 1 clean, RESPONSES.md, v3 (reply.round2-input.md), council round 2 clean (both cuts rejected with reasons), reply.md byte-identical to the round-2 input. There was no plan council round: the reply decides nothing (it confirms and explains), and the brief asked for one text round. style-check --kind reply: 0 FAIL, 0 WARN, also with --all-linguistics, so no WARN needs an answer.

## Models used
| step | model |
|---|---|
| state check, fact check, package diff, fact sheet, plan | Claude Opus 5.5 (this lane; session messages: {'claude-opus-5-5': 29}) |
| benchmarks reported in the reply | Claude Opus 5.5 (PERF-QUBESD-START-MORE-20261218, per its proof page) |
| reply draft | Claude Fable 5.1 (prose_writer.py, MODEL.txt claude-fable-5-1) |
| edits (sentence split, sk2 median, round-1 decisions) | Claude Opus 5.5 (this lane) |
| review, rounds 1 and 2 | GPT 6.3 Astra (cut pass and reader test) |
| refusal fallback | none |

Nothing was posted, pushed or mailed, and nothing was sent to Matrix. No proof folder is new; the reply links the published page.

## Hold fix 1 (19 Dec, pre-judge hold "REPLY-1051-BEN-20261219-sk2 (automatic round 1)")
The pre-judge pointed out that sk and sk2 also differ in qubes/tests/api_admin.py. Sentence 3 now starts with "Apart from the
unit tests," (the judge's wording). Nothing else changed. The thread was re-checked: the last comment is still ben's
(04:23:14Z), and the PR is open at head 2acbbdfb866d.

- PLAN.md has a hold-fix section (options A, B and C, A chosen).
- Plan council round 3 (GPT 6.3 Astra) blocked on one point, T7: the old reply.md still lacked the fix. Its fix proposal is
  the wording now in reply.md. Three non-blocking points were answered in RESPONSES-round3.md, which is also in council
  round-3/RESPONSES.md. The lead stays as it is, and the 2478 ms number stays because the brief asks for it.
- The text round on the revised reply (round 4) was refused by council.py: "COUNCIL-ROUND-CAP ... councils stop after
  round 3" (council-r4.log). This is an open point for the orchestrator, recorded in the item as "open_decision".
- style-check --kind reply on the revised reply.md: 0 FAIL, 0 WARN, also with --all-linguistics.
- The item file was updated in place, with priority maintainer and the new body_sha256 21ff165e. The disclosure line is
  unchanged and still accurate (edits by Claude Opus 5.5, reviewed by GPT 6.3 Astra).

| step (hold fix) | model |
|---|---|
| state re-check, plan, qualifier edit, responses | Claude Opus 5.5 (this lane) |
| plan review, round 3 | GPT 6.3 Astra |
| text review of the revised reply | not done (round cap) |
| refusal fallback | none |


## Round 4 (granted by the orchestrator, 19 Dec 04:51Z)

Council round 4 (--kind reply, cut pass and reader test, GPT 6.3 Astra) on reply.round4-input.md, which is byte-identical to
reply.md: clean, 0 open reader points. None of its three cuts were taken (RESPONSES-round4.md): cuts 1 and 3 repeat the cuts
round 2 rejected, and cut 2 is accurate but not needed, because the hold asked for one qualifier. style-check --kind reply on the final
text: 0 failures, 0 warnings. Thread re-checked after round 4 with the anonymous API: PR open, head 2acbbdfb866d, updated_at
04:23:14Z, last comment ben-grande 7860767830. The queue item JUDGE-QUEUE/items/REPLY-1051-BEN-20261219-sk2.json is replaced in
place: priority maintainer, body_sha256 21ff165ea1c4afb2c36cbfddae550353995903545c05543f94a6f1a79c5e2c68, council record with
round 4, open_decision removed, models.review updated. council-r4-precap.log keeps the earlier refusal from before the grant.

Models for this step: council round 4 by GPT 6.3 Astra; responses, item update and this summary by Claude Opus 5.5 (this
lane's session, no refusal fallback). The reply text is unchanged, so the disclosure line stays as it is.
