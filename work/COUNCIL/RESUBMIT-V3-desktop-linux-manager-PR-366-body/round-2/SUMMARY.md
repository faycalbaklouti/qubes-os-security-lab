# Council RESUBMIT-V3-desktop-linux-manager-PR-366-body, round 2 (prose, QubesOS/qubes-desktop-linux-manager), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-desktop-linux-manager-PR-366-body/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The devices tray menu in dom0 treats names set by a device provider such as sys-usb as Pango markup. The providing qube can thus make dom0 display" WITH "The devices tray menu in dom0 treats device names as Pango markup. A provider qube such as sys-usb can make dom0 display"
- REPLACE "For example, usb.ids names 046a:002a" WITH "The usb.ids name for 046a:002a is"
- REPLACE "where it enters the markup: the device row, the submenu header, the "This device is a child of ..." line and the "Detach from ... with ..." row." WITH "in the device row, submenu header, parent line and detach row."
- REPLACE "I tested the change backported onto v4.3.26 in a Qubes OS 4.3.2 VM, because a package built from `main` doesn't install on 4.3." WITH "I tested a v4.3.26 backport in a Qubes OS 4.3.2 VM because the package built from `main` doesn't install on 4.3."
- REPLACE "Root in a throwaway qube wrote two USB devices into that qube's QubesDB." WITH "Root in a throwaway qube wrote two USB devices into its own QubesDB."
- REPLACE "dom0 rejects parent IDs containing markup before they reach the menu, so only the unit test covers the "child of" line, and the logs, screenshots and CI runs are at PROOF_URL" WITH "dom0 rejects parent IDs with markup before they reach the menu, so only the unit test covers the "child of" line. Logs, screenshots and CI runs: PROOF_URL"

### Reader

1. The devices tray menu interprets device names supplied by qubes as formatting instructions. That lets a provider qube control how its device appears in dom0 and can leave ordinary device names blank.

2. Users opening the devices menu can see misleading formatted text or blank labels. A real example is the CHERRY wireless mouse and keyboard, whose name contains an ampersand.

3. It escapes device data with `GLib.markup_escape_text()` in the device row, submenu header, parent line and detach row.

4. Escaping at display time preserves the menu's own formatting and keeps the original device names intact for sorting.

5. I'd check that all four locations display markup characters literally, that the bold detach text and NEW marker still work, and that sorting is unchanged.

6. I skimmed the disclosure: “Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, ran all tests and reviewed the code, with nothing checked by hand.”

7. Yes. I'd want to see before and after screenshots of the real menu, especially the CHERRY device and the deliberately formatted name, since nobody checked the result by hand.
