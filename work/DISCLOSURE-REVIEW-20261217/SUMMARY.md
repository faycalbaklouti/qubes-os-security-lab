# SUMMARY: DISCLOSURE-REVIEW-20261217

skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication, qubes-code-quality 2026-12-17T02:20Z (no compaction since)

## Result

The search found 386 AI-written posts by faycalbaklouti since 10 Dec. style-check fails 116 of them on the disclosure. Three fail the 17 Dec check, and all three were on the orchestrator's list. A wider scan found one more of the same pattern: qubes-builder-gentoo#15 comment 7765178269, which says "change" and so passes the checker. REVIEW-TABLE.md has one row for each of the 128 candidates.

Four comment-edits are queued. Each changes only the disclosure sentence, adding the review the comment's code change had: GPT 6.3 Astra's shape review, verdict ship, on the pushed tree.

| item | post | change reviewed |
|---|---|---|
| DISCLOSURE-REVIEW-20261217-p1-core-admin-1000-r4951519200 | QubesOS/qubes-core-admin#1000 review comment 4951519200 | tree 4a031e18 (code by Claude Opus 5.5) |
| DISCLOSURE-REVIEW-20261217-p2-desktop-linux-manager-366-c7787897552 | QubesOS/qubes-desktop-linux-manager#366 comment 7787897552 | tree 69378b22 (commits by Claude Fable 5.1) |
| DISCLOSURE-REVIEW-20261217-p3-app-linux-split-ssh-3-c7780729994 | QubesOS/qubes-app-linux-split-ssh#3 comment 7780729994 | tree e519a7d4 (code by Claude Opus 5.5) |
| DISCLOSURE-REVIEW-20261217-p4-builder-gentoo-15-c7765178269 | QubesOS/qubes-builder-gentoo#15 comment 7765178269 | tree b6937a1 (code by Claude Opus 5.5) |

Five of the orchestrator's candidates report no code change, and their text was cut by another family, so they need nothing: #1000 r4946974610, #1029 r4947852989 and r4947856162, #366 c7780496333, and #21 c7762764878, which describes a prototype run.

For core-admin#1029 c7788648817, GPT 6.3 Astra reviewed the final wording, including the clause reworded after the last round. The round is clean. Its one cut is rejected, because "detaches and reattaches" isn't what the patch does. The disclosure matches the records, so no edit.

## Reviews this lane ran

- core-agent-windows#21, tree 877c3072, had never been reviewed by another family. GPT 6.3 Astra's shape review requested changes, with 3 blocking points:
  - documents lose their system handler, which omeg's 14 Dec comment asks to keep;
  - the edit counts as finished when the launched process exits, so the write-back and the delete can come too early;
  - commit 3705af15 carries "Co-authored-by: sisyphus-dev-ai".
  Nothing is pushed or edited. The rework record holds code and text for omeg's answer to our 16 Dec question. HANDOFF-core-agent-windows-21.md lists the findings and the body fixes for the revision. The body's own heading also fails style-check, so a disclosure-only edit couldn't pass anyway.
- core-agent-windows#20, posted tree 3209f9b6: GPT 6.3 Astra approved it with 0 blocking points. The body's "review by Claude Opus 5.5 and GPT 6.3 Astra" now holds for the code.
- Five patches offered outside a PR, written by unrecorded sessions. GPT 6.3 Astra requested changes on all five, so each has a tracker note in notes/ and stays on hold:
  - rust-vmm/rust-vmm#221: atomic loads through read-only mappings, among 7 points. QubesOS/rust-vmm#1 should be checked against the same points.
  - TrenchBoot/grub#49: the grub-sl backport diff doesn't match its stated base.
  - The split-ssh agent filter offered in qubes-issues#1962: patch 1 alone breaks destination-constrained keys, and the filter lost more parallel logins than stock (36 of 60 against 52 of 60).
  - The #11352 firewall patch: it also blocks new connections of qubes already attached.
  - The #9717 Stage 1 prototype: patch 13 drops the privcmd default before a compatible libvchan ships.
  All five are non-security. The lane brief stops non-security submissions and asks for a tracker note instead. No record names the writers, so no disclosure that passes the 17 Dec check can be written for their posts.

## Holds (12, reasons in REVIEW-TABLE.md)

- #21 body, plus two comments that report #21's current head (c7596428280, qubes-issues#11364 c7613516406): waiting for omeg.
- Three revision reports whose exact tree has a review but whose writer isn't recorded: gui-agent-windows#15 c7593644894, #16 c7592437477, core-agent-windows#20 r4876727423.
- The six posts of the five standalone patches.

## For the orchestrator

