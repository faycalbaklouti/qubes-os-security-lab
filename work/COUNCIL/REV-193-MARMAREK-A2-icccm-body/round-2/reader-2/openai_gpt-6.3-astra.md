1. This concerns how the GUI daemon handles the X11 override-redirect flag on managed windows. The title classifies it as a high-priority security fix.

2. Not stated.

3. It preserves the override-redirect flag on managed windows.

4. Not stated.

5. When is the flag currently lost? What can an untrusted qube do as a result, and why does that warrant `[sec:high]`? Does preserving the flag interfere with normal window management?

6. None. Only the title was visible.

7. Yes. I'd want to see the security impact demonstrated before the fix and normal window management working afterward. No “Testing and verification” section was visible.
