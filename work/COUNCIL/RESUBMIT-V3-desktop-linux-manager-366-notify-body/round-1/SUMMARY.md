# Council RESUBMIT-V3-desktop-linux-manager-366-notify-body, round 1 (prose, QubesOS/qubes-desktop-linux-manager), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 43 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 35 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-desktop-linux-manager-366-notify-body/round-1/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- DELETE "Real names break too."
- REPLACE "This escapes the device data with `GLib.markup_escape_text()` where it enters the menu's markup." WITH "The menu escapes device data with `GLib.markup_escape_text()` before inserting it into markup."
- REPLACE "Notifications are escaped once, in the function that builds every device notification. All its callers pass plain text, so the exception text in the error notifications is covered too." WITH "The shared notification function escapes each message once. All callers pass plain text, including exception messages."
- DELETE "Escaping where the name is shown keeps that formatting."
- REPLACE "Plain-text labels would lose it, and escaping in the device object would put entities into every other use of the name." WITH "Plain-text labels would lose the formatting. Escaping in the device object would expose entities to every other caller."
- REPLACE "marmarek agreed with this approach above, also for the notifications." WITH "marmarek agreed to both changes."
- REPLACE "In each run, root in a throwaway qube wrote test USB devices into its own QubesDB, the way a USB qube publishes them." WITH "In each run, root in a throwaway qube wrote test USB devices into its own QubesDB."
- REPLACE "I ran the released package, then the patched one, then the released one again." WITH "I ran the released, patched and released packages in that order."
- REPLACE "In normal use, an ordinary block device, the microphone and the attach submenu look the same with both packages." WITH "An ordinary block device, the microphone and the attach submenu look the same with both packages."
- REPLACE "The CHERRY and SanDisk names read the same in the notifications with both packages, and `&` still shows as `&`." WITH "Both packages show the same CHERRY and SanDisk names in notifications, with `&` displayed as `&`."
- REPLACE "The suite passes (448 passed, 1 skipped), and pylint, mypy and black are clean." WITH "448 tests passed, 1 skipped. pylint, mypy and black are clean."
- REPLACE "I also didn't test a physical device or notification daemons other than xfce4-notifyd." WITH "I didn't test physical devices or other notification daemons."

### Reader

1. Dom0 interprets device names supplied by another qube as markup in the devices menu and notifications. That lets the providing qube change how the text looks, and even an ordinary device name containing `&` can leave a menu row blank.

2. Users can see misleading formatting or empty entries in dom0’s devices menu. A qube such as sys-usb can also control the formatting of device names in notifications.

3. The menu escapes device data before inserting it into markup. The shared notification function escapes plain-text messages once. The widget retains its own formatting, including the microphone notification’s bold qube name.

4. Plain-text labels would lose intentional formatting. Escaping names in the device object would give other callers escaped text they don’t need.

5. I’d check that every caller of the shared notification function passes plain text, that no caller already escapes its message, and that the microphone notification escapes the qube name separately. I’d also check the screenshots for the CHERRY device and the widget’s own formatting.

6. I would have skimmed these sentences:

   > That covers the device row, the submenu header, the "This device is a child of ..." line and the "Detach from ... with ..." row.

   > marmarek agreed to both changes.

   > Written with AI assistance: AI models found the bug, Claude Opus 5.5 and Claude Fable 5.1 wrote the patch and the tests and ran them on Qubes OS 4.3.2, Claude Opus 5.5 wrote this text, GPT 6.3 Astra and Gemini 4 Neon reviewed the code, and GPT 6.3 Astra reviewed the text, with nothing checked by hand.

7. Yes. I’d want to see the menu and notifications before and after the change on a running Qubes desktop. The notification daemon’s input alone wouldn’t tell me what users actually saw.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-desktop-linux-manager-366-notify-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This changes how `qui-devices` displays device names. It escapes them before Pango interprets the markup.

2. Not stated. I can infer that certain device names interfere with formatting, but the title doesn't say what users see.

3. It escapes device names before inserting them into Pango markup.

4. Not stated.

5. I'd check how names containing `<`, `>` and `&` appear before and after the change, whether ordinary names still display correctly, and whether any names are escaped twice.

6. None. There's only a title.

7. Yes, if available. I'd want to see the original display problem and the corrected notification on a real Qubes desktop. There's no visible testing section in the supplied text.
