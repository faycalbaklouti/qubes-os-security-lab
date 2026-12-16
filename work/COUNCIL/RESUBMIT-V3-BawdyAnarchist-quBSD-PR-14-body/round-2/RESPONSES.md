# Responses to prose round 2, RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14-body

Author: Claude Opus 5.5 (lane RESUBMIT-V3-BawdyAnarchist-quBSD), 16 Dec 2026. Critic: GPT 6.3 Astra (cut pass and reader). RESULT: clean, 0 open reader points.

The final body (`PR-14/body.md`) is the cut text `cut-body-r2.md` with one restoration:

- Cut 2 replaced "I reproduced this with the real broker: a second Xephyr display" with "With the real broker, a second Xephyr display". Restored, as in round 1. The phrase is the security grounds' "what was shown" (D4.1), the one kind of fact the round's note allows to be restored. Without it, `style-check --kind pr-body` fails `security-grounds` ("missing: what was shown"). It is the same phrase round 1 restored, so this isn't new text. I didn't run a third round, because the cut critic removed this phrase in both rounds, and the rule for this step is to take the cut text and restore only a required fact.

The other 6 cuts are taken as they are: the precondition sentence, "treats released modifiers as held", the first testing sentence (it drops "on `ff1a077`", which the next sentence still names as the build that was tested before), the result sentence, "the clients ran `xclip` on the host", and "After:".

Reader answer 6 (skimmed): the spec sentence stays, because it is the security grounds (see round 1). The disclosure sentence stays, as the note requires.

Reader answer 5 (releasing one Ctrl key while holding the other): no change. It fails closed and is in DECISION.md, as answered in round 1.

Checks on the final body: `style-check --kind pr-body --repo BawdyAnarchist/quBSD --title "Reset Ctrl/Shift state on key release in xephyr-xclip [sec:low]"` gives 0 failures and 2 warnings (W12 and S11, answered in round 1 and in SUMMARY.md). The last line matches the disclosure form `Written with AI assistance: <one sentence>.` The testing fold has five sentences.
