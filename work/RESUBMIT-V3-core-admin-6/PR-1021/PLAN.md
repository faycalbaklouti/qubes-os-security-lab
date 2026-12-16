# PLAN: QubesOS/qubes-core-admin#1021 (revision to the 15 Dec standards)

Author of this plan: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-6). Code author: Claude Fable 5.2 (lane RESUBMIT-CODE-core-admin-w2c, 14 Dec, transcript on aws2).

## Problem
A block device that its backend offers read-only (QubesDB mode=r) is attached writable when a qube has a required assignment for it without read-only=yes; dynamic attach goes through pre_attachment_internal(), which makes such a device read-only, but a required device is rendered straight into the libvirt config at start. The PR on GitHub (head 5a27130c, +11 -1, code by Claude Opus 5.5) put the check into devices/block.xml, which detach renders too; the held rework (tree 3fda70f6, +56: 3 lines in xen.xml and a 53-line test) moved it into the required-device loop of xen.xml but kept fix and test in one commit.

## Code options
A. Keep tree 3fda70f6 and split it: the fix commit with the three xen.xml lines (a device in mode r gets read-only=yes in a copy of the options), then a tests: commit with test_617 in TC_90_QubesVM. Same base d6f47cb4; merges cleanly into main fb2b66d8 (three main commits touched qubes/tests/vm/qubesvm.py, none touches xen.xml).
B. One commit as held. Breaks the 15 Dec rule.
C. The PR's block.xml change. Changes detach (reads the backend's mode, can render <readonly/>, fails with a QubesDB handle of None), shown with the module's fixtures in the earlier lane.
D. Refuse to start a qube whose required assignment says read-only=no for a mode-r device. A behaviour change beyond the bug.
Preferred: A. Evidence: the guide's "one place per piece of state" (xen.xml's required-device loop is the only code between a required assignment and the config); the test follows Marek's cdrom tests in the same class (6c7af109).

## Text options
1. Visible: the symptom without code names, who hits it (qvm-block assign --required on a read-only device of another qube; attach and auto-attach are not affected), the cause, the change, one clause why not block.xml. Testing fold: the 14 Dec lab run (stock writable, with the change read-only with "Operation not permitted", stock again writable), normal-use cases, unit arms.
2. Add the read-only=no limitation sentence visibly (the device becomes read-only silently at start). Keep it as the one visible limit because a reviewer would ask.
Preferred: 1 with the limit from 2.

## Kind
[bug:low] stays: the cross-family check of the kind sweep (14 Dec) kept bug, because the write access comes from a required assignment dom0's administrator made without --ro.

## Choice after round 1
Code A with the fix subject reworded, text 1 with the one limit (round 1 RESPONSES.md).
