# Responses, council RESUBMIT-V3-core-admin-PR-1036-prose round 1 (prose, cut-only)

Written by Claude Opus 5.5, 2026-12-16. The text was written by Claude Fable 5.1 (prose_writer.py, MODEL.txt `claude-fable-5-1`). Result: clean. Cut by GPT 6.3 Astra (15 cuts applied, 0 not found); fresh reader GPT 6.3 Astra restated what goes wrong and what the change does.

What the author did with the cut text, as the round's next step says:
- Took `cut-body-round1.md` as the text, with one restored fact. The cut "After resume the rule lasts for the sleep duration or its remaining lifetime, whichever is shorter." states the bug's extent wrongly: after a resume the timer fires after the whole time the rule had left, so it is the overrun past the rule's end that equals the sleep, at most the time it had left. The reader asked about exactly this (answer 5). The sentence is now "So after a resume the rule stays past its end for as long as the system slept, at most the time it had left.", the fact of the fact sheet and of the fix commit's message.
- No other cut removed a required fact: the security grounds (attacker, what it controls, boundary, precondition, what was shown) stay in the first paragraph; the limit (the firewall qube applies the update only once it runs, 29.1 s here) stays; "not real hardware" left the first testing sentence but stays in the last one.
- Of the three sentences the reader would skip (answer 6), two were deleted because they hold no required fact: "With this change the rule left QubesDB 1.1 s after the wake-up." (a test result; the Testing fold gives 157.8 s, 1.1 s and 131.0 s) and "Reusing `Firewall.save()` adds no expiry logic." (rationale; the reader took it from the other sentences, answer 4). The third, the "I showed" sentence, stays: it is the "what was shown" part of the security grounds.
- Added the disclosure sentence last. There is no issue, so there is no `Fixes` or `Related to` line.
- The reader's other questions are answered in the Testing fold: a rule still valid at the wake-up kept working and ended on time, and a qube whose firewall can't be saved only logs a warning while the resume goes on.

`style-check --kind pr-body` on the result (`PR-1036/style-body.txt`): 0 failures, 5 warnings, kept with these reasons:
- W12 and S6 (semicolon) on the first and third sentences: cut text, which this round may only take or restore.
- S6 (long sentence) and W12 on the "I showed" sentence: it carries the shown result of the security grounds (what stayed, where, for how long, what got through), kept whole as the fact sheet gives it.
- T6 on "This change and QubesOS/qubes-core-admin#999 can merge in either order.": the sentence tells the maintainer the merge order with the other open PR on the same timer, which is the reason it exists.
