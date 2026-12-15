BLOCKING:
- `qubes/tests/app.py:1294-1301,1317-1324` | Both tests create another AppVM when [the existing fixture](https://github.com/QubesOS/qubes-core-admin/blob/d6f47cb426bfe65aff8cc444d37cde7e147d5c3d/qubes/tests/app.py#L673-L687) already supplies `self.appvm_alt`. | Use that qube as the respective default after setting its corresponding property to `"dom0"`. Keep both tests and all four subtests. This removes 12 lines of setup without changing the scenarios.

NON-BLOCKING:
- Smallest fix | Reconcile both tags through their existing owners after property cloning, skipping the audio QubesDB update during construction. The production diff does that.
- State ownership | `GUI.on_property_set` (`qubes/ext/gui.py:122-137`) and `AUDIO.set_tag_and_qubesdb_entry` (`qubes/ext/audio.py:56-71`) own the tags. The new handlers at `gui.py:109-114` and `audio.py:95-102` delegate to them. `audio.py:70` filters the QubesDB update. No new scheduling or duplicate tag computation.
- Existing helpers | Searched `clone_properties`, `clone-properties`, both tag prefixes, and the app fixtures. `PropertyHolder.clone_properties` emits the event at `qubes/__init__.py:789`. The existing init/load handlers skip `None`, so neither can clear a stale tag.
- Tests | `qubes/tests/app.py:1307-1313,1330-1336` check the inherited property and exact resulting tag set. Neither test merely exercises a guard.
- Scope | No operator, default, or existing test changes. The handlers run even when `proplist` excludes the property. Audio consequently removes and re-adds an unchanged tag, firing both tag events (`qubes/vm/__init__.py:209-222`). The later template-tag copy at `qubes/vm/dispvm.py:421` still affects explicit overrides, as before.

CHOICE: n/a
VERDICT: shrink
