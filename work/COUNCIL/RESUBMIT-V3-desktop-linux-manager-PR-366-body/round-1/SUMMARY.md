# Council RESUBMIT-V3-desktop-linux-manager-PR-366-body, round 1 (prose, QubesOS/qubes-desktop-linux-manager), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 40 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 26 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-desktop-linux-manager-PR-366-body/round-1/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A qube that provides a device, such as sys-usb, sets its name, and the devices tray menu in dom0 reads that name as Pango markup." WITH "The devices tray menu in dom0 treats names set by a device provider such as sys-usb as Pango markup."
- REPLACE "That lets the qube change how dom0's menu looks, for example by showing" WITH "The qube can thus make dom0 display"
- REPLACE "That happens with a real device: usb.ids names" WITH "For example, usb.ids names"
- REPLACE "at the point where it enters the markup. That covers the device row," WITH "where it enters the markup: the device row,"
- REPLACE "The widget's own markup stays, including the bold detach text and the NEW marker. I escaped at each use because plain-text labels would lose that formatting, and escaping in the device object would also change the name used for sorting." WITH "Plain-text labels would lose the bold detach text and the NEW marker. Escaping in the device object would change the name used for sorting."
- REPLACE "I tested on Qubes OS 4.3.2 in a virtual machine, with the change backported to v4.3.26 because a package built from `main` doesn't install on 4.3." WITH "I tested a v4.3.26 backport in a Qubes OS 4.3.2 VM because the package built from `main` doesn't install on 4.3."
- DELETE ", which is where a USB qube publishes its devices"
- REPLACE "With the released package, the CHERRY row and header were empty and the markup name showed" WITH "The released package left the CHERRY row and header empty and displayed"
- REPLACE "With the patched package, both names showed as text followed by the NEW marker, and an ordinary block device, a microphone and the attach submenu looked the same as before." WITH "The patched package showed both names as text followed by the NEW marker. An ordinary block device, a microphone and the attach submenu looked unchanged."
- REPLACE "The "child of" line isn't reachable live, because dom0 rejects such a parent id before it reaches the menu; the new unit test covers it and fails without the fix, the suite, pylint, mypy and black pass on both commits, and the logs and screenshots are at PROOF_URL" WITH "dom0 rejects parent IDs containing markup before they reach the menu, so only the new unit test covers the "child of" line. It fails without the fix. The suite, pylint, mypy and black pass on both commits. Logs and screenshots: PROOF_URL"

### Reader

1. The devices tray lets a device provider control how device names appear in dom0. The fix treats those names as literal text while preserving the menu’s own formatting.

2. Anyone using the devices tray can see blank labels for ordinary device names containing `&`. A malicious provider such as sys-usb can also display misleading text in large red letters in dom0.

3. It escapes device data with `GLib.markup_escape_text()` when building the device row, submenu header, parent-device line and detach row.

4. Escaping at the point of display preserves the bold detach text and NEW marker without changing the names used for sorting.

5. I’d check that all four places display markup literally, that names containing `&` appear correctly, and that ordinary attachment, detachment, sorting and formatting still work. I’d also check for double escaping.

6. “Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, ran all tests and reviewed the code, with nothing checked by hand.”

7. Yes. I’d want to see before and after screenshots from a running Qubes desktop, particularly for the blank labels and the provider-controlled formatting.
