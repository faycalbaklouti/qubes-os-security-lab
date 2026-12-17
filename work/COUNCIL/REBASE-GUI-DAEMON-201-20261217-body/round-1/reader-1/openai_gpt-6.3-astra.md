1. This fixes two ways a qube's popup can appear above the lock screen. The GUI daemon doesn't recognize the default Qubes 4.3 locker, and it can raise a remapped popup above a locker it does recognize.

2. Qubes OS 4.3 users can see menus and other qube popups over the locked desktop. The text doesn't claim that anyone can unlock the screen or interact with those windows.

3. It adds `xfce4-screensaver` to the default screensaver list and updates `--help`. It searches the entire window stack for a locker and positions the popup before mapping it.

4. Unmapping preserves the stacking order, so stopping at the popup can miss a locker above it. Restacking before mapping also prevents a new popup from briefly appearing above the locker while the daemon queries the stack.

5. I'd check that both new and remapped popups stay below an active locker, that ordinary menus still appear on top when unlocked, and that `xscreensaver` still works. I'd also check how the default list change fits with #194.

6. I would have skimmed these sentences:

   > A user reported notifications above the lock screen in QubesOS/qubes-issues#10465.

   > #194 (still open) adds `kscreenlocker_greet` to the same default list.

   > Written with AI assistance: AI agents wrote the patch and this text and ran the tests, with nothing checked by hand (patch and rebase by Claude Opus 5.5 and reviewed by GPT 6.3 Astra, text by Claude Opus 5.5 and cut by GPT 6.3 Astra).

7. Yes. I'd want to know how the tests distinguish a popup that never appears above the locker from one that appears briefly and then moves below it. A final stacking sample alone wouldn't establish that.
