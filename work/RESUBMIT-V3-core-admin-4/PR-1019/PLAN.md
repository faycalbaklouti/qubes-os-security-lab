# Plan: QubesOS/qubes-core-admin#1019 to the 15 Dec standard

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4), 16 Dec 2026.

## Problem

On `main` (4.4 development), qubesd answers an empty payload for `admin.vm.firewall.Set` and
`admin.vm.notes.Set` with "expected payload". So `qvm-firewall ... del` of the last rule, `qvm-clone` and backup
restore of a qube with an empty rule list, and `qvm-notes --delete` fail, and the qube keeps or gets an
accept-all rule list instead of an empty one (which blocks all traffic). Regression from 0843cf91; release4.3 is
not affected.

## State

PR head 4ab58507 (one commit, +21 -2, by Claude Opus 5.5 per attribution.json). The only comment by a person is
ben-grande's CI command `PipelineRetryFailed`. Held rework (lane RESUBMIT-CODE-core-admin-w2c, commit 52972c6b,
tree 47280d1d, +21 -2) keeps the two production lines byte for byte and rewrote the firewall test
(`test_587_firewall_set_empty`, next free number, asserts the return value) and the message (written by Claude
Fable 5.2, checked in that lane's transcripts). Main moved (56b3b941 touches both files); the branch merges into
main fb2b66d8 cleanly.

## Options for the code

1. Keep the PR head as is. Rejected: its test name `test_580a_*` breaks the numbering convention, the message
   had a bullet list and a `Co-authored-by` trailer.
2. Reuse the held rework, split into the fix and a tests commit. Chosen: the owner of the state is the
   `@qubes.api.method` declaration (`wants_payload` alone decides whether `b""` reaches the handler), and
   `wants_payload=None` is what `admin.vm.feature.Set` and `admin.vm.property.Set` use for values that may be
   empty.
3. Accept empty payloads in the generic dispatcher. Rejected: changes 12 other methods whose values are never
   empty.

## Commits (tree unchanged, 47280d1d)

1. `Allow empty payload in firewall.Set and notes.Set`: `qubes/api/admin.py`, the rework's message, which
   names the regression commit as `Fixes: 0843cf91 "..."` the way marmarek's 9fa3b63e does, and ends with
   `Fixes QubesOS/qubes-issues#11400`.
2. `tests: set an empty firewall rule list and empty notes`: `qubes/tests/api_admin.py` (both need the fix).

## Kind and title

`bug:mid` stays: functional regression on `main` only, with a fail-open effect on the rule list after clone or
restore but no attacker; the issue QubesOS/qubes-issues#11400 carries the same tag. Title unchanged:
`api/admin: allow an empty payload for firewall.Set and notes.Set [bug:mid]`.

## Text

Visible: the user-visible failures (qvm-firewall del of the last rule, qvm-notes --delete, clone and restore
leaving accept-all), the cause (wants_payload=True since 0843cf91), the change (wants_payload=None, as
feature.Set). Main only, so no backport note beyond "release4.3 is not affected". Testing fold: live run of
12 Dec on Qubes OS 4.3.2 with qubes-core-dom0 built from main and from main plus the fix (the installed
`qubes/api/admin.py` equals the final file), and this lane's per-commit CI and unit arms. Decisive lines: the
qvm-firewall del before and after. Trailer: `Fixes QubesOS/qubes-issues#11400`, disclosure sentence.

## Proof

No new live run (production file identical to the tested one). New per-commit page linking the live proof at
tracker 41ee18b1.
