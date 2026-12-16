In seamless mode, changing the resolution inside Windows makes the qube's windows go blank in dom0. The dom0 GUI daemon logs `xcb_shm_attach_fd failed for window ...` and `ErrorHandler: BadAccess (attempt to access private resource denied)`. Resizes from dom0 are unaffected.

A mode change restarts capture with a framebuffer sized for the new desktop. Only the agent's own mode switch updates the two globals that determine the announced size and grant count. An in-guest change leaves both stale. On shrink, the agent reads past the new grant list. On growth, it sends too few grants.

Only capture startup now sets the active screen size, which the agent announces with the capture's grants. The full-screen window announcement reuses that size without querying Windows again. The mode switch still saves the mode to the registry. The screen window, grant list and announced size must describe the same framebuffer. `NUM_PAGES` from qubes-gui-protocol.h replaces the local page-count macros.

In seamless mode, the agent now detects in-guest resolution changes and requests the host size again.

[collapsed: Testing and verification]

[collapsed: Before: dom0 GUI daemon log right after the change to 800x600 (stock)]

[collapsed: After: gui-agent log (this branch, 800x600; no new dom0 GUI daemon entries)]

Written with AI assistance: AI models found the bug, wrote the patch, the commit message and this text, and ran the build and the live test on bare-metal Qubes OS 4.3.2, with no step checked by hand.
