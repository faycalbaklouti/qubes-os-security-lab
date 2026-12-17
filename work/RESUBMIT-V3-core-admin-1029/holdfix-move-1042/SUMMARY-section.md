

## Hold fix 17 Dec ~20:30 UTC: #1042 conflict in the move PR body (RESUBMIT-V3-core-admin-1029-ben2-move-pr)

skills loaded: qubes-submission-council, qubes-description-quality, qubes-maintainer-review (overlap rule 3), clear-human-communication by reference 2026-12-17T20:10Z

The pre-judge held the new draft PR "Detach the old net qube in property-set:netvm [bug:low]" because it conflicts with our open QubesOS/qubes-core-admin#1042 and the body didn't say so. I confirmed the conflict: this branch's head 8bea6f57 against #1042's diff on the same base fb2b66d8 gives `CONFLICT (content): Merge conflict in qubes/vm/mix/net.py`, because both edit `on_property_pre_set_netvm` (holdfix-move-1042/conflict-check.txt). Following the orchestrator's decision of 20:06Z, the body now says "#1042 conflicts in `property-pre-set:netvm` (`qubes/vm/mix/net.py`). Once either merges, I'll rebase the other." It forces no merge order, and #1042 was not touched.

- Plan (holdfix-move-1042/PLAN.md): 3 `--kind plan` rounds by GPT 6.3 Astra. Round 3 was clean. Round 2 blocked because the trace folds lacked their commands (D2.1 item 5). I took the real commands from the proof scripts (pkg-arm.sh, run-c.sh, exp.sh) and left the output lines unchanged.
- Prose: 3 cut-only rounds by GPT 6.3 Astra (COUNCIL/RESUBMIT-V3-core-admin-1029-ben2-move-body-1042/round-1..3), all clean. Rounds 1 and 2 both cut the scope of "no handler refuses" back to a claim that is false on the base commit: `on_property_pre_set_netvm` already raises `QubesVMNotStartedError`, but only before any detach. Round 2's reader misread the cut sentence exactly that way. I restored the scope before rounds 2 and 3, and round 3's cut kept it ("Today, handlers can refuse only before the first detach."). The shipped body and title are round 3's cut byte for byte (body sha256 16128a02...), with no edit after it.
- Style-check on the final bytes: 0 failures, 0 warnings, so there is no WARN to answer.
- Code, branch, bundle, head_commit 8bea6f57 and tree ef1bd7e4 are unchanged. The item was updated in place with planned_sha256, the council rounds, a holdfix_1042 note and the model keys. The earlier body is kept as body-final.prev-*.md and the earlier item as holdfix-move-1042/item.prev-*.json.

Models for this hold fix (from this session): Claude Opus 5.5 wrote the plan, the conflict sentence, the restored fold commands, the scope restorations, every RESPONSES.md and the item update. GPT 6.3 Astra did plan rounds 1-3 and prose cut and reader rounds 1-3. No refusal fallback answered.
