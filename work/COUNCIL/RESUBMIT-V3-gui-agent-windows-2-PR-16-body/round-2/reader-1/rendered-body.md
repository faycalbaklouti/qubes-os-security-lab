A keypress message from the GUI daemon with a keycode of 256 or more makes the Windows GUI agent read past its 256-entry keymap tables. With a large keycode the agent crashes, and the GUI watchdog service restarts it about a second later. The stock GUI daemon never sends such keycodes because X11 keycodes stop at 255. So this is defense in depth, not a security fix.

The keypress handler passes the message's 32-bit keycode to key synthesis, which indexes the scancode and name tables without checking it.

The agent now warns and ignores keycodes of 256 or more as soon as it reads the message. This happens before CapsLock sync, key synthesis and the Ctrl+Shift+Del check, so invalid messages change nothing in the qube. 

[collapsed: Testing and verification]

[collapsed: Agent log lines]

Written with AI assistance: AI models found the bug, wrote the patch, the commit message and this text, and ran the builds and the live test on bare-metal Qubes OS 4.3.2, with no step checked by hand.
