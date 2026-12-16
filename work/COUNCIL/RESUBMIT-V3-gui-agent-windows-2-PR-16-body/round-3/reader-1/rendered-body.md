The Windows GUI agent reads past its 256-entry keymap tables when the GUI daemon sends a keypress with a keycode above 255. With a large keycode the agent crashes, and the GUI watchdog service restarts it about a second later. The stock GUI daemon never sends these because X11 keycodes stop at 255. This is defense in depth, not a security fix.

The keypress handler passes the message's 32-bit keycode to key synthesis, which indexes the scancode and name tables without checking it.

On reading the message, the agent now warns and ignores keycodes above 255 before syncing CapsLock, synthesizing the key or checking Ctrl+Shift+Del. An invalid message has no other effect in the qube.

[collapsed: Testing and verification]

[collapsed: Stock agent: crash and restart]

[collapsed: Master built the same way: crash at the same code offset]

[collapsed: This branch: warning on press and release, no new agent log]

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the builds and the live test on bare-metal Qubes OS 4.3.2, with no step checked by hand.
