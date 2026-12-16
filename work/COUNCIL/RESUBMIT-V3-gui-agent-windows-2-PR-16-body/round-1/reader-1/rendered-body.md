A keypress message with a keycode of 256 or more makes the Windows GUI agent read past its 256-entry keymap tables. With a large keycode the agent crashes, and the GUI watchdog service restarts it about a second later. This requires a GUI daemon that sends such a keycode. The stock daemon doesn't: X11 keycodes stop at 255. This is defense in depth.

The keypress handler passes the message's 32-bit keycode to key synthesis, which indexes the scancode and name tables without checking it.

Immediately after reading the message, `HandleKeypress()` warns and ignores keycodes of 256 or more. The CapsLock sync, the key synthesis and the Ctrl+Shift+Del check don't run for that message, so it changes nothing in the qube. 

[collapsed: Testing and verification]

[collapsed: Decisive log lines]

Written with AI assistance: AI models found the bug, wrote the patch, the commit message and this text, and ran the builds and the live test on bare-metal Qubes OS 4.3.2, with no step checked by hand.
