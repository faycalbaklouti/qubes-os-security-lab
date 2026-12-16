1. Changing the resolution inside a Windows qube in seamless mode leaves the GUI agent announcing dimensions that no longer match its framebuffer. The fix makes capture startup responsible for the active dimensions and asks Windows to return to the host resolution.

2. Users who change the resolution inside Windows see their seamless windows go blank in dom0. Shrinking the desktop makes the agent read past the grant list; enlarging it makes the agent send too few grants. Resizing from dom0 works.

3. Capture startup sets the active dimensions, and the screen window announcement and grant count use those dimensions. The agent also detects resolution changes inside Windows, requests the host size again in seamless mode and uses the protocol's `NUM_PAGES` macro.

4. Capture startup knows the actual framebuffer dimensions regardless of who initiated the mode change. Using that single source keeps the announced dimensions and grant list consistent.

5. I'd check both shrinking and enlarging the desktop, whether restoring the host resolution can trigger repeated mode changes, and whether resizing from dom0 and full-screen mode still work. I'd also check what happens if Windows rejects the requested host resolution.

6. I skimmed these sentences:
   - “The dom0 GUI daemon logs `xcb_shm_attach_fd failed for window ...` and `ErrorHandler: BadAccess (attempt to access private resource denied)`.”
   - “The mode switch still saves the mode to the registry.”
   - “`NUM_PAGES` from qubes-gui-protocol.h replaces the local page-count macros.”
   - “Written with AI assistance: AI models found the bug, wrote the patch, the commit message and this text, and ran the build and the live test on bare-metal Qubes OS 4.3.2, with no step checked by hand.”

7. Yes. The visible trace summaries mention only 800x600. I'd want to see whether both directions were tested, whether the windows actually displayed correctly afterward, and whether normal resizing still worked.
