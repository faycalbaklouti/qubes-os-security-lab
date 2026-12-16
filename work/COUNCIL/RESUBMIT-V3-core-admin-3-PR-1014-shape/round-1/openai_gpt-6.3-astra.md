BLOCKING: none

NON-BLOCKING:
- Smallest fix | Refresh both tags from the disposable’s effective properties after cloning, without updating QubesDB during construction. The diff does only that for the reported case.
- State ownership | `qubes/ext/gui.py:109-114` delegates to `GUI.on_property_set()` at lines 122-137. `qubes/ext/audio.py:95-102` delegates to `AUDIO.set_tag_and_qubesdb_entry()` at lines 56-71. Line 70 extends the existing QubesDB filter. Neither handler duplicates tag computation or schedules work.
- Existing helpers | Searched `clone_properties`, `clone-properties`, both tag prefixes and their event handlers. The existing initialization handlers skip `None`, so they cannot clear stale tags. The tests reuse `TC_90_Qubes.setUp()` at `qubes/tests/app.py:651-690`, including `appvm` and `appvm_alt`.
- Deletions | None. `qubes/tests/app.py:1293-1320` checks the complete matching tag set for both replacement and removal. Neither test merely exercises a guard. The GUI setup at line 1294 prevents a self-reference when changing the default.
- Scope | Both handlers run on every applicable VM clone, even when `proplist` omits the property. The audio helper can remove and re-add an unchanged tag. No defaults, comparison operators or existing tests change. Verified tree `6481b6cfc5c12111088e94703c57c7fae01bc475`; `git diff --check` passed. Tests were not rerun in this review.

CHOICE: n/a

VERDICT: ship
