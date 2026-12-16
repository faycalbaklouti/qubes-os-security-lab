1. Changing the display resolution inside a Windows qube can leave its windows blank in seamless mode. The agent now gets the screen dimensions and framebuffer grants from the same capture and requests the host resolution again.

2. Users who change the resolution inside Windows lose the contents of their seamless windows in dom0. Shrinking the desktop also makes the agent read past the new grant list. Resizing from dom0 is unaffected.

3. The agent updates the active screen size when capture starts, uses that size for the full-screen window and grant announcement, and reapplies the host resolution in seamless mode after an in-guest change.

4. The capture already supplies the dimensions and grants for the new framebuffer. Taking both from that capture avoids stale dimensions and a separate Windows query that could return a different size.

5. I’d check both shrinking and enlarging the desktop, whether requesting the host resolution can trigger a resize loop, and whether ordinary dom0 resizes and full-screen mode still work. Does the fix also work if Windows refuses the requested host resolution?

6. “The GUI daemon logs `xcb_shm_attach_fd failed` and `BadAccess`.”

   “Written with AI assistance: AI models found the bug, wrote the patch and this text, and built and ran the live test on bare-metal Qubes OS 4.3.2; no step was checked by hand.”

7. Yes. I’d want to see that the windows actually display and update correctly after both kinds of resolution change. The absence of new GUI daemon errors alone wouldn’t establish that.
