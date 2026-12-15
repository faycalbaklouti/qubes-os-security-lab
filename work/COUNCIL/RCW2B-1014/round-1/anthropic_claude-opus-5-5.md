1. The smallest fix is to resync the `guivm-*`/`audiovm-*` tag once the disposable template's properties have been cloned. `clone_properties()` already fires `clone-properties` for this (`qubes/__init__.py:789`), and until now nothing handled it. The diff does only that: one handler per extension, one filter entry, and two tests. Without tests it is 17 changed lines.

2. The tag state is owned by `GUI.on_property_set()` (`qubes/ext/gui.py`) and `AUDIO.set_tag_and_qubesdb_entry()` (`qubes/ext/audio.py:55`). Places in the diff that compute or schedule the same thing:
   - `qubes/ext/gui.py:109-114`: the new `on_clone_properties`, which calls the owner.
   - `qubes/ext/audio.py:95-102`: the new `on_clone_properties`, which calls the owner.
   - `qubes/ext/audio.py:70`: `"clone-properties"` added to the filter that skips the libvirt `is_running()` lookup during construction.

   Neither handler copies the tag logic. Two existing siblings set the same tag: `on_domain_init_load` in both extensions, and `DispVM.__init__`'s `self.tags.update(template.tags)` (`qubes/vm/dispvm.py:421`). The diff leaves both alone.

   AUDIO calls `set_tag_and_qubesdb_entry` rather than `on_property_set`. That is right: `on_property_set` would also run the stubdom AudioVM path, which can log the "Cannot change dynamically audiovm" warning on a qube that is still being built.

3. The patch reuses existing pieces: the `clone-properties` event, `on_property_set` and `set_tag_and_qubesdb_entry`, and the existing filter tuple. It also copies the layout of the `test_113_guivm`/`test_115_audiovm` tests in `qubes/tests/app.py`. What I searched:
   - every `clone-properties` and `clone_properties(` use in `qubes/`
   - every `guivm-`/`audiovm-` reference in `qubes/tests/*.py` and `qubes/tests/vm/*.py`
   - the tests in `qubes/tests/ext_gui.py` and `qubes/tests/ext_audio.py`: they are mock-based and have no tag fixture, so `app.py` is the right home
   - `qubes/vm/dispvm.py:395-421`

   No existing helper already resyncs tags after a clone.

4. Nothing needs to be deleted. Three things are worth noting:
   - Each test has a precondition line, `self.assertEqual(dispvm.guivm, self.appvm.guivm)` and the `audiovm` twin. They check `clone_properties()`, which already worked, so they pass on `main`. They guard a premise, not the fix.
   - The `hasattr(vm, "guivm"/"audiovm")` guards aren't covered by any test. They can still be reached: handlers attach to `LocalVM`, and `AdminVM(LocalVM)` has neither property. They also match the files' own `hasattr` idiom.
   - The `"clone-properties"` filter entry isn't load-bearing in unit tests. With it removed, `app.py`, `vm/dispvm.py` and `ext_audio.py` still give 100 passed and 1 skipped. In qubesd it saves a libvirt `lookupByUUID` and stops `_is_running = False` being cached while the qube is built. That matches the filter's purpose (b9333d78 by fepitre), so it stays.

5. Nothing changes beyond the bug. Operators, defaults, public API and existing tests are untouched.
   - The handlers also run for other `clone_properties()` callers on qubes (integration tests, `storage_lvm` test). For those they set the tag to the qube's real value, which is correct.
   - On a disposable with default values, AUDIO removes and re-adds the same tag. Nothing outside sees it, because the qube isn't in `app.domains` yet.
   - Tests in scratch copies:

     | Tree | Result |
     |---|---|
     | Head, the four guivm/audiovm tests | 4 passed |
     | `main` with the new tests | `test_120` and `test_121` fail with `Items in the first set but not the second`; `test_113` and `test_115` pass |
     | Head, `app.py` + `vm/dispvm.py` + `ext_admin.py` | 96 passed, 1 skipped |
     | Head, `ext_gui.py` + `ext_audio.py` | 22 passed |

     I didn't run the full suite: I stopped it unfinished.

BLOCKING: none

NON-BLOCKING:
- `qubes/tests/app.py`: the `self.assertEqual(dispvm.guivm, self.appvm.guivm)` line in `test_120` and the `self.assertEqual(dispvm.audiovm, self.appvm.audiovm)` line in `test_121` pass on `main` and test the clone, not the tag fix | delete both lines; the tag-set assertions stay.
- The commit body is 14 lines, over the 10-line maximum in qubes-code-quality C5.1 and the repo's p90 of 9 (`qubes-core-admin.md` section 5) | delete the closing paragraph "Handle clone-properties in both extensions and set the tags from the cloned values." because it repeats the subject, and delete the "e.g. guivm-sys-gui on a disposable whose guivm is dom0 or None," clause. That leaves cause, effect and the `Fixes` line at about 10 lines.

CHOICE: n/a

VERDICT: ship
