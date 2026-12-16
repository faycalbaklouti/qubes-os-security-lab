# PLAN: rework of QubesOS/qubes-app-linux-usb-proxy#66 to the 15 Dec standards

## Problem
A USB qube that writes a non-hex `interfaces` value to QubesDB makes `qvm-usb list` fail in dom0 and stops qubes with a
USB assignment from that backend from starting (qubes-issues#11339, filed by a user). PR #66 fixes it, but its single
commit mixes fix and test, and its body puts testing narration and full logs in the visible text.

## Code options
A. Keep the code (regex allow-list `usb_interface_re` next to the existing untrusted-input regexes, fallback to
   `DeviceInterface.unknown()` per interface); split into fix commit + test commit. Tree unchanged, proof still valid.
B. Rewrite as the issue suggests: keep `_sanitize()` and catch `ProtocolError` around `DeviceInterface()`. Needs a loop
   instead of the comprehension (about the same size) and still lets over-long values (`:03010100:`) produce an
   interface string the client rejects ("Invalid length of interfaces", shown in the proof on stock 4.3.6).
C. Fix in core-admin (`DeviceInterface` returns unknown instead of raising). Crosses a package boundary, changes behaviour
   for every device class, needs a dependency bump; not what the repository's reviewers ask for (#61: keep both
   release lines working whichever package updates first).
Maintainer preference: A. Evidence: the guide (section 2) names the module regexes and the untrusted_ naming as the
idiom; #32 asks for explicit hex checks over loose parsing; #41 asks to sanitize what a VM sends. Commit split per the
user's 15 Dec rule (tests in their own commit, after the fix when they need it).

## Commit layout
1. `q-dev: treat a malformed USB interfaces value as unknown` (core3ext.py, message unchanged).
2. `q-dev: test malformed USB interfaces values` (tests.py). `q-dev:` prefix and lowercase after it, as Piotr's commits
   in this repository.
Base stays 4591e95 so the tree equals the tested one; both commits also apply and pass on current main 9d4e53d.

## Text options
T1. Short body in the style of #64/#55 (one or two visible sentences: what breaks, what the change does, why a regex),
    then the bold Testing and verification fold (3 to 5 sentences: bare-metal 4.3.2, stock vs patched package,
    normal-use check, unit test fails on main and passes with the fix, proof link), then one plain fold with the decisive
    lines only (the `qubesdb-write`, `qvm-usb list` and `qvm-start` lines before and after), then `Fixes`, then the
    disclosure sentence.
T2. Keep the current body and only move parts into folds. Rejected: the visible text narrates the test and repeats the
    commit body, and the folds hold full logs, which the 15 Dec rule moves to the proof page.
Maintainer preference: T1. Evidence: merged bodies here have a median of 21.5 visible words since Dec 2024 (guide
section 6), #64 is three sentences; marmarek on 15 Dec: testing info must not be mixed with the description.
The upper-case and over-long cases go in one visible clause, because they are a behaviour change beyond the reported
bug (D2.3). Real devices never produce them (the agent writes udev's ID_USB_INTERFACES).

## Title
Unchanged: `q-dev: treat a malformed USB interfaces value as unknown [bug:mid]` (commit subject plus tag).
Kind bug, not sec: denial of service by the USB qube only (D4.2). Priority mid: qubes fail to start, the issue has
P: default.

## Disclosure sentence (added by the lane, not the writer)
Written with AI assistance: after librootorg's report, an AI re-checked the bug, wrote the fix and its test, ran the
tests on a bare-metal Qubes OS 4.3.2 system and wrote this description; nothing was checked by hand.
(Exact wording after the prose round; the models per step go on the proof page from the queue item's models field.)

## Decision (after plan round 1, GPT 6.3 Astra: CHOICE A and T1)
Code A (keep, split into fix and test commits, base 4591e95). Text T1 with round 1's corrections: one plain fold per
run (stock, patched, unit), each run's fold with its normal-use line; the testing fold states the package scope (RPM from
`v4.3.6`, two unrelated rebuilt packages in the patched run, see the addendum page) and that the entries were written by
hand; one visible clause for the behaviour change: any nonempty interface code that isn't exactly six lower-case hex
digits becomes unknown; the disclosure names the human reporter and says what the AI did, nothing checked by hand.
