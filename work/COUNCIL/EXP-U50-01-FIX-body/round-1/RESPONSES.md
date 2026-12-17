# Round 1 responses (PR text), EXP-U50-01-FIX-body

Author: Claude Opus 5.5 (prose_writer.py; the writer gate found no Fable model). Critic: GPT 6.3 Astra, cut pass and reader, on the body and the title. RESULT: clean.

## Cuts on the body (13 applied)

The final body is `cut-pr-body.md` of this round with three restorations and one deletion:

1. "and bypass dom0 confirmation." restored to "and get past the decision the user makes in dom0." Security grounds: "bypass" reads as needing no user action, while what was shown needs the user's Enter on a prompt they can't see.
2. "On stock Qubes OS 4.3.2 ..., Enter approved the fully covered, focused prompt in all 10 trials." restored to "I showed this on Qubes OS 4.3.2 with stock packages ..., where Enter approved the fully covered, focused prompt in 10 of 10 trials." Security grounds, what was shown: with the cut text the style check fails (`security-grounds ... missing: what was shown`).
3. "A qube popup covered the screen centre. Enter came 1.5 s after the prompt gained focus." restored to "In the covered trials a qube popup covered the screen centre, and Enter came 1.5 s after the prompt gained focus." The cut made the sentence cover the no-popup trials too, which had no popup.
4. Deleted, per reader answer 6: "marmarek preferred this approach on QubesOS/qubes-issues#6768." The bare issue line at the end links the discussion, and the reply on #6768 links the PR.

The other ten cuts are taken as they are. The folds and the closing sentence are byte for byte what the critic saw. Final check: 0 failures, 1 warning (the closing disclosure sentence, which has to stay one sentence).

## Reader, body

1 to 3: match the intended reading.
4: matches without the deleted sentence (focus doesn't change, GTK can't list override-redirect windows, the dependency is already there).
5: partial cover: the popup in `test_qube_window_over_prompt` and `test_qube_window_moved_over_prompt` overlaps 20 px of a 200 px prompt. Brief overlaps: `test_qube_window_gone_before_check` and the moved-over-and-back case, and on bare metal the trials where the popup went away. Moving the prompt clear of a qube window that stays: checked with a scratch test on the final tree in the CI container (OK disabled right after the move, enabled after a fresh wait; `logs/scratch-move-prompt.log`, not part of the PR). Normal use: the no-popup trials on bare metal and the existing tests. A lost X connection: from the code, not tested: the prompt's GTK connection goes to the same X server, so the prompt can't outlive it; a failing xcffib call raises inside `can_confirm()`, so OK and Enter do nothing.
6: the marmarek sentence is deleted (item 4). "dom0 and GUI domains already have python3-xcffib." stays: the PR adds a dom0 Requires, and whether it pulls a new package into dom0 is what a maintainer weighs before taking it; one short sentence. The disclosure sentence always stays.
7: the after result is in the bold Testing and verification fold, where the maintainers asked testing information to go (marmarek, 15 Dec); the lead carries only what was shown, as the security grounds need.

## Title

No cuts. Reader answers 2 and 4 are "not stated", as expected for a title read on its own (only answer 1 gates a title). Answer 5's question about `[sec:mid]` is answered by the body's first paragraph.
