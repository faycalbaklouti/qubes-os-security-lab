# Round 9, part E: answers (folder retracted)

Round 9 was clean: GPT 6.3 Astra "ready after the non-blocking changes", Gemini 4 Neon and Gemini 4 Carbon "ready". Answers by Claude Opus 5.5, 15 December 2026, 22:50 to 23:10 UTC.

The eight pages stay exactly as round 9 reviewed them. I drafted three of the suggested changes (RETRACTED-03 lines 23 and 25, RETRACTED-00f line 25, RETRACTED-00c line 39), but `council.py` now refuses rounds above 4 (user, 15 Dec: "tone down the multi model verification abit, right now it's using too many models and back and forths"). A change after the last clean round could not be reviewed, so I reverted the drafts; `cmp` shows all eight pages byte-identical to the round-9 tree. The points stay open as suggestions for the orchestrator.

## Non-blocking points

- GPT, Neon and Carbon, RETRACTED-03 line 23, "Three narrower defects remain in the upstream source" reads as current: not applied (see above). The next sentence names the two commits that were read (`afb1946`, `5b0fa85`). Suggested wording: "The audit found three narrower defects in the upstream source. It read them in qubes-core-admin at commit `afb1946` and in qubes-core-admin-client at commit `5b0fa85`:".
- GPT and Carbon, RETRACTED-03 line 25, "two settings" twice: not applied. Suggested wording: "A restore doesn't filter the tag `backup-restore-mgmt` or the feature `tag-created-vm-with` when they are set explicitly on a restored qube during the restore. `85-admin-backup-restore.policy:18,21` and `finalize_tags()` don't block or strip them."
- GPT, RETRACTED-00f line 25, a long sentence: not applied. Suggested wording: "So the patch index prefers the upstream fix. That fix is not an XSA, and the index lists it for `stable-4.22` only."
- Neon and Carbon, RETRACTED-00c, repository names in code font on line 39 and plain on line 41: not applied. Suggested change: plain text on line 39, as on the other rewritten pages.
- GPT, Neon and Carbon, the README credit line for XSA-552: kept. "Both advisories credit an automated scan run by AMD." is true for both advisories. The round-8 answer file had quoted an earlier draft; it is corrected to the published wording. The full XSA-552 credits, including the later report by another scanning service, are on the linked advisory, and the row stays under the 400-character limit of the render check.
- Carbon, README 00f row, the later XSAs: kept out of the row for its length; the page itself opens with them.
- Carbon, RETRACTED-00f, two of the six patches are already superseded in Qubes packages: kept. "Each one is needed only until the Qubes Xen package carries that fix" is true for all six, and the table below shows which package carries each one.
- Carbon, RETRACTED-00e "None of these" and the parentheticals on line 3 of 00c and 00f: kept. The colon brings in the list right away, and line 3 quotes the old labels so that a reader can recognise them.
- Neon, RETRACTED-03 fold, two parentheticals per sentence: kept; both are short counts and settings inside a fold.
- All three, the stale context screenshot: the delivered `renders/` folder has new renders of the final tree.
