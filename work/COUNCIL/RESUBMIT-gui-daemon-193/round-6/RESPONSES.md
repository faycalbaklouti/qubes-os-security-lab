# Responses, council RESUBMIT-gui-daemon-193, round 6 (arbiter, patch)

Written by Claude Fable 5.2 on 14 Dec 2026. Round result: blocking (GPT 6.3 Astra and Gemini 4 Neon, one blocking point each, the same one; Claude Opus 5.5 none). Tree under review: 3988cdb76f59a7fd2f37bc78f1fe9ce98bd23288 (commit 49243e3). No answer below changes the tree; one changes a sentence of the commit message (GPT 6): commit 39ccffe8455b35fe33454af29314c75eae08a7dc, same tree. `git diff --shortstat origin/main` before and after: 1 file, 40 insertions.

## Blocking (GPT 6.3 Astra and Gemini 4 Neon): tray docking has no pass on the shipped tree

Accepted, evidence only, as both critics say. The must-keep list, which contains the tray check, ran again on `main` and on tree 3988cdb7 with the panel in its normal state (`kit/t193k.sh`, `logs/run-must-keep.log` in the proof folder). The result is in the round-7 RESPONSES.md and the proof README. Code reading agrees with the critics: `handle_dock()` clears override-redirect before docking, and the new function returns at once when the flag is off.

## Non-blocking

GPT 6.3 Astra:
1. Race results resolved; link the test program and screenshots in the PR. In FACTS (facts 9, 10).
2. to 5. Owner, ordering, query cost, failure handling, the unmap and map sequence, one file, no C harness: all say keep. Kept.
6. "With i3 the qube can still move the window over the title bar until qubes-guid handles that event" claims more than the log shows. (a), accepted: the log shows only that 11 of 89 moves were handled before the clear, and the i3 screenshots are black (i3 draws no background and the window was not painted when the screenshot was taken), so no visible overlap was shown. The message now says "With i3, qubes-guid can still process a move before it clears the flag." The two blank i3 screenshots were removed from the proof folder. The PR text gives the count (FACTS fact 13).
7. Keep the message on behaviour and rationale, counts in the PR. Kept.

Gemini 4 Neon:
1. The "withdrawn a second earlier" row. The round's input file mixed up two rows. The proof README has them right: "withdrawn 1 s earlier maps again with override-redirect" passes on both builds (the window manager has already let go); "withdrawn and mapped with override-redirect at once" is the behaviour change (main: on the root window with the flag; revision: framed and managed). FACTS fact 14 uses the second row.
2. Commit message nits. (d): no edit unless another reason forces one; the message passed the checker with 0 failures and 0 warnings.

Claude Opus 5.5:
1. Tray docking. As above.
2. Identical 90 of 105 on both window managers. The proof README now says why: every wait from 0.5 ms to 10 ms gave 15 of 15 on `main` with both, and the no-wait tries never race.
3. Quantify the 11 i3 tries in the PR text. FACTS fact 13.
4. Who sends the messages in "after qubes-guid has handled MSG_UNMAP sent directly after MSG_MAP". (d): the paragraph's subject is the qube's requests (sentence 2, "qubes-guid accepts override-redirect in MSG_MAP"); no edit for this alone.
5. "frame" and "border". No change, as the critic says.
6. The reason for not reusing `moveresize_vm_window()` goes in the PR text. FACTS fact 8.

## Next

The shape round on this tree (round 7) ran at the same time and is clean. The must-keep rerun closes the one open point.
