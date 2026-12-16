1. The Windows GUI agent can send dom0 screen dimensions and a grant count that no longer match the captured framebuffer. The fix takes the dimensions from the capture itself, regardless of what triggered the resolution change.

2. Users who change the resolution inside Windows while running in seamless mode see their qube’s windows go blank in dom0. Shrinking the desktop makes the agent read past the grant list; enlarging it makes the agent send too few grants.

3. The agent sets the active dimensions when capture starts and uses them for both the screen grants and the full-screen window. `SetVideoMode` still saves the requested mode for the next start. Seamless mode now requests the host resolution again after an in-guest change. The agent also uses the protocol’s `NUM_PAGES` macro.

4. Capture restarts for either kind of resolution change, whereas `SetVideoMode` only knows about changes the agent initiates. Capture therefore has the dimensions that match the actual framebuffer and grant list.

5. I’d check both shrinking and enlarging the desktop from inside Windows, whether seamless mode returns to the host resolution without repeatedly switching modes, and whether agent-initiated changes and saved settings still work after a restart.

6. “Replace the local page-count macros with NUM_PAGES from qubes-gui-protocol.h.”

7. Yes, if available in the PR. I’d want to see both directions of resolution change tested on a Windows qube and confirm that the windows remain visible when the agent restores the host resolution. No testing section appears in this commit message.
