# Responses to round 2 (prose), RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11418 (claude-opus-5-5, 16 Dec 2026)

Result: blocking on one reader point (GPT 6.3 Astra cut and reader). body.md for round 3 is the cut text with the changes below.

## Cuts
All 10 cuts taken. One follow-up: deleting "This happens in both directions." left a leading space before "Switching a running Whonix-Workstation ..."; removed.

## Reader answer 3 (what the change does: not stated), the open point
Fixed. The fix-discussion line now says in two sentences what the open PR does and what its review proposes, both facts visible on QubesOS/qubes-core-admin#1041 (the PR body; ben-grande's review 6355605085 and our comment of 15 Dec 23:06 UTC proposing the change in the extensions): "Fix discussion: QubesOS/qubes-core-admin#1041 records the old template before the extensions update the tags. The review there proposes deferring the tag update in the Whonix and Kicksecure extensions instead." The issue stays a pointer: no detail beyond those two sentences.

## Reader answer 4 (why this approach: not stated)
No change. The approach is still under discussion on the PR, so the issue doesn't argue for one.

## Reader answer 5 (what a reviewer would check)
Questions about the fix (tags kept until shutdown, halted qubes, two changes before reboot) belong to the PR; the proof page linked from the issue shows these cases (sections A3-A5, B3-B5, C2b of the run). No sentence added.

## Reader answer 6 (skimmed sentences)
- "QubesOS/qubes-core-admin-addon-whonix#31 made the extension follow the active template.": kept. It is the design source for the Whonix part of Expected (D3.6); round 1 asked for it to be named in full.
- "Related: #11372, which covers another code path (preloaded disposables).": kept; it is the related-issue pointer (D3.7), and #11372 is about the same kind of deferral in another code path.
- Disclosure sentence: kept, always stays.

## Reader answer 7
No Testing and verification section in an issue (D2.6 is for PRs); the reader would open the fold, which is its purpose.
