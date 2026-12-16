BLOCKING: none

NON-BLOCKING:
- `qubes_config/widgets/gtk_utils.py:363-374` | The smallest correct fix is to write a fresh dom0 text record under the existing lock, preserving the timestamp that rejects late copy replies. The diff does that with one shared writer.
- `qubes_config/widgets/gtk_utils.py:335-360,371-374` and `qui/clipboard.py:487-500,549-550` | `copy_to_global_clipboard()` owns the affected copy. The two text paths obtain the file size at lines 373 and 487. All three operations record the GTK event time separately in `.xevent` and metadata. The latter duplication already exists in the tray. No new filtering or scheduling.
- `qubes_config/widgets/gtk_utils.py:56,60` and `qui/clipboard.py:70,78` | Searching both packages for the metadata writer, clipboard paths, type constants, lock and fixtures found the existing `NotificationApp.write_metadata()` and two definitions each of `METADATA` and `DATA_TYPE_TEXT` on the final tree. The writer moves rather than being copied, consistent with [#353](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/353). The shape checker's repeated-field warning identifies separate protocol fields within that one writer.
- `qubes_config/tests/test_gtk_utils.py:149-175` | Keep the regression test. It checks the resulting files, including the UTF-8 byte count, rather than a guard. No clipboard fixture exists in `conftest.py`. The conversion at line 162 can shrink to `**paths`. On the unmodified base, the committed test stops at the missing `METADATA` attribute; the separate run supplying that constant establishes the stale-record failure.
- `qui/clipboard.py:238-270` | Fresh metadata bypasses the legacy size guess, so copies of 65,000 bytes or more no longer trigger its oversized warning. This matches the tray's existing dom0 copy behavior. No limit, comparison operator, protocol default or existing test changes. The large-copy case was not tested live.
- Reviewed tree `c99c7c8faf1c623a332c8de0ae0a842b478da6ec` | Keep both production hunks and the test. Deleting the metadata instead would discard the timestamp check; retaining the old writer alongside the moved one would duplicate the record format.

CHOICE: n/a

VERDICT: ship
