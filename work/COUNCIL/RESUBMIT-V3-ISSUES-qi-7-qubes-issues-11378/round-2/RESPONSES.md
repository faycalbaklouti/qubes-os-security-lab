# Responses to round 2 (prose), RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11378 (claude-opus-5-5, 16 Dec 2026)

Result: blocking (2 open reader points, on the title only); body reader restated the lead. body.md is the cut text with the changes below.

## Cuts
All 9 body cuts taken. Follow-ups:
- The deletion of "The policy then fails to load at that line." left "The journal shows the same error" without an antecedent; now "The policy daemon then reports the load error for qubes.GetDate and qubes.Notifications."
- Style check WARN lead on sentence 1 (code name): "through policy.RegisterArgument" moved to sentence 3 ("a rule that allows the qube to call policy.RegisterArgument for any service name"), "+" written as "a plus sign".
Title cut ("containing '+'") taken.

## Reader answer 6 (skimmed sentences)
- "The PR also creates the file with mode 0664 ..." and "Currently, the file is created -rw-------, owned by user.": deleted. The reader also asked why the mode belongs here (answer 4); round 1 already moved it out of Expected and Actual, and the PR title and body carry it.
- "The proof page has the steps, script and full log.": kept, the required proof link.

## Title reader (answers 3 and 4 "not stated")
Rejected, with evidence. An issue title states the symptom and never the fix (description skill D3.3, "Never the fix"); human qubes-issues titles such as #10568 "Qube Manager crashes when it is running while updating qubes" state no change either. The fix is named in the body, where the body reader restated it (answer 3). The title cut is taken. Answer 2 (who is affected): stated in the body (sentences 3 and 4: only with a rule allowing registration for any service name, not on a default install); a title adds the condition only by growing past one plain sentence.

Round 3 runs on body.md with title.txt as context.
