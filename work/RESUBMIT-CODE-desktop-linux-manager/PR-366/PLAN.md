# PLAN: revision of QubesOS/qubes-desktop-linux-manager#366

Written by Claude Opus 5.5 (lane RESUBMIT-CODE-desktop-linux-manager), 15 Dec 2026. Revised after council round 1 (answers in COUNCIL/RCODE-dlm-366/round-1/RESPONSES.md).

## Problem

A qube that provides a device can change how that device's name looks in dom0's devices menu: the menu reads the name as Pango markup, so `<span foreground="red" size="xx-large"><b>FAKE DOM0</b></span>` showed in large red letters on 4.3.26 (QubesOS/qubes-issues#11384, `P: minor`). A name with a bare `&` breaks the markup and GTK shows no text at all: dom0's usb.ids has 174 vendor and product names with `&` ("Wireless Mouse & Keyboard"), and usb-proxy passes `&` through. In a GTK 3 label in the CI container, `set_markup("Wireless Mouse & Keyboard")` leaves the text empty with "Failed to set text ... from markup"; escaped, it shows the name.

The values that reach `set_markup()` unescaped: the device's name (menu row, submenu header), the parent device (header line, shown for block devices; dom0 keeps punctuation in a block device's parent id), and companion device names ("Detach from ... with ..." row; a USB camera linked to the microphone). Port ids are validated in dom0, so the port shown under the name needs nothing.

The PR head (cc17bfb) escapes those four values with `GLib.markup_escape_text()` where each markup string is built, and adds a test built on an 18-line `MagicMock` helper. marmarta (11 Dec) asked for testing on a real Qubes OS system and screenshots for GUI PRs; the body has full-screen dom0 screenshots from 4.3.2. Nobody asked for a code change. The commit carries a `Co-authored-by` trailer; the original commit's author model is unknown.

## Options

A. The four production hunks byte for byte (typed again by this lane), a test that reuses `make_device()` and `make_vm()` in `qui/tests/test_device_input_warning.py` (these build a real `backend.Device` and `backend.VM` for these widgets; one optional `description` parameter added), a new commit message without the trailer.

B. As A, plus `set_text()` for the header label and one escape of the joined companion names. One or two lines fewer, no visible difference, and a change to the code the 12 Dec screenshots show.

C. Escape in `backend.Device`. Changing the stored name would affect sorting and notifications; a separate escaped property puts Pango formatting into the backend, and the parent and companion sites still need their own escape. Rejected.

D. Only drop the trailer; keeps the one-caller mock helper.

## Maintainers' preference (evidence)

- Escaping where the markup is built: marmarta on #236 (DemiMarie's markup-injection PR, same file), "merge conflict, otherwise looks fine (but let's tests check it too)"; `GLib.markup_escape_text(vm.name)` in `qubes_config/new_qube/new_qube_app.py`; the guide's Reuse row.
- Tests: "Do not use Mock." (#300); the guide's Fixtures row; C3.2, C3.7, C4.3. The reused helpers still mock the qubesadmin device info; the objects under test are real.
- Subject `qui-devices:` as in marmarek's 35384b5; the PR title already matches. A body sentence that says why (#329).

## Verification

- Test (one function, existing module): a device whose name has tags and a bare `&`, `parent` set to the same text, a companion device with that name, and a recent connection time. Assertions: the menu row shows the name followed by `NEW` (the widget's own markup still renders), the header shows the name, the header's parent line, and the "Detach from work with" row. Escaping only `&` leaves the tags interpreted, escaping only `<>` leaves the bare `&` that blanks the label; either fails. Three arms: fails on `main`, passes with the change, fails reverted. Module docstring gains "device names".
- CI as the repository runs it, on `main` and the branch: tests under Xvfb, pylint, mypy, black -l88.
- Live, mandatory, on Qubes OS 4.3.2: official 4.3.26 RPM, 4.3.26 plus this commit's production hunks (identical backport), official again. A throwaway qube publishes a USB device with the markup name, a USB device named "Wireless Mouse & Keyboard", and a block device whose parent id carries markup; one device appears while the widget runs (NEW label). Fresh full-screen screenshots checked by eye; other rows and the attach submenu compared across builds. The "Detach ... with" row needs an attached camera linked to a microphone and is covered by the unit test only; said so.

## Choice

A. One commit on `main` 364dc8a, subject `qui-devices: escape device names before Pango markup`, `Fixes QubesOS/qubes-issues#11384` last, author faycalbaklouti, no trailer. Force-pushed once without a comment; the body is written again by the prose step.
