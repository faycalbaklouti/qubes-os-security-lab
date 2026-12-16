In seamless mode, changing the resolution inside Windows makes the qube's windows go blank in dom0. The GUI daemon logs `xcb_shm_attach_fd failed` and `BadAccess`. Resizes from dom0 are unaffected.

A mode change restarts screen capture with a framebuffer and grant list sized for the new desktop. Only `SetVideoMode()` updates the dimensions used for the announced size and grant count, so both remain stale after an in-guest change. Shrinking the desktop makes the agent read past the new grant list; enlarging it makes the agent send too few grants.

The agent now sets the active screen size only when capture starts, taking the size and grants it announces from that capture. The full-screen window uses that size instead of querying Windows again, so the window, announced size and grants describe the same framebuffer.  

In seamless mode the agent now detects in-guest changes and reapplies the existing rule to request the host size. 

[collapsed: Testing and verification]

[collapsed: Before: stock QWT 4.3.0-1, dom0 GUI daemon log]

[collapsed: After: this branch, gui-agent log (no new lines in the dom0 GUI daemon log)]

Written with AI assistance: AI models found the bug, wrote the patch and this text, and built and ran the live test on bare-metal Qubes OS 4.3.2; no step was checked by hand.
