# Prose round 2 responses, QubesOS/qubes-anaconda-addon#30 description

Input: `PR-30/body-round2.md`, the round-1 cut text with the changes listed in round 1's RESPONSES.md. Cut critic and reader: openai/gpt-6.3-astra. `RESULT: clean` (7 cuts applied, 0 not found; the reader restated what goes wrong and what the change does).

Final text: `PR-30/body.md` (sha256 79c4c21ffb60add6b6913fe81782a00ddef450177b763ca66aada55e9fb9f843) = this round's cut text with these changes only.

## Restored facts that a cut removed

1. Security grounds, the claim's status: cut 1 replaced "That stays possible even after the user unticks" with "This works even after the user unticks". "This works" states as shown what the runs didn't show (no keystrokes were typed into dom0; D4.3 and the claim bar). Restored "That stays possible".
2. Security grounds, what was shown: round-1 cut 2 replaced "dom0's qrexec log showed it allowed to dom0" with "recorded `allowed to dom0`", and `style-check` then failed with `security-grounds ... missing: what was shown`. Restored the writer's sentence.

## Deleted because the reader skimmed them (answer 6)

1. "The keyboard box starts ticked." After this round's cut 3 it no longer introduces the next sentence, and its fact (the start value is on when a USB keyboard is detected) is in the cause paragraph.
2. "The fix should cover both cases." It holds no required fact, and the reader was unsure whether both cases were tested; the testing fold says the reverse case wasn't run.

Kept although skimmed: "When sys-usb's keyboard connected, dom0's qrexec log ..." (security grounds: what was shown), "That's the default unless the system booted from a USB disk." (how common the precondition is), and the disclosure sentence, which always stays.

## Reader points 5 and 7

- Point 5 asks whether a user with only a USB keyboard can still unlock the disk after declining the keyboard. With the box unticked the USB keyboard doesn't work in dom0 at the passphrase prompt; that is the documented effect of the choice ("If you disable the option above, they will not function in Qubes"), not a change beyond the fix. The proof page shows it (screenshot 10) and says how the passphrase was typed. No change to the body.
- Point 7 would open the testing fold to see the result after the fix and the passphrase prompt. The fold has the before and after policy and qrexec decisions; the screenshots are on the proof page. No change.

## Checker on the final text (`PR-30/logs/style-pr-body.txt`)

`0 failures, 1 warning`: W12, two possessives in "When sys-usb's keyboard connected, dom0's qrexec log showed it allowed to dom0." Kept: it is the restored what-was-shown sentence as the writer wrote it, and both possessives name qubes, which W12 allows ("the qube's netvm is fine").
