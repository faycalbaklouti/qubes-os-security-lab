# PLAN: QubesOS/qubes-video-companion#49, revision by its code author (Claude Opus 5.5)

## Problem

`qvm-device webcam list` fails in dom0 when a qube that offers webcams publishes a malformed entry in its own QubesDB. Three values do it on `main` `b9a06e9`: a parent that points back to the webcam (`webcam:dev-video0`, the lookup builds the same device again until `RecursionError`), a parent without a colon (`ValueError` from unpacking `split`), and a format with non-ASCII bytes (`UnicodeDecodeError` from `decode(errors="strict")`). The 12 Dec bare-metal run showed all three on `release4.3`, which has the same file.

## Why the code is written again

DEEP-ATTRIB (RESUBMIT-ATTRIB/attribution.json) says the PR's commit `8cc65e2` was written by Gemini 4 Carbon. The brief requires such code to be written again by a Claude model. An earlier rework (RESUBMIT-CODE-video-companion-w2, commit `dc1cc656`) has no readable transcript on aws2, so it is not reused as code. Its plan-round critique (GPT 6.3 Astra) is used as input below.

## Owner note (C1.2)

1. Owner: `WebcamDevice._get_parent_device()` parses `/webcam-devices/<port>/parent`; the `formats` property parses `/formats/*`. Both read untrusted QubesDB values from the backend qube.
2. Existing pieces: the file's pattern for an untrusted identifier is a full-match bytes regex, then decode (`attachment` with `connected_to_re`). `format_re` and its warning branch already reject bad formats. `_sanitize()` has one caller, the parent parse.
3. Siblings: the only writer, `scripts/udev-handler`, writes `parent=usb:<busnum>-<devpath>` and nothing else ("for now support only USB parent device"). The USB extension (qubes-app-linux-usb-proxy `core3ext.py`) says "A USB device has no parents", so a USB parent can't loop. It turns the identifier into the QubesDB path `/qubes-usb-devices/<ident>`, and the QubesDB client refuses paths of 64 bytes or more (`QDB_MAX_PATH`).
4. Places this patch changes: the module regex list (`parent_re`), `_get_parent_device`, `formats`, and the deletion of `_sanitize` and `import string`, which lose their only user.

## Options

A. Keep the PR head: `parent_re` allows `usb|pci` and `[A-Za-z0-9_.-]{1,64}`, adds a new warning, and wraps the format decode in a second `except` branch with the same "Invalid format" warning. Two places reject a format, `_sanitize` and `string` stay with no user, and `pci` is a class no sender writes.
B. `partition(":")` plus `devclass == "usb"` and `errors="replace"`: fixes the three reported values but passes any `_sanitize`d identifier to the USB lookup.
C. One full-match bytes regex on the raw parent, `rb"\Ausb:[0-9]{1,2}-[0-9.]{1,15}\Z"` (kernel USB names: bus number below `USB_MAXBUS` 64, `char devpath[16]`), then decode and split on the one colon. An invalid parent returns `None` like an empty one already does. Formats are decoded with `errors="replace"`, so the existing `format_re` check and warning reject non-ASCII values. Delete `_sanitize` and `import string`. Measured: +8 -20 in one file.

## Trade-offs

- C validates once, in the owner, with the file's own idiom, and leaves one place that rejects a format. It deletes a maintainer helper, but that helper has no caller after the full match.
- C ignores any parent that isn't a USB device name: the webcam is still listed, without parent details. The sender in this repository writes nothing else.
- No warning for an invalid parent: `parent_device` repeats the lookup while it is `None`, so a warning would be logged several times per listing (the 12 Dec run of the PR head shows three per list). Silent matches the empty-parent case.
- `errors="ignore"` would turn `\xff640x480x30` into a valid format; `"replace"` keeps a character `format_re` rejects.

## Tests (C4.1, C4.3, C4.7)

The repository has no unit tests. Its integration tests (`tests/qvctests/integ.py`, `TC_00_QVCTest`) run in openQA through `qubes.tests.extra.for_template`, and `wait_for_webcam()` already lists `devices["webcam"]` in-process. One test fits that class with its fixtures: `test_023_webcam_malformed_qubesdb` writes the three values in the started source qube with `qubesdb-write`, lists webcams, and checks that both bad-parent webcams are listed as plain "Camera" and that the mixed formats keep only `320x240x15`. It is 20 lines in its own commit after the fix, because it needs the fix.

Three arms on the e2e1 lab3 dom0 (Qubes OS 4.3.2), under its LOCK, with qubesd stopped as `qubes.tests.run` requires: the dom0 package built from `main` plus the test commit (expected: the test errors), from the branch (passes), and `main` plus the test again. The template is a throwaway clone with `supported-rpc.qvc.Webcam` set by hand, since the test needs only `qubesdb-write` in the qube.

The installed-package run with qubesd: `qvm-device webcam list` after each case alone in a throwaway backend qube, stock, patched and stock again: absent parent, valid `usb:2-1` whose USB device exists in the backend's QubesDB (its details must show), `webcam:dev-video0`, `nocolon`, a 60-digit identifier, and mixed formats `640x480x30`, `\xff\xfe640x480x30`, `320x240x15`. CI's shellcheck and pylint on `main` and on each commit.

## Maintainers' preference, with evidence

- Guide section 7: "Strict, simple validation: full-match regexes for names from other qubes" (qubes-video-companion#42); section 2: each QubesDB value is "matched against name_re, device_re, connected_to_re or format_re".
- Allow-lists over deny-lists (omeg, qubes-core-agent-windows#21). Small steps (qubes-video-companion#24).
- Tests live in `tests/qvctests/integ.py` (marmarek's commits `ed74237` "tests: qvm-device integration", `e65cb72`); the `tests:` prefix is the repository's.

## Commits

1. `Ignore malformed webcam parent and format entries` (unprefixed, capitalised, like marmarek's `core3ext` commits), two short paragraphs, `Fixes QubesOS/qubes-issues#11381` last.
2. `tests: list webcams with malformed QubesDB entries`.

## Choice

After council round 1 (GPT 6.3 Astra, RESPONSES.md): C, with `parent_re` mirroring the USB extension's port grammar (`usb_device_re`) in dotted form, `rb"\Ausb:[0-9]{1,2}-[0-9]{1,3}(\.[0-9]{1,3}){0,5}\Z"`, and the existing integration tests `test_021`/`test_022` run with the new `test_023` in all three arms on a template clone that has the VM package built from `main` installed. Commits `64ee484` (fix) and `01f07ac` (test). The integration test sits in its own commit after the fix. The PR title becomes the new commit subject plus `[bug:low]`. The kind stays `bug`: the demonstrated effect is that dom0 can't list the qube's webcams, and an attach that reads formats fails too. That is denial of service, which Qubes OS doesn't count as security.
