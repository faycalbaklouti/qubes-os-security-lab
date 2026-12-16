# Council RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11384, round 3 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11384/round-3/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Every time the devices tray menu opens, devices with `&` in their names have empty rows." WITH "The devices tray menu shows blank rows for names containing `&` every time it opens."
- REPLACE "The qube that supplies the device name can also change its colour and size in the menu." WITH "The qube supplying the name can also change its colour and size."
- REPLACE "dom0 names `1-10` from the usb.ids entry for 046a:002a, `Mouse: CHERRY Wireless Mouse & Keyboard`." WITH "For `1-10`, dom0 uses the usb.ids name for 046a:002a."
- REPLACE "escapes device names before they go into markup. With it, both names show as plain text." WITH "escapes device names in markup so both appear as plain text."
- REPLACE "I tested with QubesDB entries, not physical USB devices." WITH "I didn't test physical USB devices."

### Reader

1. The Qubes devices tray interprets device names as markup. This can leave ordinary device names blank or let a qube control how its device name appears in dom0.

2. Users opening the devices menu see blank rows and submenu headers for names containing `&`. A qube can also make its device name appear in large red letters, as demonstrated with “FAKE DOM0”.

3. QubesOS/qubes-desktop-linux-manager#366 escapes device names before inserting them into markup.

4. The widget passes device names directly to `set_markup()`. Escaping them preserves the widget’s formatting while displaying the names literally.

5. I’d check that the fix covers both menu rows and submenu headers, preserves intentional formatting, and displays ordinary USB device names correctly without double escaping. I’d also check which name in `usb.ids` supplies the `&`, since it isn’t visible in the reproduction command.

6. “Written with AI assistance: an AI agent ran the test, checked the screenshot and wrote this text, and no person checked them by hand.”

7. There’s no “Testing and verification” section. I’d open “qvm-device output and widget log” to confirm the resolved Mouse name and the markup error, then follow the proof link for the results after the fix.
