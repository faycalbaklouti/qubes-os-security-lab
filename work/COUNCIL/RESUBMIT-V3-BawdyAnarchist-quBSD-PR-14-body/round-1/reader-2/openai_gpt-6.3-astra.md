1. This PR changes how `xephyr-xclip` tracks Ctrl and Shift. The title classifies it as a low-priority security fix.

2. Not stated.

3. It resets the tracked Ctrl and Shift state when the keys are released.

4. Not stated.

5. When does the modifier state get stuck? What security boundary does that affect? I'd check that releasing one modifier while holding the other still works and that normal clipboard shortcuts behave as before.

6. None.

7. Yes. I'd want to see the original failure, the demonstrated security impact and the same sequence after the fix.
