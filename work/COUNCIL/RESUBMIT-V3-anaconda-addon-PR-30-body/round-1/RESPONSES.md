# Prose round 1 responses, QubesOS/qubes-anaconda-addon#30 description

Text written by `prose_writer.py` in a clean context (`MODEL.txt`: `claude-opus-5-5`) from `PR-30/FACTS.md`, the final diff and three merged bodies by this repository's maintainers (#26 and #23 by ben-grande, #25 by marmarek). It is the writer's second run, with a `--task` line on modality and the five-sentence testing fold (`PR-30/writer-task.txt`). The first run's text (`PR-30/body-writer-1.md`) was not used: it said a compromised sys-usb "can type into dom0", which the runs didn't show, and its testing fold had six sentences. The one disclosure sentence was added by this lane (Claude Opus 5.5) from its records before the round, so the round judged the text as it would be posted.

Cut critic and reader: openai/gpt-6.3-astra. `RESULT: clean` (12 cuts applied, 0 not found; the reader restated what goes wrong and what the change does).

## Why the cut text went to a second round instead of out

- The cut text's testing fold had seven sentences; the 15 Dec standard is three to five.
- Cut 12 turned "No keystrokes were typed into a dom0 window" into "No keystrokes entered a dom0 window", which reads like a test result instead of the case that wasn't tested.

Revision `PR-30/body-round2.md` (sha256 12e468ec5b3f2d4098279ed4b6a6321570fbf370ba6cfe1a435d1e438e9cc0d6) is the cut text with these changes only:

1. Deleted two sentences the reader skimmed (answer 6) that hold no required fact: "Unticking it is the screen's only way to block this path." and "#27 reworks greyed-out boxes and merges cleanly with this branch."
2. Kept two skimmed sentences that hold one: "That's the default unless the system booted from a USB disk." (security grounds: how common the precondition is, D4.1) and "The keyboard box starts ticked." (the precondition, and the antecedent of the next sentence, "The same setting ...").
3. Merged the three untested items of the fold into one sentence and restored their meaning: "I didn't type keys into a dom0 window, run the reverse case, or test real hardware, UEFI or newer dom0 packages." The fold now has five sentences.

Found after the round: cut 2 ("showed it allowed to dom0" to "recorded `allowed to dom0`") removed the wording of the what-was-shown slot, and `style-check` failed the revision on `security-grounds ... missing: what was shown`. It is restored after round 2 (see that round's RESPONSES.md).
