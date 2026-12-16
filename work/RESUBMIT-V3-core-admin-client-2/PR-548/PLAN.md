# PR 548 (QubesOS/qubes-core-admin-client): plan for the revision

Writer: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-client-2), 16 Dec 2026.

## Problem

`qvm-device CLASS list -s QUBE` loads the assignments of all qubes (the selected qube can be the backend of a device assigned elsewhere) and then lists all of them, so the selection has no effect on assignments (QubesOS/qubes-issues#9890, a user's report). The PR (head 55c13757, one commit, 38+/0) keeps only the assignments where a selected qube is the frontend or the backend.

## Code: keep (shape round decides)

Owner: list_devices() in qubesadmin/tools/qvm_device.py, where the extra assignment lines are built. The change filters that dict with the selected qubes' own assignments (_load_devices() for the selected domains) or a selected backend. The selected qubes' assignments are loaded once more for the filter (one admin.vm.device.<class>.Assigned call per selected qube, only with -s). The alternative, filtering on each Line's frontends, would mean parsing display strings: Line.frontends holds formatted text such as "test-vm2 (required)" from _frontend_desc(). So the posted filter, which reuses _load_devices() for the selected qubes, stays.

## Commits

1. fix (tools/qvm_device.py), message as posted without the tool co-author trailer.
2. tests: test_007 (fails on main).
Rebased on main e0746d6.

## Text

Title unchanged: `qvm-device: list only the selected qubes' assignments [bug:low]`. Visible: what the user sees, the cause, the change. Testing fold: unit arms, CI per commit, the live check the proof records, proof link. Trailers: `Fixes QubesOS/qubes-issues#9890`, disclosure sentence.
## Decision after round 1 (council: GPT 6.3 Astra)

Posted filter kept; the redundant comment inside it removed; commit body says the listing keeps the rows of devices assigned to or provided by a selected qube, and that a kept row shows all its frontends. Filtering inside _load_devices() rejected (it changes the loader the actual-device listing shares). No new live run (behaviour unchanged; the live run of the 4.3.36 backport stays).
