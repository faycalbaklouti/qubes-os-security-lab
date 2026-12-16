In seamless mode, changing the resolution inside Windows makes the qube's windows go blank in dom0. The dom0 GUI daemon logs `xcb_shm_attach_fd failed for window ...` and `ErrorHandler: BadAccess (attempt to access private resource denied)`. A resize started from dom0 is not affected.

A mode change restarts capture with a framebuffer sized for the new desktop. Only the agent's own mode switch updates the two globals used to announce the size and grant count to the GUI daemon. After an in-guest change, both still describe the old desktop. When the desktop shrinks, the agent reads past the new grant list. When it grows, the agent sends too few grants.

Only capture startup now sets the active screen size. The agent announces the capture's size with its grants. The full-screen window announcement uses the same size instead of asking Windows again. The mode switch still saves the selected mode to the registry. The screen window, grant list and announced size must describe the same framebuffer. `NUM_PAGES` from qubes-gui-protocol.h replaces the local page-count macros.

Seamless mode's existing rule to match the host size now also applies after an in-guest resolution change: the agent sees the new size and requests the host size again. 

[collapsed: Testing and verification]

[collapsed: Before: dom0 GUI daemon log right after the change to 800x600 (stock)]

[collapsed: After: gui-agent log after the same change (this branch; dom0 GUI daemon log has no new lines)]

Written with AI assistance: AI models found the bug, wrote the patch, the commit message and this text, and ran the build and the live test on bare-metal Qubes OS 4.3.2; the proof page lists the model for each step, and nothing was checked by hand.
