# PLAN: QubesOS/qubes-core-admin#1010 under the 15 Dec standards

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-5), 16 Dec 2026.

## Problem

"ext/admin: skip protected tags in tag-created-vm-with [bug:low]", head `a25d39c9`, +36 (10 code, 26 test), open
since 10 Dec, no comment but codecov. When a qube creates a qube, qubesd copies the tags in the creator's
`tag-created-vm-with` feature to the new qube without the protected-prefix check the Admin API applies. The PR
skips protected tags in the copy unless dom0 is the creator.

## Options

A. Withdraw: close with one short comment, push nothing (decision of lane RESUBMIT-CODE-core-admin-w2a by
   Claude Fable 5.2; COUNCIL/RESUBMIT-w2a-PR1010).
B. Keep the code with a test split and a new body. Rejected: the check is in the wrong place. It looks at the
   creator, not at who wrote the feature, so for a creator other than dom0 it also drops protected tags that
   dom0 configured (shown in the 12 Dec run: dom0 set four protected tags in a management qube's feature and the
   filter skipped all four). With our qubes-core-admin#1032 (adds `backup-restore-` to the protected prefixes)
   it would also drop the tag the paranoid-mode restore relies on (read from both diffs and
   `qubesadmin/backup/dispvm.py`, not run).
C. Rewrite in the owner (refuse a protected tag in the feature value when a caller other than dom0 sets the
   feature). Rejected: it changes what a restore may import, nobody asked for it, and no additional access was
   demonstrated; it stays a tracker note.

Preferred: A. Evidence: code skill C1.2 (the check belongs where the input enters, here the feature write, not
the copy); C0.2 and marmarek on qubes-devel (msg06016): a non-security finding from code analysis with no user
report stays in the tracker. Kind stays `bug:low` below the `security` label on the closed issue
QubesOS/qubes-issues#11317 for the stated reason: no additional access was demonstrated. Nothing on the PR has
changed since 14 Dec (snapshot of 16 Dec 05:11 UTC).

## The text

One closing comment by prose_writer.py (`--kind reply`) from FACTS.md, then one cut-only round
(`council.py --kind reply`). Visible: "I'm closing this." then the reason in one or two sentences (the filter
checks the creator, not who set the feature, so it also drops protected tags dom0 configured), then that it was
found by reading the code, with no user report, and that I reproduced the tag copy but didn't demonstrate
additional access. Nothing about #1032 or #11358. No offer, no condition. Ends with `Written with AI assistance
(<steps and models>).`

The earlier plan also rewrote the PR description. This item doesn't edit the body at all (round 1: no edit
outside review); SUMMARY.md records the body's lab names for the orchestrator.

## Queue

Kind `pr-withdraw`: close with the comment, push nothing. No shape round: no tree ships.

## Decision after round 1

Withdraw (A). No body edit in this item: the closing comment is the only text. The live body's lab names and
visible test narration are recorded in SUMMARY.md for the orchestrator. Comment wording: "I'm closing this.";
the creator-vs-writer reason and its observed consequence; "I reproduced the copying of protected tags but didn't
show that the qube gained any additional access."; no discovery history, no #1032 or #11358, no offer.
