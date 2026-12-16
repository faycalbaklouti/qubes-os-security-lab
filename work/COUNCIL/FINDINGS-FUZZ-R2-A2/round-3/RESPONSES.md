# Round 3 responses (prose, cut and reader stages by GPT 6.3 Astra)

Result of round 3: clean (0 open reader points). This was the last round the council allows; its cuts were applied to the pages with the deviations below, and the text in `docs.patch` is the final text.

## The 31 cuts

Accepted as proposed: 30 (including, this time, the two cuts rejected in rounds 1 and 2: the campaign titles lose ": what ran and what it found", and the leak page's body now opens on the handler's name, since its title already states the symptom). Accepted with a changed wording: 1 ("the bug dates to the harness's introduction in" became "the bug dates to the introduction of the harness in", to avoid a possessive on a program).

Three cuts named text that an earlier sentence split had already changed; they were applied to the current wording ("That host's KSM status wasn't recorded", the deleted "The shipped 4.3.20 binary carries the assertion." on the F5 proof, and the policy-oracle wording on the qrexec campaign page).

## The reader's questions (answer 5)

| Question | Change |
|---|---|
| Do the links resolve, and do the published files support the reproduction claims? | Every page passes the render check (0 broken links or anchors). The "Not covered" bullet of the audit page says what can be rerun and what isn't published. |
| Which figures could only be checked against secondary records? | The second paragraph of the audit page now names them: the GUI campaign's per-worker counts (its statistics file, the worker logs weren't kept) and F3's qube-side times (transcribed logs). |
| The F5 proof said all runs used the real xfwm4, but its artifact table shows the window-manager model. | The results introduction now says the artifact replays used the harness's window-manager model and the hand-made cases ran against the real xfwm4. |
| Does the F3 one-liner show the promised exit status? Its echo writes into a pipe whose reader has exited. | Correct, it didn't. The snippet now writes the status to a file, the way the published lab script does, and the check reads that file. |
| Can the "can't" claims be limited to what the campaigns observed? | The two oracle claims now say what was observed: no input added or changed a policy-request field, and no service name changed the source domain or user the target sees (audit page and qrexec campaign page). The remaining "can't" sentences describe mechanisms (a timeout that can't interrupt a blocked thread, a path a qube can't reach by construction). |

## Sentences the reader would skip (answer 6)

The three sentences about what the verification pass did and didn't re-check stay: they bound what the source-review and fix-gap claims rest on. The F5 sentence about the campaign's own patch stays, shortened by the reader's own round-2 request to say what that patch was run on. The Co-authored-by instruction is now one short sentence per page. "The audit alone wrote and tested the fix. No independent review." and "Nothing else was changed." stay once per page for the reasons given in rounds 1 and 2; "Written with AI assistance." is required.

Answer 7: as in rounds 1 and 2, no PR fold applies; the F3 and F5 proofs the reader would open first are the pages that tell the live runs from the harness runs and name the patch behind each result.
