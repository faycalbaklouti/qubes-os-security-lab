# RESPONSES: council DISCLOSURE-REVIEW-20261217-plan, round 2 (plan)

Critic: openai/gpt-6.3-astra (actual gpt-6.3-astra). 4 blocking and 9 non-blocking points, each answered. PLAN.md is revised for round 3.

## Blocking

1. Unknown authorship was treated as established independence. Accepted. The plan now says: "None of the 50 recorded patches of 10-16 Dec was written by GPT. The writers of #21's head, of the 10 Dec revisions of gui-agent-windows#15 and #16 and core-agent-windows#20, and of the five standalone patches are unknown." So no text calls those reviews cross-family, and every such item stays on hold. Any replacement needs a documented writer and a review by another family on its final tree before submission, as the #21 handoff says.
2. The counts of standalone patches didn't match. Fixed. There are six posts and five patch sets, because the two #9717 comments report one prototype, and all five reviews blocked. The round-1 sentence "Three reviews found blocking problems" was written before the rust-vmm and #9717 reviews finished, and the plan's table now gives the mapping. The round-1 RESPONSES.md stays as it is, and this answer records the correction.
3. Open revision reports were exempted from the disclosure rule. Accepted. The plan now says: "Closed and superseded reports stay unchanged. Open revision reports still need a disclosure check." Of those reports, gui-agent-windows#15 c7593644894, #16 c7592437477 and core-agent-windows#20 r4876727423 have a review of the exact reported tree, and none has a recorded writer (attribution-v1: "the original commit was written by an unrecorded session"; the RESUBMIT-V3 items: "revision 582914b6 writer unknown", "revision dc8ae589 writer not recorded", "applying omeg's one-line suggestion into head 5c563688: not recorded"). Each gets its own hold for that reason, and no review is credited to a superseded revision.
4. "The user stopped non-security submissions" was broader than the standing rules. Answered with the narrower instruction that governs this lane. Its brief (REMOTE LANE CONTEXT) says: "Non-security submissions are stopped (user decision, 14 Dec): for a non-security finding write a tracker note (what breaks, how to see it, the patch, test results) instead of preparing a PR, issue or patch mail; queue judge items only for verified security fixes and for replies we owe a maintainer." All five standalone patches are non-security (the issues are tagged [bug:low] and [bug:mid], and the split-ssh filter and the #11352 and #9717 work are hardening or outside the threat model). The plan also says, in your words: "All five reviews found blocking problems. The original writers are unknown."

## Non-blocking

1. Lead: fixed. The plan now opens with the four comments.
2. Headings: fixed ("Correcting an incomplete disclosure", "Reviewing a previously unreviewed change").
3. Only the final sentence changes, the code reviewer is named apart from the text reviewer, and the Gemini review stays in the proof record: already the case (p1-p4 artifacts and RESPONSES). SUMMARY.md asks the docs lane to add Gemini 4 Neon's round-1 shrink to the builder-gentoo#15 proof page.
4. "Its live sha256": reworded as "The current comment matches the posted bytes by SHA-256".
5. #1029 wording: reworded as "GPT 6.3 Astra reviewed the final wording". GPT 6.3 Astra did trim the earlier version (RESUBMIT-V3-core-admin-1029-reply/round-1 applied its cuts), so "trimmed by GPT 6.3 Astra" stays true.
6. #21 and #20: #21 stays on hold, as the handoff says. For #20, SUMMARY.md asks the docs lane to list the 17 Dec shape review of tree 3209f9b6 on the proof page, kept apart from Claude Opus 5.5's earlier defect check of the approved code.
7. "Nothing needed" reworded as "These replies report no code change". The #21 comment describes a prototype run and offers no prototype code.
8. The groups stay separate in REVIEW-TABLE.md.
9. The counts in the plan are replaced by each patch's decisive blocker, and the other findings stay in the linked reviews and notes.
