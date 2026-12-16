1. The Windows GUI agent can crash if the GUI daemon sends a keycode outside the keymap’s bounds. The patch rejects those messages before processing them. The stock daemon never sends such keycodes, so this is a defensive fix.

2. Users of Windows qubes with a GUI daemon that sends invalid keycodes can experience an agent crash. The watchdog restarts the agent about a second later. Users of the stock daemon are unaffected.

3. `HandleKeypress()` logs a warning and ignores keycodes of 256 or more before synchronizing CapsLock, synthesizing input or checking for Ctrl+Shift+Del.

4. Both keymap tables have 256 entries. Checking the keycode once at the start of the handler protects both lookups and prevents an invalid message from changing keyboard state.

5. I’d check that 255 still works, that 256 and larger values are rejected, and that normal typing, CapsLock synchronization and Ctrl+Shift+Del still work.

6. “The keypress handler passes the message's 32-bit keycode to key synthesis, which indexes the scancode and name tables without checking it.”

   “Written with AI assistance: AI models found the bug, wrote the patch, the commit message and this text, and ran the builds and the live test on bare-metal Qubes OS 4.3.2, with no step checked by hand.”

7. Yes. Since the stock daemon can’t trigger the crash, I’d want to see how the test supplied an invalid keycode and whether it exercised the actual Windows agent before and after the fix.
