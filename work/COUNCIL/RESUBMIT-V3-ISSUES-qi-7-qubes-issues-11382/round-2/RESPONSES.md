# Responses to round 2 (prose), RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11382 (claude-opus-5-5, 16 Dec 2026)

Result: blocking (2 open reader points, on the title only); body reader restated the lead. body.md is the cut text with the changes below.

## Cuts
All 5 body cuts taken (the deletion of the first sentence left a leading space, removed). Title cut ("when the label is") taken.

## Reader answer 6 (skimmed sentences)
- "main has the same code.": kept as the affected-releases fact, now "Upstream main has the same code." (checked: main is still c085d776).
- Actual repeated the summary: Actual now gives the observed lines instead (unseal accepts the label and reports "Freshness token unsealing failed!"; the mount path and /var/lib/secret.fre), and the summary keeps the plain effect (over /usr/lib, token in /var/lib). Both are in trace-stock.txt of the linked record.
- "The test VM was set up like dom0 ...": deleted; the summary already names the VM and the emulated TPM. "Xen, a DRTM launch and a hardware TPM were not tested." stays: it is the case a reviewer would assume was tested.
- Disclosure: kept.

## Reader answer 5
Which labels the fix allows is a question for QubesOS/qubes-antievilmaid#49.

## Title reader (answers 3 and 4 "not stated")
Rejected, with evidence. An issue title states the symptom and never the fix (description skill D3.3, "Never the fix"); human qubes-issues titles such as #10568 "Qube Manager crashes when it is running while updating qubes" state no change either. The fix is named in the body, where the body reader restated it (answer 3). The title cut is taken. Answer 2 (consequences): the body states them (no secret shown, mount over /usr/lib, token outside the AEM directories).

Round 3 runs on body.md with title.txt as context.
