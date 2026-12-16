# REV-193-MARMAREK-A2-body-r3 round 1 (prose: PR body, cut-only with a reader test): responses

Author of the body: Claude Opus 5.5 (anthropic/claude-opus-5-5), through `/srv/lanes/prose_writer.py --item REV-193-MARMAREK-A2-body-r3 --kind pr-body`, lane REV-193-MARMAREK-A2, session 01a27cc4 on aws2, 2026-12-16 about 03:52Z. Cut critic and reader: GPT 6.3 Astra. RESULT: clean (0 open reader points).

Answers written on 2026-12-16 about 07:21Z by Claude Opus 5.5 (session 01a27db7), after the pre-judge noted that this folder had no RESPONSES.md. They record the three edits made to the cut text when the round ran (03:56Z). The final body differs from cut-body-r5-input.md only by those three edits (`diff` checked at 07:20Z). Then there is the later link fix in the last section.

## How the artifact was made

- The writer saw only the writer card, FACTS.md (round inputs), the diff of commit c56d250f and marmarek's merged bodies #177, #173 and #168. Output: body-writer-r3.md.
- Three placement fixes before the round, which a cut-only round can't make: "I reproduced this" before the shown clause (security grounds need what was shown), the second behaviour change as its own paragraph, and the disclosure sentence after `Fixes`. Result: body-r5-input.md, the round's artifact.

## The cuts (14 applied, 0 not found)

All 14 are taken as cut-body-r5-input.md has them, with two restorations:

- Cut 1 removed "I reproduced this", the part of the security grounds that says the effect was shown (D4.1; style-check security-grounds FAILs without it). Restored, keeping the rest of the cut: "I reproduced this on Qubes OS 4.3.2 with xfwm4: a test program replacing the GUI agent covered the qube name and most of its window's frame without user action."
- Cut 10 changed "and the qube then maps it" to "the qube may map it again". That case needs the map: the pending flag stays set only because the qube maps the window after the restore, and "may" makes that step sound optional. Restored "then", keeping the cut's "again": "If the qube unmaps a minimized window and the user restores it from the taskbar, the qube then maps it again." This is the behaviour change a reviewer has to weigh, so it is a required fact.
- The other 12 cuts keep the security grounds, both behaviour changes and the testing facts. Checked against FACTS.md and the published logs (tracker 8abb59f5): each line of the log fold is in run 1 (`[main]` 5/5 and 88/105), run 3 (`[main-i3]` 101/105) or run 6 (`[main-again]` 5/5 and 30/30, `[final]` 0/5 and 0/105, `[final-i3]` 0/105).

## The reader's answer 6 (sentences skimmed)

- "A real X client using the qube's own GUI agent behaved the same way.": deleted, as the round's rule asks. It holds no required fact, and the proof page has that run.
- "That map has no effect and sends no MapNotify.", "The pending flag stays set until the next map, so the next override-redirect remap is managed too." and "The remap after that is a popup again.": kept. Together they are the second behaviour change and how long it lasts (one remap). That is a required fact, and the reader's answer 5 asks exactly whether the flag can stay set.
- The disclosure sentence: kept (it always stays).

## Reader's other answers

- Answers 1 to 4 restate the attack, what was shown and its limit, what the change does, and why the mapped check alone isn't enough, so the lead stands.
- Answer 5 asks whether the pending flag can stay set indefinitely, how the serial comparison handles wraparound, whether popups suffer from rapid remaps, and about other window managers. No text added, because this is a cut-only round. The flag clears at the next MapNotify of that window. While it is set, the only effect is that the window can't get override-redirect, so it stays managed. `(long)(ev->serial - map_request_serial) >= 0` is the usual wraparound-safe comparison. The rapid remap is the first behaviour paragraph, and the untested window managers are named in the testing fold. If marmarek asks, the answer goes in the thread.
- Answer 7 asks for the screenshots and the two ways a frame is kept. Both are in the testing folds: the minimized case and the race case have log lines, and the screenshot pair is linked.

## Final text as the round left it

body.md, sha256 602e733b36aa3522c7a568a01b88d71632da5e7b1bd8f0f8db3fdfa587cb28a9. style-check pr-body: 0 FAIL, 1 WARN (S6 long sentence on the one required disclosure sentence). The title is unchanged since prose rounds 2 and 3 of REV-193-MARMAREK-A2, which had it in their inputs.
