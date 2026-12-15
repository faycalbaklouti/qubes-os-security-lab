# QubesOS/qubes-core-admin#1015: decision

Decision: **rewrite**, smaller and limited to the firewall. Written by Claude Fable 5.2 on 14 Dec 2026 (first
version 14:32 UTC, before any code; this version 2026-12-14T21:50Z, with the code written and rounds 1 to 3
answered).

## The PR today

Head `cf724bf8` on base `d6f47cb4`, one commit, +88 in 4 files: `qubes/vm/dispvm.py` +20,
`qubes/vm/mix/dvmtemplate.py` +22, tests +46. No review, no comment by a person; one Codecov bot comment.
Linked issue QubesOS/qubes-issues#11372 (ours; `P: default`, `affects-4.3`, no maintainer comment). Title tag
`[bug:mid]`; the cross-family kind check of 14 Dec (queue item SEC-KIND-XFAM-QubesOS-qubes-core-admin-1015)
confirmed `[sec:mid]` for it.

Symptom: a preloaded disposable copies its disposable template's firewall rules when it is created. If the
rules are changed afterwards, the next `qvm-run --dispvm` still hands out the waiting disposable with the old
rules. Shown on Qubes OS 4.3.2 (qubes-core-dom0 4.3.53): after the disposable template got a `drop` rule, the
next disposable's three pings were answered.

## Maintainer-view note

1. Owner: `DispVM.is_preload_outdated()` (`qubes/vm/dispvm.py`) decides whether a waiting disposable still
   matches its disposable template. `request_preload()` asks it before handing one out and
   `refresh_outdated_preload()` asks it when replacing them.
2. Existing helpers: `Firewall.__eq__` compares the rule lists; `refresh_outdated_preload(delay=30)`.
3. Siblings: the property comparison came with its trigger, `on_dvmtemplate_property_changed` (Ben Grande,
   f03fe7bc). Each handler of the mixin starts with the `template_for_dispvms` guard (4bb6e66a).
4. Places this patch changes: that function only.

## Why the code doesn't stay as it is

- The tag comparison can mark every new preloaded disposable as outdated. A disposable can carry tags its
  disposable template doesn't have: the creator's `tag-created-vm-with` tags are added when the copied
  `created-by-*` tag arrives. Checked in the unit environment with the real extensions: template tags
  `audiovm-dom0 created-by-dom0 guivm-dom0`, new disposable the same plus `mytag`. Preloading would then never
  deliver for that disposable template. Which tags count needs a maintainer's decision, so tags leave this PR
  and become a tracker note.
- `PRELOAD_OUTDATED_IGNORED_TAG_PREFIXES` repeats `PROTECTED_TAG_PREFIXES` from `qubes/ext/admin.py` plus one
  entry, and the tag handler filters by it a second time before `is_preload_outdated()` filters again.
- Two new handlers do what one does.
- The tests (46 lines) are mostly about tags.

## The revision

One commit on current `main` (54618967), 0c590889, tree e5f5982c: `is_preload_outdated()` reports a firewall
that differs from the disposable template's. `request_preload()` already discards an outdated preloaded
disposable before it hands one out, so nothing else is needed to stop the hand-out. One assertion block in the
existing `test_024_is_preload_outdated`, and one integration test next to its three siblings.

| | PR today | revision |
|---|---|---|
| `git diff --shortstat` against the base | 4 files, +88 | 3 files, +32 |
| `qubes/vm/dispvm.py` | +20 | +3 |
| `qubes/vm/mix/dvmtemplate.py` | +22 | 0 |
| unit tests | +46 | +6 |
| integration test | 0 | +23 |

The first version of this revision (b297df34) also refreshed preloaded disposables on the disposable
template's `firewall-changed` event, like the property handler does. It was dropped after council round 2
and the first run on the stock package: the refresh path discards disposables that are still starting or
that a request already waits for (PLAN.md, "Decision (after round 2)").

Duplication counts (code skill C3.7):
- A firewall comparison in `qubes/vm`: 0 on base, 1 on head.
- The set-up lines of the integration tests for outdated preloaded disposables: 3 copies on base (test_019 to
  test_021), 4 on head. That file has one copy per reason; a shared helper would mean rewriting the three
  existing tests.

The comparison has no early return, unlike the three checks above it: with one, CI's pylint reports
`R0911: Too many return statements (7/6)`.

## Must keep working (checked before and after)

1. A preloaded disposable whose disposable template didn't change is handed out.
2. A preloaded disposable is replaced after a property change of its disposable template (existing behaviour).
3. The list of preloaded disposables refills after one is used.
4. Normal (not preloaded) disposables start; firewall rules of ordinary qubes apply.
5. A disposable template without preloaded disposables: changing its firewall has no side effect.

## Found on the way (not part of this PR)

- Tags of waiting preloaded disposables (the other half of #11372) stay as on `main`: tracker note.
- A rule that expires on the disposable template while a preloaded disposable waits isn't noticed by the
  comparison, and the net qube keeps the rule's entry for every disposable started before the expiry,
  preloaded or not. Cause: a copied firewall has no expiry timer (`qubes/firewall.py`), the subject of our
  open #999. Checked in the unit environment (logs/expiry-scratch.txt).
- The PR body of 12 Dec reports an unhandled exception when a preloaded disposable that is still starting is
  discarded. The stock package does the same for a property change and for `preload-dispvm-max 0`, and a
  request that waits for such a disposable stalls (TRACKER-NOTES.md, note 4).
