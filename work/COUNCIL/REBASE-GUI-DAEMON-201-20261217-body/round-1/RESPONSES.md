# Responses, council REBASE-GUI-DAEMON-201-20261217-body round 1 (prose)

Author: Claude Opus 5.5 (this lane; the draft came from prose_writer.py in a clean context, model claude-opus-5-5, with two edits by this lane before the round: the opening frame moved after the main clause, and the closing line given its required "Written with AI assistance:" start). Critic and reader: GPT 6.3 Astra (council.py's assigned critic; prose rounds record no actual-model field). RESULT: clean, the reader restated the lead.

The posted text is `body.md` (sha256 97fb2a691e460e227fc4f354e9dfaccce904e5a3083f1436cdf4271d52eab107): this round's cut text with the three edits below, each one the round's "Next step for the author" allows.

## Cuts (11 applied)

1. DELETE " and tooltips": accepted.
2. `--help` text "which the man page is generated from" → "`--help`, the source for the man page": accepted.
3. DELETE "With the name in the list, a popup still shows through.": accepted; the reader still restated that a remapped popup goes above a locker qubes-guid recognizes. The deletion left a leading space on the paragraph; removed (whitespace only).
4. "When a qube maps a popup again ..." → "A remapped popup is often already below the locker because unmapping preserves the stacking order.": accepted.
5. "`restack_windows()` stops at the popup and misses the screensaver ...": accepted.
6. The two sentences on restacking before the map → one sentence: accepted.
7. "... but that report is about notifications. I tested qube popups, not notifications, so this PR is related to the issue but doesn't fix it." → "This fix covers qube popups and doesn't fix that issue.": **restored in part.** The replacement changed the claim from "not tested with notifications" to "doesn't fix", which no test shows (cuts must keep every claim as it is). The untested notifications are the one case a reviewer would assume was tested, and they are why the trailer says "Related to" instead of "Fixes". Text now: "I haven't tested notifications, so this change may not fix that report."
8. "I ran this on Qubes OS 4.3.2 on real hardware, in dom0 ..." → "I tested in dom0 on Qubes OS 4.3.2 hardware ...": **restored in part.** "4.3.2 hardware" drops "real hardware", the scope of the run (the earlier runs of this PR were in a virtual machine or used a stand-in lock window). Text now: "I tested in dom0 of Qubes OS 4.3.2 on real hardware, with xfwm4 and the xfce4-screensaver lock screen."
9. "one after the other" → "in order": accepted.
10. The `main` result sentence shortened: accepted (it now names the blank lock screen too).
11. "Unlocked, the popup is still the top-most window, and the checks from #193 give the same results ..." → "Unlocked, the popup stays on top. The #193 checks match `main`.": accepted.

## Reader

- Answers 1 to 4 restate the problem, both causes, the change and the reason; nothing to change.
- Answer 5 (what the reader would check): new and remapped popups below an active locker, menus on top when unlocked (both in the Testing fold and the proof page), `xscreensaver` (listed as not tested), the fit with #194 (see below).
- Answer 6, skimmed sentences:
  - "A user reported notifications above the lock screen in QubesOS/qubes-issues#10465.": kept, with the restored clause of cut 7: it carries the untested case and explains "Related to".
  - "#194 (still open) adds `kscreenlocker_greet` to the same default list.": **deleted**; it holds no security ground, behaviour change or untested case, and #194 is visible to the maintainer anyway.
  - The disclosure sentence: stays, as required.
- Answer 7 (how the tests tell a brief flash from a popup that stays above): the run samples the stacking order continuously, about 1,300 times a second on the branch, and grabs whole frames at 150 to 250 a second at the same time. The plain fold, which the reader saw collapsed, quotes both counts per 30 s run, and the branch has 0 samples above the lock screen and 0 frames with the popup. No text change.

`body.md` against this round's `cut-body-draft.md`: 3 lines differ (the leading space, cut 7 with the #194 deletion, cut 8). style-check `--kind pr-body`: 0 failures, 1 warning (S6 long_sentence on the disclosure line, which the rules require to be one sentence).
