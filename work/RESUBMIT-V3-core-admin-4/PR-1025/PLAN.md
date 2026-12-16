# Plan: QubesOS/qubes-core-admin#1025 to the 15 Dec standard

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4), 16 Dec 2026.

## Problem

No disposable can be created from a disposable template whose creator qube no longer exists; the usual way to
get one is `qvm-backup-restore --paranoid-mode`, which leaves `created-by-disp-backup-restore` on every restored
qube. qubesd fails with `KeyError` and the tools print "Got empty response from qubesd" (QubesOS/qubes-issues
#8618, #9963, #9256, reported by users).

## State

PR head bc55cf91 (two commits, +62 -3, the first by Claude Opus 5.5 per attribution.json): commit 1 guards the
two lookups; commit 2 stops disposables from copying `created-by-*` tags, a policy-visible change nobody asked
for; tests in a new class with MagicMock qubes; `Co-authored-by` trailers. No comment by a person. Held rework
(lane RESUBMIT-CODE-core-admin-w2d, commit 0d9fbc20, tree 5faa4510, +34 -2, written by Claude Fable 5.2, checked
in that lane's transcripts) keeps only the guards and tests the behaviour through the Admin API fixture. Its
live run on Qubes OS 4.3.2 (stock, rebuilt, stock) is published at tracker 36a89112. Main has not touched the
three files since its base a9419362; the branch merges into main fb2b66d8 cleanly.

## Options for the code

1. Keep the PR head. Rejected: commit 2 changes which tags a disposable carries (a `@tag:created-by-X` policy
   rule would stop matching), beyond the bug.
2. Reuse the held rework: `try`/`except KeyError` around the lookup in `AdminExtension.on_tag_add()` and
   `GUI.set_guivm_on_created_by()`, the only two readers of a `created-by-*` tag, with the repository's inline
   idiom (`qubes/ext/utils.py`, `qubes/ext/pci.py`). Chosen.
3. A shared helper for the lookup. Rejected in the earlier patch round with evidence: the two extensions don't
   import each other, `qubes/ext/utils.py` holds device helpers only, and the lookup was written in both on main
   by two maintainers.

## Commits (tree unchanged, 5faa4510)

1. `Tolerate created-by-* tags naming removed qubes`: `qubes/ext/admin.py`, `qubes/ext/gui.py`, the rework's
   message with the three `Fixes` lines.
2. `tests: add created-by-* tags that name removed qubes`: `qubes/tests/api_admin.py`, test_563 and test_644
   (both need the fix).

## Kind and title

`bug:mid` stays (user-reported, three issues, a feature that stops working after a documented restore mode; no
security grounds). The title "Tolerate created-by-* tags of removed qubes, don't copy them to disposables"
names the dropped second change, so the new title is the fix subject plus the tag:
`Tolerate created-by-* tags naming removed qubes [bug:mid]`.

## Text

Visible: what breaks and how users get there (paranoid-mode restore), the cause (the two handlers look the
creator up when a disposable copies its template's tags), the change (skip the creator's features when it is
gone; nothing changes while it exists). Say in one clause that the PR no longer changes which tags a disposable
copies, since the old title said it did. Testing fold: the live run (stock / rebuilt / stock: qvm-create,
qvm-run --dispvm, CreateDisposable, qvm-tags), must-keep-working checks, the per-commit CI and unit arms.
Trailer: the three `Fixes` lines, disclosure.
