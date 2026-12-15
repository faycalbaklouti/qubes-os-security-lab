# QubesOS/qubes-core-admin#1014: decision

Decision: **keep the fix, rewrite the tests and the commit message** (one commit replaces the PR's commit).
Written by Claude Fable 5.2 on 14 Dec 2026. The first version of 14:32 UTC said "keep the code, subject to
the shape round on the current tree"; that round said "shrink" for the tests, so this is a revision.

## The PR today

Head `2e89e6fd` on base `d6f47cb4`, one commit, +63 -1 in 3 files: `qubes/ext/gui.py` +7,
`qubes/ext/audio.py` +10 -1, `qubes/tests/app.py` +46. No review, no comment by a person; one Codecov bot
comment. Linked issue QubesOS/qubes-issues#11371 (ours; `P: default`, `affects-4.3`, no maintainer comment).
Title tag `[bug:mid]`. The commit was written by Claude Opus 5.5.

Symptom: a disposable of a disposable template with a non-default `guivm` or `audiovm` keeps the tag of the
system default (`guivm-dom0` next to `guivm-sys-gui`, or `guivm-<default>` on a disposable whose guivm is
none). qrexec and Admin API policy rules that use `@tag:guivm-*` or `@tag:audiovm-*` then match the wrong
qubes.

## Maintainer-view note

1. Owner: the GUI and AUDIO extensions own these tags. `GUI.on_property_set()` and
   `AUDIO.set_tag_and_qubesdb_entry()` are the only code that removes and adds them.
2. Existing helpers: the `clone-properties` event, which `PropertyHolder.clone_properties()` fires and which
   had no handler; the two functions above.
3. Siblings: `on_domain_init_load` in both extensions sets the tag on `domain-init`; it returns early when the
   value is none, so it can't clear a stale tag. `DispVM.__init__` is the only non-test caller of
   `clone_properties()` on a qube.
4. Places this patch changes: one new handler in each extension that calls its owner, and one entry in the
   event filter of the audio extension.

## What stays and what changes

- The two handlers and the filter entry stay as they are in the PR. They are what I would write.
  `QubesVM.__init__` fires `domain-init` before `DispVM.__init__` copies the disposable template's properties,
  and `clone_properties()` sets them without `property-set`. Reacting to `clone-properties` with the function
  that already owns the tag fixes it in 4 lines per extension, with no second copy of the tag logic. The
  `"clone-properties"` entry in the audio filter is needed: the qube is still being constructed, and the
  filtered branch would ask libvirt whether it runs, as on `domain-init`.
- The tests shrink from 46 to 29 lines. They use the fixture's `self.appvm_alt` as the system default instead
  of creating a qube, and the assertions that also pass on `main` are gone. All four subtests fail without the
  fix.
- The two handler comments are reworded and the commit message is new: it starts with what the user sees and
  has 9 body lines instead of 13.

| | PR today | revision |
|---|---|---|
| `git diff --shortstat` against the base | 3 files, +63 -1 | 3 files, +46 -1 |
| `qubes/ext/gui.py`, `qubes/ext/audio.py` | +17 -1 | +17 -1 |
| `qubes/tests/app.py` | +46 | +29 |

Commit cd7808ed on `main` 54618967, tree 6481b6cf.

Duplication counts (code skill C3.7): a handler for `clone-properties`: 0 on base, 2 on head, one per
extension. Each calls the function of its own extension that sets the tag; the tag logic itself stays in one
place per extension.

## Must keep working (checked before and after)

1. A disposable of a disposable template on the default guivm and audiovm keeps `guivm-<default>` and
   `audiovm-<default>`.
2. Changing `guivm` or `audiovm` of a qube still swaps the tag (`test_113`, `test_115`).
3. `qvm-run --dispvm` starts a disposable and runs a command.

## Found on the way (not part of this PR)

- A disposable created with an explicit `guivm` that differs from its disposable template's also gets the
  template's `guivm-*` tag, because `DispVM.__init__` copies all tags of the disposable template afterwards.
  Seen in the unit environment on `main` and with the commit (`guivm-sys-gui guivm-sys-other`). Tracker note.
