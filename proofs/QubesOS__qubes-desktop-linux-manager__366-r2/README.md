# qubes-desktop-linux-manager#366: device names in the devices menu, tested on Qubes OS 4.3.2

The devices tray menu reads a device's name as Pango markup. With the official 4.3.26 package, a name with a bare `&` shows no text at all, and a name with markup tags changes how the menu looks. With the change, both names show as text.

PR: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366, revision `7a335589` (one commit). The production code is the same as in the PR's first version. The revision changes the test and the commit message. It was tested as a backport onto `v4.3.26`, because a dom0 package built from `main` doesn't install on 4.3.

| Device as dom0 lists it | official `4.3.26-1` | `4.3.26` + this change |
|---|---|---|
| `Mouse: CHERRY Wireless Mouse & Keyboard`, the real usb.ids name of 046a:002a | row and submenu header empty, and the widget logs `Failed to set text ... from markup` | name shown, followed by the blue NEW marker |
| `USB_Storage: <span foreground="red" size="xx-large"><b>FAKE DOM0</b></span> SER123` | "FAKE DOM0" in large red letters in the row, the submenu header and the microphone's "Detach from test-usb with ..." row | the tags shown as text in the row and in the microphone row |
| ordinary block device, microphone, attach submenu | normal | normal |

![official 4.3.26: the CHERRY row is empty and FAKE DOM0 is large and red](366-official-menu.png)

![4.3.26 with the change: both names are shown as text](366-patched-menu.png)

With the official package installed again, the menu looks as in the first run (`366-official-again-menu.png`). In run 3 the patched widget logged no `Failed to set text` line. An ordinary block device's row looks as before (`366c-patched-menu.png`).

## How the test was run

- `test-usb` is a throwaway qube without network. Root in it wrote two USB devices into the qube's own QubesDB, which is where a USB qube publishes its devices. dom0's `qvm-device usb list` shows the names above.
- The test published the devices after the widget started, so they carry the NEW marker. It used no physical device. A real one reaches dom0 the same way.
- The microphone row needs a linked device. So the test attached the dom0 microphone to `test-usb` and named the markup device in the `device-attach-with-mic` feature of that qube. The microphone submenu then shows "Detach from test-usb with" and the device name.
- For each package the test restarted the user's devices widget, clicked the tray icon with `xdotool`, hovered the rows one by one and captured the whole dom0 screen. Run 2 covers the official package, the patched one and the official one again. Run 3 repeats the patched package.
- The RPMs come from `rpm_spec/qubes-desktop-linux-manager.spec.in`, built in a Fedora 41 container (`rpms.txt`). Each run ends with the official RPM installed again, with the same SHA-256 header as before and `rpm -V` clean. The widget is restarted, `test-usb` is removed and the microphone is detached.

## Environment

Qubes OS 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.64, `qubes-core-dom0-4.3.53`, `python3-qubesadmin-4.3.36`, in a nested test system. KSM changes memory accounting and timing, not how text is drawn. It is off in this dom0 and on in the KVM host underneath.

## Unit test and CI

The new test fails on `main`, because GTK can't parse the markup and leaves the label empty. It passes with the change and fails again with the change reverted. On the revision, CI as the repository runs it passes: 447 tests passed and 1 skipped, against 446 on `main`. Pylint gives 10.00/10, mypy and black are clean, and the screenshot job passes (`unit-and-ci.txt`).

## Not covered

- The parent line of a submenu, "This device is a child of ...", was not shown live. dom0 rejects a parent id with markup characters before it reaches the menu, because the QubesDB path check fails in the device lookup. So that escape guards against values today's dom0 doesn't pass on.
- These runs didn't capture the patched submenu headers of the two USB devices. The 12 Dec run of the same code shows that header in `proofs/QubesOS__qubes-desktop-linux-manager__366/366-bpdlm366-submenu.png`.

## Files

The two run logs are `run2.log` and `run3.log`. The four screenshots above are full dom0 screens. The test scripts are `t366.sh`, `t366c.sh` and `common.sh`, and `orwins.py` lists the menu windows. `rpms.txt` and `unit-and-ci.txt` hold the build and test records.

Models used: verification by Claude Opus 5.5, patch by Claude Opus 5.5 (production lines unchanged from the first version, whose author model is not on record), text by Claude Opus 5.5.

Written with AI assistance.

<!-- models: QubesOS/qubes-issues#11384 -->
## Models used for each step of QubesOS/qubes-issues#11384

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5 (attribution.json; the #366-r2 proof by Claude Opus 5.5) |
| review | earlier review: unknown (attribution.json); this lane's council: GPT 6.3 Astra (round 1 plan critic; round 2 cut and reader on body and title), GPT 6.3 Astra (round 3 cut and reader) |
| text | earlier: Claude Opus 5.5 and Gemini 4 Neon (attribution.json); this rewrite: Claude Opus 5.5 (prose_writer.py draft from FACTS.md; fact sheet, plan, restorations and wording fixes by Claude Opus 5.5 in this lane), cuts by GPT 6.3 Astra |
| kind judgement | unknown (original tag); kept unchanged by Claude Opus 5.5 in this lane, no SEC-KIND-XFAM verdict exists for this issue |
<!-- /models: QubesOS/qubes-issues#11384 -->
