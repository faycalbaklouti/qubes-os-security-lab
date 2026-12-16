1. In seamless mode, changing the resolution inside Windows leaves the GUI agent reporting the old desktop size for a new framebuffer. The fix takes the dimensions and grant count from the same capture so dom0 can display the qube's windows again.

2. Windows qube users who change resolution inside Windows see their seamless windows go blank in dom0. Shrinking the desktop makes the agent read past the grant list; enlarging it makes the agent send too few grants. Resizing from dom0 is unaffected.

3. Capture startup becomes the only place that sets the active screen size. The agent uses that size for both the grants and the full-screen window announcement, uses the protocol's `NUM_PAGES` macro, and requests the host resolution again in seamless mode.

4. Capture startup runs regardless of who initiated the resolution change. Taking the dimensions from the capture keeps the window announcement and grant count consistent with the framebuffer they describe.

5. I'd check both shrinking and enlarging the desktop, confirm that restoring the host resolution doesn't cause repeated mode switches, and verify that resizing from dom0 and changing resolution outside seamless mode still work. I'd also check that the replacement page-count macro gives the right count for framebuffers that don't end on a page boundary.

6. I would have skimmed or skipped these sentences:

   > The dom0 GUI daemon logs `xcb_shm_attach_fd failed for window ...` and `ErrorHandler: BadAccess (attempt to access private resource denied)`.

   > The mode switch still saves the selected mode to the registry.

   > The screen window, grant list and announced size must describe the same framebuffer.

   > Written with AI assistance: AI models found the bug, wrote the patch, the commit message and this text, and ran the build and the live test on bare-metal Qubes OS 4.3.2; the proof page lists the model for each step, and nothing was checked by hand.

7. Yes. The visible trace summaries mention only the change to 800x600. I'd want to see whether the test covered enlargement too, and whether the windows actually remained visible and usable after the agent restored the host resolution.
