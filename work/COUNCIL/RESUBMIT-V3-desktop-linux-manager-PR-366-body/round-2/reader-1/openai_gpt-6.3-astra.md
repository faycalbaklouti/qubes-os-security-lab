1. The devices tray menu interprets device names supplied by qubes as formatting instructions. That lets a provider qube control how its device appears in dom0 and can leave ordinary device names blank.

2. Users opening the devices menu can see misleading formatted text or blank labels. A real example is the CHERRY wireless mouse and keyboard, whose name contains an ampersand.

3. It escapes device data with `GLib.markup_escape_text()` in the device row, submenu header, parent line and detach row.

4. Escaping at display time preserves the menu's own formatting and keeps the original device names intact for sorting.

5. I'd check that all four locations display markup characters literally, that the bold detach text and NEW marker still work, and that sorting is unchanged.

6. I skimmed the disclosure: “Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, ran all tests and reviewed the code, with nothing checked by hand.”

7. Yes. I'd want to see before and after screenshots of the real menu, especially the CHERRY device and the deliberately formatted name, since nobody checked the result by hand.
