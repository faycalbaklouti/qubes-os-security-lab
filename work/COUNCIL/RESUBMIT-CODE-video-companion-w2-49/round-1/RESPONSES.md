# Responses, council RESUBMIT-CODE-video-companion-w2-49 round 1 (plan)

Author: Claude Opus 5.5 (writer gate; Fable 5.2 unavailable at lane start). The round is `incomplete`: GPT 6.3 Astra answered, and both Gemini critics (4 Neon, 4 Carbon) timed out at 900 s with empty answers, which counts as not done. Round 2 runs again with both other families.

`git diff --shortstat` against `main`:
- before the round: `1 file changed, 15 insertions(+), 5 deletions(-)` (PR head `8cc65e2`);
- after it: `1 file changed, 8 insertions(+), 20 deletions(-)` (commit `dc1cc656`, tree `0e9e7fc0`).

The file shrinks by 12 lines, and added lines drop from 15 to 8. The 15 extra deletions are `_sanitize` and `import string`, which lose their only user.

## GPT 6.3 Astra

BLOCKING
1. "B validates the parent class but not the parent identifier". Accepted, fixed in the owner (`_get_parent_device`) with no new branch: one bounded full-match bytes regex, `parent_re = rb"\Ausb:[0-9]{1,2}-[0-9.]{1,15}\Z"`, then decoding, as `attachment` does. New evidence makes this required rather than stylistic. The identifier becomes the QubesDB path `/qubes-usb-devices/<ident>` in the USB extension. qubes-core-qubesdb's client `qdb_list()` runs `verify_path()`, which rejects characters outside `[A-Za-z0-9_/.:@-]` and paths of `QDB_MAX_PATH` (64) bytes or more. The Python binding raises `qubesdb.Error` unless errno is `ENOENT`. The bounds follow the kernel's USB names, `"%d-%s"` from the bus number (below `USB_MAXBUS`, 64) and `char devpath[16]`: at most 18 characters, so the path stays at most 37 bytes. `_sanitize` and `import string` are deleted. Case B (`usb:2-1+x`, 60-digit identifier) is added to the live test.
2. "Add a focused listing regression test in the existing fixture". Rejected, with the reason. `tests/qvctests/integ.py` holds `qubes.tests.SystemTestCase` classes (through `ExtraTestCase`). They start their own qubesd servers (qubes-core-admin `qubes/tests/__init__.py:918`) and skip unless QVC is installed in the template, so a new test there couldn't be run on the shared bare-metal hosts. A test we can't run in its three arms isn't evidence (qubes-code-quality C4.2). Every commit under `tests/` in this repository is marmarek's (`git log -- tests/`), and no contributor fix carries one; C4.1 covers repositories without unit tests ("verified by ... testing the installed package"). The limitation is recorded, and the installed-package test runs in three arms.
3. "The regression check can miss lost formats". Accepted. Added: a mixed-format case (`640x480x30`, `\xff\xfe640x480x30`, `320x240x15`) whose retained list must be exactly `640x480x30 320x240x15`, read from qubesd's `admin.vm.device.webcam.Available` answer; an absent-parent control; and a valid `usb:2-1` parent whose USB device exists in the backend's QubesDB, whose details must show. Each case runs alone on the stock, patched and stock-again packages.

NON-BLOCKING
4. Keep both changes in the extension. Agreed.
5. USB only, no `pci`. Agreed (in `parent_re`).
6. Keep `errors="replace"` for formats. Agreed, kept.
7. No new parent warning. Agreed: an invalid parent returns `None` silently, as an empty one already does.
8. CI's shellcheck and pylint on both revisions. Accepted. CI's two commands run on base and head. Since CI's pylint doesn't cover `core3ext`, pylint also runs on `core3ext/qvc/__init__.py` with qubes-core-admin on the path, for information only.
9. "dead today, because split raises before it" is wrong. Fixed: the claim is gone from PLAN.md; the guard did catch `usb:`.
10. "The VM side" and "No sender writes another class". Fixed: "the sender in this repository never writes anything else".
11. The plan's opening. Fixed: PLAN.md opens with the listing failure.
12. "It is verified live". Fixed: "The live test will be on ...".
13. The `block.py` claim overstates. Fixed: PLAN.md says only that `dcd9cdc` used `_sanitize` then `split`.
14. Keep the unprefixed subject and `Fixes QubesOS/qubes-issues#11381`. Agreed.

CHOICE C narrowed to USB: adopted.
