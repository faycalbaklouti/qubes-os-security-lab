# PLAN: QubesOS/qubes-video-companion#49, revision by its code author

## Problem

`qvm-device webcam list` fails in qubesd when a qube publishes malformed webcam data in its own QubesDB. The three reported values are: a parent without a colon (`ValueError` from unpacking `split(":", maxsplit=1)`), a parent that points back to the webcam itself (`webcam:video0`: the lookup builds the same `WebcamDevice` again and `vendor`/`name`/`device_id` recurse until `RecursionError`), and a format with non-ASCII bytes (`decode("ascii", errors="strict")` raises `UnicodeDecodeError`).

A fourth way follows from the same parsing. The parent identifier becomes a QubesDB path in the USB extension (`/qubes-usb-devices/<ident>`). The QubesDB client refuses a path with a character outside `[A-Za-z0-9_/.:@-]` or of 64 bytes or more (`verify_path()` in `client/qdb-client.c`, `QDB_MAX_PATH 64`). The Python binding then raises `qubesdb.Error` unless errno happens to be `ENOENT`. So `usb:2-1+x` or a very long identifier can break the listing too. This will be checked live.

## Owner note (qubes-code-quality C1.2)

1. Owner: `WebcamDevice._get_parent_device()` parses `/webcam-devices/<port>/parent`; the `formats` property parses `/formats/*`.
2. Existing pieces: the file's pattern for untrusted values used as identifiers is a full-match regex on the raw bytes, then decoding (`attachment` with `connected_to_re`, lines 131-148). `format_re` and its warning branch reject bad formats. `_sanitize()` has one caller, the parent parse.
3. Siblings: the sender (`scripts/udev-handler`) writes only `parent=usb:<sysfs name>` ("for now support only USB parent device"). The kernel names USB devices `"%d-%s"` from the bus number (below `USB_MAXBUS`, 64) and `devpath` (`char devpath[16]`, so at most 15 digits and dots). A USB device has no parent (usb-proxy `core3ext.py`: "A USB device has no parents.").
4. Places this patch changes: `_get_parent_device`, `formats`, the module's regex list, and the deletion of `_sanitize` and `import string`, which lose their only user.

## Options

A. The current head `8cc65e2` (+15 -5): `parent_re` allows `usb|pci` and `[A-Za-z0-9_.-]{1,64}`, so an identifier of 45 or more characters still makes an invalid path. It also adds a new warning, writes the format warning branch twice, and leaves `_sanitize` unused.
B. Round 1's plan: `partition(":")`, `parent_devclass != "usb"`, and `errors="replace"`. It fixes the three reported values but passes any `_sanitize`d identifier to the USB lookup, which keeps the fourth way open.
C. Validate the whole parent value with one bounded full-match bytes regex, `rb"\Ausb:[0-9]{1,2}-[0-9.]{1,15}\Z"`, then decode it as `attachment` does. Delete `_sanitize` and `import string`. Keep B's `errors="replace"` for formats, so the existing check and warning reject non-ASCII values. Measured: +8 -20.

## Trade-offs

- C validates once, with the file's own pattern for identifiers. The decoded value is exactly the matched value, with no lossy step. It adds no warning wording (an invalid parent returns `None` silently, as an empty one does today) and no second format handler.
- C deletes 14 lines of the maintainer's helper, but that helper has no caller once the parent is matched in full.
- C's one behaviour change beyond the crash: a parent that isn't a USB device name is ignored, and the webcam is listed without parent details. The sender in this repository never writes anything else.
- `errors="ignore"` would turn `\xff\xfe640x480x30` into an accepted format. `"replace"` leaves a character that `format_re` rejects.

## Maintainers' preference, with evidence

- The guide asks for "Strict, simple validation: full-match regexes for names from other qubes" (section 7, qubes-video-companion#42) and says each QubesDB value is "matched against name_re, device_re, connected_to_re or format_re" (section 2).
- Allow-lists over deny-lists: omeg on qubes-core-agent-windows#21. Small steps: qubes-video-companion#24.
- The original extension (`dcd9cdc`) used `_sanitize` then `split`. Nothing in its history asks to keep `_sanitize` for other uses.

## Tests

The repository has no unit tests. Its integration tests (`tests/qvctests/integ.py`) are `qubes.tests.SystemTestCase` classes run by openQA. They start their own qubesd (`qubes/tests/__init__.py:918`) and need QVC in the template, so they can't run on the shared bare-metal hosts. No contributor commit in this repository adds one.

The live test will be on Qubes OS 4.3.2 (perf3bm, KSM off). The dom0 package is built from `main` and from this commit, and three arms run: stock, patched, stock again. One throwaway backend qube writes each case alone:
- absent parent (control);
- a valid parent `usb:2-1` whose USB device exists in the backend's QubesDB (control: the parent's details must show);
- `webcam:video0`;
- `nocolon`;
- `usb:2-1+x`;
- a 60-digit identifier;
- mixed formats `640x480x30`, `\xff\xfe640x480x30` and `320x240x15`, where exactly the two valid formats must stay (read from `admin.vm.device.webcam.Available`).

The normal-use regression: a vivid webcam published by the real sender is listed with its formats. Then CI's shellcheck and pylint run on base and head.

## Choice

C, after round 1 (GPT 6.3 Astra chose C narrowed to USB; the QubesDB finding settles it). Commit `dc1cc656`, subject "Ignore malformed webcam parent and format entries" (unprefixed, capitalised, as marmarek's `core3ext` commits are), a two-sentence body, `Fixes QubesOS/qubes-issues#11381` last.
