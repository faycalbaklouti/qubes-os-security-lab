# PR 547 (QubesOS/qubes-core-admin-client): plan for the revision

Writer: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-client-2), 16 Dec 2026.

## Problem

On dom0, admin.vm.List lists all the qubes, so QubesVM.klass for a dom0 object without a cached class failed its "exactly one line" assertion. qvm-remove of several qubes hits it (traceback in QubesOS/qubes-issues#10926, a user's report). The PR (head c12b4e7f, one commit, 15+/4-) reads the qube's own line from the reply.

## Code: keep

Owner: QubesVM.klass, the only place that parses admin.vm.List for one qube's class. Alternatives: special-casing dom0 (a second branch doing the same parse) or making the caller avoid the call (the caller can't know the cache state). The kept change parses the reply the way app.py's VMCollection.refresh_cache() does (name, then properties), in place.

## Commits

1. fix (vm/__init__.py), message as posted without the tool co-author trailer.
2. tests: test_021_klass_dom0 in TC_01_SpecialCases (fails on main).
Rebased on main e0746d6.

## Text

Title unchanged: `vm: fix klass of dom0 without a cached class [bug:low]`. Visible: what the user sees (qvm-remove of several qubes ends in an AssertionError traceback), the cause, the change. Testing fold: unit arms, CI per commit, the live check the proof records, proof link. Trailers: `Fixes QubesOS/qubes-issues#10926`, disclosure sentence.
## Decision after round 1 (council: GPT 6.3 Astra)

Code kept byte-identical. Test fixture reordered (test-vm first, dom0 second) so a first-line implementation fails. Commit message in present tense. No new live run (code unchanged; the live run of the identical 4.3.36 backport stays, with its KeyError caveat).
