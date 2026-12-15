# Facts for the closing comments (PR #65 and issue #11379)

For the prose step. Write each text from these facts only. V = visible, X = leave out. Keep at most two code or commit identifiers per sentence, and don't make the PR or the text its own subject.

## Comment on QubesOS/qubes-app-linux-usb-proxy#65 (posted first; then close #65 unmerged)
- V, first sentence: the decision and its reason, for example "I'm closing this because the revert removed the code this fixes." Link the revert by full URL: https://github.com/QubesOS/qubes-app-linux-usb-proxy/commit/9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2
- V, at most one more sentence if needed: main no longer has the bug, so nothing is left to change.
- X: the conflict (GitHub shows it), the unit-test details, the comparison with 4.3.6 and 4.3.8, the openQA failure and marmarek's comments on #58, any advice for a future cache version.
- Last line: the disclosure, below.

## Comment on QubesOS/qubes-issues#11379 (posted second; then close it as completed)
- V, first sentence: the decision and its reason, for example "Closing as completed: the attachment cache change that caused this was reverted on main." Link the revert by full URL only (a bare hash doesn't link across repositories): https://github.com/QubesOS/qubes-app-linux-usb-proxy/commit/9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2
- V, one sentence: the change never reached release4.3 or a version tag, so no backport is needed.
- X: labels (only maintainers change them), the closed PR (GitHub links it), everything else.
- Last line: the disclosure, below.

## Disclosure line (both comments)
`Written with AI assistance (<steps and models>).` It names every step and every model that did part of it, from the records:
- the evidence check and the decision to close: Claude Opus 5.5 (lane RESUBMIT-CODE-app-linux-usb-proxy-w2);
- the review of that decision: every critic with a valid answer in any round of council RESUBMIT-CODE-usb-proxy-w2-PR65 (the SUMMARY.md tables, actual-model column; timed-out or refused critics don't count);
- the text: the writer model;
- the review of the text: every critic with a valid answer in its --kind reply round;
- any refusal-fallback model that answered in any of these steps.
Fill it in after the reply round, then run style-check --kind comment --repo <owner/name> again.

## Checks for the judge
Right before posting, re-read #65, #11379 and main. Hold the item and post nothing if:
- either item is closed or merged, or has any comment or review from any account (ours included);
- #11379 has other labels or another assignee than recorded (P: default, C: usb proxy, needs diagnosis, pr submitted, affects-4.3; assignee faycalbaklouti);
- main no longer has 9d4e53d, or has a new version of the cache change.
Make sure the RESUBMIT-ISSUES-qi-4 rewrite of #11379 is dropped first. Post nothing on #58.
