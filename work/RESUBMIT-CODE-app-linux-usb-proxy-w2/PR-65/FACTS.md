# Facts for the closing comments (PR #65 and issue #11379)

For the prose step. Write each text from these facts only. V = visible, X = leave out. Keep at most two code or commit identifiers per sentence, write in the first person, and don't make the PR or the text the subject of a verb.

## Comment on QubesOS/qubes-app-linux-usb-proxy#65 (posted first; then close #65 unmerged)
- V, the whole comment is one sentence plus the disclosure line: the decision and its reason in the first person, with the revert linked by full URL. For example: "I'm closing this because [the revert](https://github.com/QubesOS/qubes-app-linux-usb-proxy/commit/9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2) removed the attachment cache lookup from `main`."
- X: a second sentence, the conflict (GitHub shows it), the unit-test details, the comparison with 4.3.6 and 4.3.8, the openQA failure and marmarek's comments on #58, any advice for a future cache version.

## Comment on QubesOS/qubes-issues#11379 (posted second; then close it as completed)
- V, first sentence: a first-person main clause with the decision and its reason, and the revert by full URL only (a bare hash doesn't link across repositories). For example: "I'm closing this as completed because [the revert](https://github.com/QubesOS/qubes-app-linux-usb-proxy/commit/9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2) removed the faulty cache lookup from `main`."
- V, second sentence: "The change never reached `release4.3` or a version tag, so no backport is needed."
- X: labels (only the Qubes team changes them), the closed PR (GitHub links it), everything else.

## Disclosure line (both comments)
`Written with AI assistance (<steps and models>).` It names every step and every model that did part of it, from the records:
- the evidence check and the decision to close: Claude Opus 5.5 (lane RESUBMIT-CODE-app-linux-usb-proxy-w2);
- the review of that decision: every critic with a valid answer in any round of council RESUBMIT-CODE-usb-proxy-w2-PR65 (the SUMMARY.md tables, actual-model column; timed-out or refused critics don't count; a critic counts if it answered validly in any round);
- the text: the writer model;
- the review of the text: the critics of its --kind reply round;
- any refusal-fallback model that answered in any of these steps.
Fill the line in before the reply round with the known models and the critics that council.py will schedule for that writer, so the reviewed file is the file that gets posted. Check it with `style-check --kind comment` and `--repo QubesOS/qubes-app-linux-usb-proxy` or `--repo QubesOS/qubes-issues`. If the reply round ends clean with that critic set, post the files unchanged. If the text or the set of answering critics changes, update the file and run the reply round and style-check again, until a clean round matches the file to be posted. Record each final style-check result.

## Checks for the judge (the same for both items)
Right before posting, re-read #65, #11379 and main, and re-run `git tag --contains fbe494a2` and `git branch -r --contains fbe494a2` in a fresh clone. Hold the item and post nothing if:
- either item is closed or merged, or has any comment or review from any account (ours included);
- either item has other labels or another assignee than recorded (#65: no labels, no assignee; #11379: P: default, C: usb proxy, needs diagnosis, pr submitted, affects-4.3, assignee faycalbaklouti);
- main no longer has 9d4e53d or has a new version of the cache change, or fbe494a2 is now in a version tag or on release4.3.
After closing #65, re-check #11379 and main the same way before posting the second comment. Make sure the RESUBMIT-ISSUES-qi-4 rewrite of #11379 is dropped first. Post nothing on #58.
