# Facts for QubesOS/qubes-issues#11384 (body rewrite)

Title (new, kind and priority unchanged): Devices widget shows an empty row for device names containing & [bug:low]

- What the user sees: the devices tray menu (qui-devices) in dom0 passes device names to GTK as Pango markup. A USB device whose name contains `&` shows an empty row and an empty submenu header. The test used the name usb.ids lists for USB ID 046a:002a, `CHERRY Wireless Mouse & Keyboard`, written into QubesDB; no physical USB device was tested. The qube that provides the device can also change the colour and size of its name in the menu, for example "FAKE DOM0" in large red letters.
- Who hits it and when: anyone with a device whose name has a bare `&`, every time the menu opens (a lone `<` was not tested). The name comes from the qube that provides the device (for USB, the USB qube).
- Release: R4.3, qubes-desktop-linux-manager 4.3.26-1 (official RPM).
- Steps (the commands of the 15 Dec 2026 run on a Qubes OS 4.3.2 test system; start from a running throwaway qube without network, called test-usb; step 1 runs in that qube as root, steps 2 and 3 in dom0):
  1. In the qube as root, publish two USB devices in its QubesDB, where a USB qube publishes its devices:
```
qubesdb-write /qubes-usb-devices/1-9/desc "dead:beef <span\x20foreground=\"red\"\x20size=\"xx-large\"><b>FAKE\x20DOM0</b></span> Disk SER123" /qubes-usb-devices/1-9/usb-ver 2 /qubes-usb-devices/1-9/interfaces ":080650:" /qubes-usb-devices/1-10/desc "046a:002a Cherry Receiver SER456" /qubes-usb-devices/1-10/usb-ver 2 /qubes-usb-devices/1-10/interfaces ":030102:" /qubes-usb-devices ""
```
  2. In dom0: `qvm-device usb list` shows `test-usb:1-10  Mouse: CHERRY Wireless Mouse & Keyboard` and `test-usb:1-9   USB_Storage: <span foreground="red" size="xx-large"><b>FAKE DOM0</b></span> SER123`.
  3. Click the devices icon in the tray.
- Expected: the menu shows both device names as plain text.
- Actual: the Mouse row is empty, and the storage row shows "FAKE DOM0" in large red letters. The widget journal logs `qui-devices[141439]: Failed to set text 'Mouse: CHERRY Wireless Mouse & Keyboard' from markup due to error parsing markup: Error on line 1: Entity did not end with a semicolon`.
- Screenshot (full dom0 screen, official 4.3.26-1, visually checked: empty Mouse row, large red FAKE DOM0 row): https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e9827506426a759c31e13dc1a6404ad158db5239/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-official-menu.png (alt text: "Official 4.3.26: the Mouse row is empty and FAKE DOM0 is large and red"). Embed it once under Actual behavior.
- Cause pointer (one permalink): the device name goes straight into `set_markup()`: https://github.com/QubesOS/qubes-desktop-linux-manager/blob/04b471e4e88b9d8b88eb3fdbe2ce8f92afbc34ec/qui/devices/actionable_widgets.py#L552-L558 (tag v4.3.26)
- Fix: QubesOS/qubes-desktop-linux-manager#366 (open). It escapes device names before they go into markup. With it both names show as text (the PR and its proof page carry the before and after screenshots).
- Proof page (test runs on Qubes OS 4.3.2 with the official package and with the change, screenshots, logs): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e9827506426a759c31e13dc1a6404ad158db5239/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/README.md
- Limitation (under Additional information): no physical USB device was tested.
- Dropped on purpose: the 12 Dec bare-metal appendix (helper scripts, journal, pixel statistics), the note about the manufacturer field, the closed PR #236 reference, the second screenshot (it belongs to the PR).
- Disclosure sentence facts: an AI agent ran the test on a Qubes OS 4.3.2 test system, captured and checked the screenshot, and wrote this text; no person checked them by hand.

Placement (council round 1): Actual keeps the observed result visible in plain words (one short code block at most). Put the decisive trace lines in exactly one <details><summary>...</summary> fold under Additional information, then the proof link. No fold anywhere else.
Fold content: the `qvm-device usb list` lines and the decisive journal line. The screenshot stays visible under Actual.

Format: QubesOS/qubes-issues, an edit in place of our own open issue (filed with the Minor bug report template). Use the six template headings exactly, nothing else: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information. Our fix PR is open, so the issue stays short and points to it; the PR carries the explanation. Brief summary: what the user sees, who hits it and when, in one to three sentences, the first with no file, function or variable name. Expected and Actual are observations. Additional information points (cause, fix link, workaround, affected releases, proof), it doesn't narrate. At most one <details> fold with the decisive lines of the observed trace; full logs stay on the proof page. No mentions (the issue is already open). No lab host or lab qube names, no lane or audit IDs, no model names. This is a bug, not a security issue: no security-grounds paragraph and no security claim. The body ends with exactly one line: `Written with AI assistance: <what the AI did and what was checked by hand>.`
