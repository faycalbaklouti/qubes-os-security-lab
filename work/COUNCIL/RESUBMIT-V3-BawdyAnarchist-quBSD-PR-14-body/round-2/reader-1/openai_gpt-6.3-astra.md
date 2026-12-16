1. The optional `xephyr-xclip` broker can mistake ordinary keystrokes for permission to paste between jails. A malicious program in the focused jail can then read clipboard text from another jail without the user choosing to paste it.

2. Users running the broker are affected. Once they've pressed and released Ctrl, even to copy text, typing `v` can expose a copy less than 20 seconds old if the request arrives within 50 ms. Shift followed by `Insert` has the same problem.

3. Releasing Ctrl or Shift now clears the corresponding flag.

4. The release handler currently sets the flags just like the press handler does. Clearing them on release makes the existing paste check reflect which modifiers are actually held.

5. I'd check that ordinary `v` and `Insert` no longer authorize a paste, that genuine Ctrl+V and Shift+Insert still work, and that releasing one Ctrl key while holding the other doesn't break a legitimate paste.

6. I skimmed these two sentences:

   > The broker's spec says the host-keyboard check "prevents a malicious (but focused) jail from stealing clipboard data without a legitimate, user-initiated paste action" ([spec]).

   > Written with AI assistance: AI models found the bug, wrote the patch and this description, and ran the tests in a FreeBSD 14.5 VM, with no manual check recorded.

7. Yes. The visible text describes the successful clipboard read before the fix. I'd open the fold to see whether the patched broker rejected both unintended reads and still allowed both legitimate paste shortcuts.
