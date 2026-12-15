# Facts for the closing comments (PR #65 and issue #11379)

For the prose step. Write the texts from these facts only. Placement: V = visible, X = leave out.

## Comment on QubesOS/qubes-app-linux-usb-proxy#65, then close the PR unmerged
- V, first: the decision. 9d4e53d reverted fbe494a2, the change whose bug this PR fixes, so main no longer has the bug and there is nothing left to change. Closing. Link the revert by full URL: https://github.com/QubesOS/qubes-app-linux-usb-proxy/commit/9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2
- X: that the branch conflicts (GitHub shows it), the unit-test details, the function comparison with 4.3.6 and 4.3.8, marmarek's openQA comment on #58, and any advice about bringing the cache back (option A2 was not chosen unless the council record says so).
- Last line: `Written with AI assistance (<steps and models>).` Steps: the decision to close, by Claude Opus 5.5; its review by the critics of council RESUBMIT-CODE-usb-proxy-w2-PR65 (models from the last round's SUMMARY.md); the text, by the prose model.

## Comment on QubesOS/qubes-issues#11379, then close it as completed
- V, first: fixed on main by https://github.com/QubesOS/qubes-app-linux-usb-proxy/commit/9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2, which reverted fbe494a2 (use the full URL: a bare hash doesn't link across repositories).
- V, one clause: no release had the bug. fbe494a2 is in no version tag and not on release4.3, so the affects-4.3 label needs no backport.
- X: everything else, including the closed PR (GitHub shows the link).
- Last line: `Written with AI assistance (<steps and models>).` as above.

## Who writes and checks
The prose step (Claude Opus 5.5, or Fable 5.1 while Fable 5.2 is constrained, never Gemini) writes both texts. Each gets a council round with --kind reply and `style-check --kind comment --repo <owner/name>`.

## Checks for the judge
Re-read #65, #11379 and main right before posting. Hold the item and post nothing if a maintainer wrote anything on #65 or #11379 after 15 Dec 14:15 UTC (the last read), relabelled, reassigned or reopened either, or if main no longer has 9d4e53d or has a new version of the cache change. Post nothing on #58. Before closing #11379, make sure the RESUBMIT-ISSUES-qi-4 body rewrite of #11379 is dropped, so nobody edits a closed issue.
