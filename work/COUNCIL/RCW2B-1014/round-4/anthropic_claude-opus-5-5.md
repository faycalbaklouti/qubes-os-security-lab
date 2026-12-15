1. The smallest fix is to resync the `guivm-*` and `audiovm-*` tags once `DispVM.__init__` has cloned the template's properties (`qubes/vm/dispvm.py:437`). `clone_properties()` sets values through `_property_init`, which fires no `property-set` event, so the tags that `domain-init` added keep naming the system default. Yes, the diff does only that. It adds one `clone-properties` handler per extension and one event-filter entry, and nothing else changes behaviour.

2. Each extension owns its tags. In `qubes/ext/gui.py` the owner is `GUI.on_property_set` (lines 122-137). In `qubes/ext/audio.py` it is `AUDIO.set_tag_and_qubesdb_entry` (lines 56-71). These places in the diff touch the same state:
   - `qubes/ext/gui.py:109-114`, `on_clone_properties`, calls `on_property_set` and keeps no tag logic of its own.
   - `qubes/ext/audio.py:95-102`, `on_clone_properties`, calls `set_tag_and_qubesdb_entry` and keeps no tag logic of its own. It rightly skips `on_property_set`, which would also schedule the stubdom `qubes.SetAudioVM` call.
   - `qubes/ext/audio.py:70` adds `"clone-properties"` to the list of events that skip `set_qubesdb_audiovm`. This entry is needed. Outside offline mode, `is_running()` (`qubesvm.py:3065-3083`) reaches `libvirt_domain` while the qube is still being built, the same reason `domain-init` is on that list.

   No second copy computes, filters or schedules the tags.

3. I searched `qubes/` for `clone_properties` and `clone-properties`. Only `qubes/__init__.py:764-789` fires the event and `dispvm.py:437` calls it in production code; neither extension had a handler for it before. I also looked at `on_domain_init_load` in both extensions, which returns early when the value is none and so can't clear a stale tag. The two handlers reuse the existing owners, `on_property_set` and `set_tag_and_qubesdb_entry`. The tests reuse the `TC_90_Qubes.setUp` fixture (`self.appvm`, `self.appvm_alt`, `app.py:651-706`) and sit next to the matching pair `test_113_guivm` and `test_115_audiovm`. Nothing in the repository already handles this event for these tags.

4. I would delete nothing.
   - `self.appvm_alt.guivm = "dom0"` in `test_120` is needed. Without it, setting `default_guivm` raises "Loops in guivm are unsupported" (`gui.py:79-90`).
   - All four subtests fail on `main` (`1014-final.txt`, unittest runner section), so each one tests behaviour, not a guard.
   - The `hasattr(vm, "guivm")` and `hasattr(vm, "audiovm")` checks (`gui.py:113`, `audio.py:99`) never fire on a shipped path, because only `DispVM` calls `clone_properties()` on a qube. `RemoteVM` has neither property. They do match how the same files guard handlers that run for every VM class (`gui.py:98`, `gui.py:144`, `audio.py:163`), so they stay.
   - No test checks a guard on its own. The event-filter entry has no test, because tests run in offline mode. A mock test for it was rejected in round 2, and I agree.

5. Beyond the bug:
   - `clone_properties()` on any qube now resyncs both tags. In production only `DispVM` calls it on a qube; the other callers are integration tests, where the resync is the correct result.
   - The handlers don't look at `proplist`. They resync to the current value, which is harmless when that property wasn't cloned.
   - No operator, default, public API, existing test, `version` or changelog changes.
   - The second bug, `self.tags.update(template.tags)` at `dispvm.py:451` copying the template's `guivm-*` tag onto a disposable created with an explicit guivm, is left alone and goes to a tracker note. That matches marmarek's "lets try to not test several changes at the same time." (https://github.com/QubesOS/qubes-core-libvirt/pull/53).

BLOCKING: none

NON-BLOCKING:
- `qubes/tests/app.py:1293-1320`: in both tests, the `"dom0"` subtest passes only because the stale tag is removed. The matching `guivm-dom0` or `audiovm-dom0` tag arrives anyway through `tags.update(template.tags)` (`dispvm.py:451`), so both subtests check the same removal. | No change: each subtest fails on `main` on its own, and the `None` case is the one that leaves a policy-matching tag on a qube with no GUI or audio VM.
- Commit message: the subject is 49 characters with no prefix and an imperative capitalized verb. The body is 9 lines before the `Fixes QubesOS/qubes-issues#11371` line, within the repository's p90 of 9 (guide, section 5). | No change.
- The shipped tree is cd7808ed, tree 6481b6cf, +46 -1. That matches `PLAN.md`. | The judge pushes only that tree and records it in the note.

CHOICE: n/a

VERDICT: ship
