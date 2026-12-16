1. This fixes two bugs in the dom0 audio daemon. A qube can crash the daemon by sending playback commands during shutdown, or make it consume increasing amounts of memory by repeatedly requesting playback.

2. A qube that closes its playback channel can still send commands over its record channel. A CORK or UNCORK then makes libpulse abort the daemon. Separately, every successful cork operation leaks memory in dom0. The effect on other qubes is not stated.

3. The daemon remembers the requested playback state without calling libpulse when the playback stream is absent. All six callers use a shared helper that releases the operation when the call succeeds and handles a NULL return.

4. Saving the requested state matches how the daemon handles playback before connection. The record stream already has a similar check. Releasing the operation immediately follows the existing drain code.

5. I’d check that the saved state takes effect when playback connects, that releasing the operation immediately preserves normal playback and recording, and that memory use stabilizes under repeated commands. Does the remaining per-command logging cause significant resource use?

6. I would have skimmed these two sentences:

   > Commit c6ce403 added a similar check for the record stream.

   > Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 on real hardware, with nothing checked by hand.

7. Yes. I’d want to see the crash reproduced before the fix, memory measurements before and after, and confirmation that normal playback and recording still work.
