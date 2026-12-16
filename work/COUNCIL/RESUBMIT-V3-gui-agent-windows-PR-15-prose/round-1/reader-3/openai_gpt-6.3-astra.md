1. The Windows GUI agent can send screen grants for the wrong resolution after a user changes the resolution inside Windows. The fix takes the active dimensions from the screen capture so the framebuffer, grants and full-screen window agree.

2. Users running Windows qubes in seamless mode see blank windows in dom0 after changing the guest resolution. The agent reads past the grant list when the resolution shrinks and sends too few grants when it grows.

3. The agent sets the active dimensions when capture starts. `SetVideoMode` still saves the requested mode for the next start. Seamless mode requests the host resolution again after an in-guest change, and the agent uses the protocol’s `NUM_PAGES` macro.

4. Every resolution change restarts capture, but only changes initiated by the agent update the old globals. Capture start is the common point where the actual framebuffer dimensions are known.

5. I’d check both shrinking and growing the desktop, including whether seamless mode returns to the host resolution without repeatedly restarting capture. I’d also check that full-screen mode and saved resolution settings still work after a restart.

6. “The local page-count macros are replaced by NUM_PAGES from qubes-gui-protocol.h.”

7. Yes. I’d want to see both directions tested on a Windows qube and confirm that the windows remain usable after the resolution changes. There’s no “Testing and verification” section in the rendered commit message.