1. A post_apply.py gap. Item p1 is a pull-request review comment (discussion_r4951519200). post_apply.py reads and edits only issue comments (/issues/comments/<id>), which returns 404 for this id, so the executor will hold it. The endpoint is /repos/QubesOS/qubes-core-admin/pulls/comments/4951519200. Either post_apply.py picks the endpoint from the item's comment_type, or a judge applies it by hand with the same checks.
2. A maintainer answered us. DemiMarie commented on QubesOS/qubes-builder-gentoo#15 at 2026-12-17T00:15:14Z: "`sequoia-sqv` in the images is a good idea." This answers our comment 7765178269, which left sqv out. Our comment 7792864269 (02:28:48Z, item RESUBMIT-V3-builder-gentoo-PR-15-sqv-reply) already answers it, so no reply is owed.
3. The lane plan's council ran its 3 allowed rounds. Round 3 ended with 3 blocking points, answered in COUNCIL/DISCLOSURE-REVIEW-20261217-plan/round-3/RESPONSES.md:
   - every pointer comment checked against its own tree: all five linked PRs were revised on 16 Dec, so those reports are superseded;
   - #20 evidence recorded;
   - #1029 review record cited.
   No round 4 ran. None of the points concerns the four queued edits, which the critic endorsed in all three rounds.
4. Docs lane, two proof pages:
   - builder-gentoo#15: also list Gemini 4 Neon's round-1 shape review (it requested changes on an earlier tree).
   - core-agent-windows#20: list GPT 6.3 Astra's 17 Dec approval of tree 3209f9b6, separately from Claude Opus 5.5's earlier defect check.
5. Follow-up, not done here: 37 older posts on open threads (10-14 Dec) need nothing under the 17 Dec rule but fail the 15 Dec form (a bare disclosure, or no model named on an issue); the other 9 are among the holds. Closed threads (66) aren't reworked, as in the qubes-manager#487 precedent.
6. Checker gaps, for whoever owns style_check.py:
   - CODE_CHANGE_RE misses a disclosure that says just "change" (builder-gentoo#15).
   - Issue bodies aren't checked for a named review when they say AI "wrote the fix" or "wrote the patch" (rust-vmm#221, TrenchBoot/grub#49).
7. Skipped, with no disclosure line at all: fwupd/fwupd#11575 (our closed PR) and palainp/qubes-mirage-dnshole#14 comment 7676368626. Neither is logged as manual in ACTIONS.md. Please check whether the user wrote them.

## style-check warnings on the queued texts (all 0 failures)

- p1: 2 W11 (identifier density) in sentences of the posted reply that this edit leaves unchanged.
- p2: 1 S6 (long sentence) on the disclosure sentence. The rule makes the disclosure one sentence, and splitting it would break that form.
- p3: no warnings.
- p4: 1 W11 in an unchanged sentence of the posted reply; 1 S6 (long sentence) on the disclosure sentence, which stays one sentence as the rule requires.

## Model record (from the transcripts)

| step | model |
|---|---|
| search, classification, records, plan, notes, handoff, new disclosure sentences | Claude Opus 5.5 (this lane; every assistant message of /srv/lanes/DISCLOSURE-REVIEW-20261217/out.jsonl is anthropic/claude-opus-5-5) |
| plan critique, rounds 1-3 | GPT 6.3 Astra (actual gpt-6.3-astra) |
| cut-only rounds p1-p4 and the #1029 clause review | GPT 6.3 Astra (actual gpt-6.3-astra) |
| shape reviews of #21 and #20, patch reviews of the five standalone patches | GPT 6.3 Astra (actual gpt-6.3-astra) |

No refusal fallback answered any step. The anonymous API was used for about 40 calls and 4 searches. Nothing was posted, pushed or mailed, and no subagent was started.

## Hold fix, 17 Dec 03:3x UTC (p4, builder-gentoo#15 c7765178269)

The pre-judge held p4 for two reasons. The sentence named only GPT 6.3 Astra as reviewer, and the thread had moved on. The new sentence names Gemini 4 Neon, which reviewed the earlier tree 3d495b3 (shrink, the dash-name bypass), and GPT 6.3 Astra, which reviewed the pushed gpg tree b6937a1 (ship). It says "gpg change" and "final gpg version" because the head is now the sqv revision 18fb208, which has its own disclosure in comment 7792864269. That comment already answers DemiMarie's 00:15Z comment, so no maintainer-priority lane is needed. last_other_activity_seen stays at 00:15:14Z, and our 02:28:48Z reply is recorded separately. The body is unchanged and the live sha matches old_body_sha256. Records are in holdfix-p4/.

| step | model |
|---|---|
| hold-fix plan, new disclosure sentence, item update | Claude Opus 5.5 (this session, claude-opus-5-5) |
| plan critique, rounds 1-2 | GPT 6.3 Astra (actual gpt-6.3-astra) |
| cut-only round on the new text | GPT 6.3 Astra (actual gpt-6.3-astra) |
