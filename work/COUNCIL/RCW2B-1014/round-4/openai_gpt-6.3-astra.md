BLOCKING: none

NON-BLOCKING:
- The smallest fix is to refresh both tags from the effective properties after cloning, without querying QubesDB during construction. | The diff does that. Keep both handlers and the event filter.
- `qubes/ext/gui.py:109-114` calls the tag owner, `GUI.on_property_set()` at lines 122-137. `qubes/ext/audio.py:95-102` calls `AUDIO.set_tag_and_qubesdb_entry()` at lines 56-71. Line 70 excludes cloning from the QubesDB update. | Neither handler duplicates tag computation or schedules a second update.
- I searched for `clone_properties`, `clone-properties`, both tag prefixes, tag helpers and the neighbouring tests. `qubes/__init__.py:789` already emits the event. The existing initialization handlers skip `None`, so they cannot clear stale tags. | Keep the existing tag owners and reuse `TC_90_Qubes.setUp()` at `qubes/tests/app.py:651-688`.
- `qubes/tests/app.py:1293-1320` checks the resulting tag sets for both replacement and removal. The supplied unit trace shows all four subtests fail with the original extensions and pass with the fix. | Delete no tests or setup lines. Neither test merely exercises a guard.
- Both handlers run even when the property is absent from `proplist`. The audio helper removes and re-adds an unchanged tag, firing tag events (`qubes/vm/__init__.py:209-222`). No default, operator or existing test changes. The later template-tag copy at `qubes/vm/dispvm.py:451` remains unchanged. | No deletion warranted. Keep the pre-existing explicit-override case separate.

CHOICE: n/a

VERDICT: ship
