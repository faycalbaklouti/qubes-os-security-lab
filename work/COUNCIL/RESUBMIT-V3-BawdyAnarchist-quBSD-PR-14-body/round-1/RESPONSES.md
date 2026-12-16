# Responses to prose round 1, RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14-body

Author: Claude Opus 5.5 (lane RESUBMIT-V3-BawdyAnarchist-quBSD), 16 Dec 2026. Critic for the cut pass and the reader test: GPT 6.3 Astra. The text was written by `prose_writer.py` (Claude Opus 5.5, clean context, run 4); I added only the last-line disclosure sentence.

## body.md

The reader restated the lead, so there are 0 open points. I take the cut text (`cut-body.md`, 10 cuts) as my text, with three changes, saved as `PR-14/body-r2.md` for round 2:

1. Restored "I reproduced this with the real broker:" in place of the cut's "With the real broker,". The cut removed the security grounds' "what was shown": the remaining clause no longer said that this was an observation, and `style-check --kind pr-body` fails `security-grounds` without it (D4.1; it failed the same way on writer run 2). Required fact, restored.
2. Rejoined the sentence the cut split in the testing fold ("... served in all 3 runs, and with the fix both were denied in all 3."). With the split, the fold had seven sentences; the user's standard is three to five. No words changed except the joining "and".
3. Deleted "`main` hasn't changed the broker since then ([file history](...))." It only says what was left unchanged, which the maintainer knows from their own history, and it was the sixth sentence of the fold. The fold now has five sentences.

Reader answer 6, sentences the reader would have skimmed:
- The spec sentence ("The broker's spec says the host-keyboard check \"prevents a malicious (but focused) jail ...\""): kept. It is the security grounds: the project's own statement that a focused jail must not read the clipboard without a paste, which is why this is `sec` and not `bug` (D4.1, D4.1a; the user's 14 Dec rule to say on what grounds an item is a security issue).
- The disclosure sentence: kept, as the round's own note says it always stays.

Reader answer 5 (would check that holding left and right Ctrl or Shift behaves correctly): no change to the text. With the fix, releasing one Ctrl key while the other is held clears the shared flag, so a paste is denied until Ctrl is pressed again. That fails closed and doesn't change the merge decision, so the facts keep it out of the body (FACTS.md L2). DECISION.md has the answer if the maintainer asks.

`style-check --kind pr-body` on body-r2.md: 0 failures, 2 warnings (W12 two possessives in the first sentence, S11 a quote plus a link in the spec sentence). Both stay: the two possessives name the two jails the boundary separates, and the spec sentence is a quote with its source. Answered again in SUMMARY.md.

## title.txt

No cut was proposed. Reader point 2 (what goes wrong, and for whom, is not stated in the title alone): rejected. A PR title here is the commit subject plus the tag (qubes-description-quality D2.1 and D6 row 11). The maintainer's own subjects state the change, not the symptom ("Disallow symlinks in the chflags query", `d2f7fdf`; "Tighten up assertions", `60ac0f3`). The body's first paragraph says what goes wrong and for whom. The same point got the same answer in RESUBMIT-V3-core-admin-linux-PR-250-prose, round 1. The title stays `Reset Ctrl/Shift state on key release in xephyr-xclip [sec:low]`, and round 2 reviews the body only.
