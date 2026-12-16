# Plan: QubesOS/qubes-core-admin#1022 to the 15 Dec standard

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4), 16 Dec 2026.

## Problem

Any qube can stop dom0's `qvm-start-daemon` with one `qubes.FeaturesRequest` call. qubesd forwards the internal
`features-request` event on `admin.Events` with the qube-controlled `untrusted_features` dict as one field; with
24 values of 3000 bytes the field exceeds the 64 KiB line limit of qubesadmin's event listener, which then dies
with `LimitOverrunError`. Qubes started afterwards get no GUI daemon until the user logs in again.

## State

PR head c15d3ca2 (one commit, +13 -1, production line and test by Claude Opus 5.5, lane EXP-U5-ver). No comment
by a person. Held rework (lane RESUBMIT-CODE-core-admin-w2c, commit c1cf21dd, tree 6b71803c, the PR head's tree)
changed only the message (by Claude Fable 5.2): the old one had a `Co-authored-by` trailer and claimed more than
was shown. Main moved (56b3b941 touches both files); the branch merges into main fb2b66d8 cleanly.

## Options for the code

1. Keep the code and the test (1 non-test line), split into fix and tests commits. Chosen. Owner:
   `QubesMgmtEventsDispatcher.vm_handler`, which already drops internal events by name
   (`domain-is-fully-usable`, added by marmarek in 354aa14c "api/admin: don't send internal events in
   admin.Events"); `features-request` is documented as an event for extensions.
2. Make the client reconnect on `LimitOverrunError`. Rejected for this PR: another repository, and it keeps
   qube-controlled data in every listener's stream. It can be a separate client change.
3. Send the event without its argument. Rejected: keeps an event nobody consumes.

## Commits (tree unchanged, 6b71803c)

1. `api/admin: do not send features-request on admin.Events`: `qubes/api/admin.py`, the rework's message.
2. `tests: check that admin.Events skips features-request`: `qubes/tests/api_admin.py` (needs the fix).

## Kind and title

`bug:mid` stays: availability only (a dom0 service stops), which Qubes doesn't classify as security; no data or
boundary crossing beyond that. No qubes-issues ticket exists. Title unchanged:
`api/admin: don't send features-request on admin.Events [bug:mid]`.

## Text

Visible: what breaks (any qube can stop qvm-start-daemon; later qubes get no GUI daemon), cause (the internal
event and its qube-controlled argument go out on admin.Events, over the listener's 64 KiB limit), change (drop
it in vm_handler with the other internal events, as 354aa14c did). release4.3 is affected and the fix commit
applies there; say so in one clause. Testing fold: the live run of 12 Dec on Qubes OS 4.3.2 (stock, then the
filter; the listener and qvm-start-daemon die on stock and keep running with it), qubesd's own handlers still
run, and this lane's per-commit CI and unit arms. Trailer: disclosure sentence only (no issue).

## Proof

No new live run: the production change is the same one-line change the 12 Dec run installed (on v4.3.53).
New per-commit page linking the live proof at tracker 9b9992e0.
