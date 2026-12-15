# PR 366: keep the production code, rewrite the test and the message

PR: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366, head cc17bfb (one commit, base e6682af), `Fixes QubesOS/qubes-issues#11384`. Revision: one commit 2067215f on `main` 364dc8a, tree f3968f9ab14bf6b96a60312f0a74f7bc69cdfdb4 (the tree of the shape round). Earlier heads of this lane: 73a3a210 (tree 8155bbb4), 7a335589 and 330de294 (tree 575b1f52, before the companion name lost its `&` in round 4).

Written by Claude Opus 5.5 (lane writer; Fable 5.2 was unavailable, family.note). Skills and guide: as in PR-363/DECISION.md.

## Maintainer's word

marmarta, 11 Dec: "Before making further pull requests, please test them on an actual Qubes OS machine. For GUI pull requests, put a screenshot of the changes or the PR working in the PR." Our 12 Dec comment and the body answered with full-screen dom0 screenshots from 4.3.2. Asked for: testing on a real system and screenshots (done then, done again for this revision on 4.3.2). Not asked for: any code change. So no reply goes with this revision (no `reply_file`); the body is rewritten by the prose step.

## Owner note (C1.2)

1. Owner: the widgets in `qui/devices/actionable_widgets.py` that build Pango markup around a device's text (`MainDeviceWidget`, `DeviceHeaderWidget`, and `DetachWithWidget` through `SimpleActionWidget`). Not `backend.Device`: its `name` is plain text for `sorting_key`, and escaping there would put markup handling into the backend.
2. Existing helper: `GLib.markup_escape_text()`, used for qube-controlled names in `qubes_config/new_qube/new_qube_app.py` and named by the guide's Reuse row.
3. Siblings: `VMWithIcon` shows qube names (validated by qubesd) and `device.port` (port ids validated in dom0); `InfoHeader` and `EmptyInfo` use `set_text()`.
4. Places this patch changes: the four places where a device value meets markup, each escaped once where its string is built; one test in `qui/tests/test_device_input_warning.py`, whose `make_device()` gains an optional `description`.

Duplication count (C3.7): `markup_escape_text` calls in `qui/devices/`: 0 on base, 4 on head, one per value that meets markup; no value is escaped twice. Test helpers: 0 new (the head's 18-line `_fake_device()` mock is gone).

## Production code: kept

The four hunks are typed again by this lane and compared with the PR head: `qui/devices/actionable_widgets.py` is the same blob (61a39bc3) as in cc17bfb. Reasons to keep them: they escape exactly where the markup is built (marmarta on #236, the same kind of change in this file: "otherwise looks fine"), they reuse the repository's helper, and the 12 Dec screenshots show this code. The original commit's author model is unknown in the attribution record, so the lane retyped it rather than reusing the old commit; the bytes are the same.

## Test and message: rewritten

| Head (cc17bfb) | Revision (7a335589) | Why |
|---|---|---|
| `_fake_device()`, an 18-line `MagicMock` stand-in for `backend.Device`, one caller, in `test_device_widget.py` | `make_device()` and `make_vm()` in `test_device_input_warning.py`, which already build a real `backend.Device` and `backend.VM` for these widgets | no second helper (C3.2, C3.7); the guide's fixtures; "Do not use Mock" (#300) |
| one shared name for all values | three names: device and parent with tags and a bare `&`, the companion with tags only; the row also checks the NEW marker | a widget that showed the wrong value, escaped too much, or escaped only names with `&`, fails |
| `Co-authored-by` trailer | none | C5.3 |
| body named files and widgets | says what breaks and for whom | #329 |

`git diff --shortstat` against the base: before `2 files changed, 56 insertions(+), 4 deletions(-)` (9+/4- production), after `2 files changed, 34 insertions(+), 7 deletions(-)` (same 9+/4- production, 25+/3- test). Shape check: 0 failures, 1 warning (`old-tests`: the three replaced test lines are the module docstring, which now also names device names, and the optional `description` parameter of `make_device()` with its assignment; no assertion removed).

## Must keep working (C1.5)

The NEW marker on new devices, the bold parent text, the detach rows, ordinary device names, the attach submenu. Live on 4.3.2 (official, patched, official again): the rows, the submenu headers on the official package, the NEW marker, the microphone's "Detach from test-usb with ..." row, an ordinary block device and its attach submenu. Unit test only: the parent line (dom0 rejects a parent id with markup characters before it reaches the menu, so it couldn't be shown) and the text of the patched submenu headers, which run 2 didn't capture (the 12 Dec run of the same code shows it).

## Found on the way, not folded in

- A name with a bare `&` (90 vendor and 84 product names in usb.ids have one) leaves the row and the header empty on 4.3.26; shown live with the real CHERRY 046a:002a entry ("Wireless Mouse & Keyboard"). Same fix, so it is part of this PR's facts, not a new item.
- qubes-core-admin `qubes/ext/block.py`: a block device's parent id from the qube's QubesDB is looked up as a QubesDB path; an id like `<u><i>FAKE</i></u>` makes `untrusted_qdb.list()` raise `qubesdb.Error`, unhandled, and listing that qube's block devices fails. Only that qube's own devices are affected. Someone else's code: tracker note only.
- qubes-app-linux-usb-proxy `core3ext.py`: `self._name` is assigned twice, so the serial replaces the device name. Tracker note only, not checked further.
