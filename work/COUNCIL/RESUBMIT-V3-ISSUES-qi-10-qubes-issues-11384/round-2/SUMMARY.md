# Council RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11384, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 40 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 22 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 34 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11384/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The devices menu in the tray shows an empty row for a device whose name contains `&`. It happens every time the menu opens." WITH "Every time the devices tray menu opens, devices with `&` in their names have empty rows."
- REPLACE "The name comes from the qube that provides the device, and that qube can also change the colour and size of the name in the menu." WITH "The qube that supplies the device name can also change its colour and size in the menu."
- REPLACE "Start from a running qube without network, here called `test-usb`." WITH "Use a running qube called `test-usb` with no network."
- DELETE ", the way a USB qube does"
- REPLACE "In dom0, run `qvm-device usb list` and check that both devices are listed." WITH "In dom0, check that `qvm-device usb list` shows both devices."
- REPLACE "The Mouse name is a real one. It is how usb.ids lists USB ID 046a:002a." WITH "The Mouse name comes from the usb.ids entry for 046a:002a."
- REPLACE "I didn't test with a physical USB device. I only wrote the names into QubesDB." WITH "I tested with QubesDB entries, not physical USB devices."
- REPLACE "Proof page, with test runs, screenshots and logs:" WITH "Test runs, screenshots and logs:"

### Reader

1. The Qubes devices tray interprets device names as markup. This can leave ordinary device names blank or let a qube control how its device name appears in dom0.

2. Users opening the devices menu see empty rows for names containing `&`. A qube supplying a device name can also make it appear in large, coloured letters.

3. QubesOS/qubes-desktop-linux-manager#366 escapes device names before inserting them into markup.

4. The widget passes device names directly to `set_markup()`. Escaping them lets the widget retain its own formatting while displaying device names literally.

5. I’d check that the fix covers both the menu row and submenu header, preserves intentional formatting, and displays ordinary device names correctly. I’d also check the full `usb.ids` name for `046a:002a`, since the reproducer doesn’t visibly contain an ampersand.

6. I would have skimmed: “Written with AI assistance: an AI agent ran the test on a Qubes OS 4.3.2 test system, captured and checked the screenshot, and wrote this text; no person checked them by hand.”

7. There’s no “Testing and verification” fold in this issue. I’d open “qvm-device output and widget log” to confirm where the ampersand comes from and follow the proof link to compare the fixed menu with the original.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11384/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "device names containing &" WITH "device names with &"

### Reader

1. The Devices widget displays a blank row when a device name contains an ampersand. The issue is marked as a low-priority bug.

2. Users with such devices see an empty row instead of the device name.

3. Not stated.

4. Not stated.

5. I'd check whether the device remains selectable and whether the fix displays the literal ampersand without affecting other device names.

6. None.

7. No. There's no “Testing and verification” section in the supplied text.
