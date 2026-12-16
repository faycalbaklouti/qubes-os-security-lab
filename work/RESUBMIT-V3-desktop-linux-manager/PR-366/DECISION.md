# QubesOS/qubes-desktop-linux-manager#366: decision

Decision: keep the production behaviour, rewrite the test and split the commits; queued as pr-revision. Every changed line typed in this session by Claude Opus 5.5. The head's commit has no recorded author model (attribution.json "unknown"), so nothing is reused from it as is.

- Escaping device data with `GLib.markup_escape_text()` at the four places it enters Pango markup is the change I would write (guide: escape any string a qube controls; every other `set_markup()` in qui/devices takes constant text or validated qube names).
- The test goes into the existing qui/tests/test_device_input_warning.py with its `make_device` helper instead of a new MagicMock helper in another file.
- The final tree equals the earlier rework's shape-reviewed tree f3968f9ab14bf6b96a60312f0a74f7bc69cdfdb4 (lane RESUBMIT-CODE-desktop-linux-manager, Claude Opus 5.5), so its live proof proofs/QubesOS__qubes-desktop-linux-manager__366-r2 holds.
- Commits: fix with `Fixes QubesOS/qubes-issues#11384`, then the test. Title unchanged.
- No reply: marmarta asked on 11 Dec for tests on a real system and screenshots, which our 12 Dec comment and this body answer; no code change was asked.
- shortstat vs main: head 2 files +56 -4; revision 2 files +34 -7 (9/4 production both).
