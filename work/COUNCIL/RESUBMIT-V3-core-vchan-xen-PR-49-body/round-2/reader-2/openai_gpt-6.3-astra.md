1. This changes when vchan opens libxenctrl outside dom0. The title classifies it as a low-priority bug fix.

2. Not stated. The title identifies the affected environment but gives no failure or user-visible symptom.

3. It defers opening libxenctrl outside dom0. Until when is not stated.

4. Not stated.

5. What fails when libxenctrl opens early? Which operation first needs it? Does that operation still report failures correctly, and does initialization in dom0 stay unchanged?

6. None. I read the entire title.

7. Yes. I'd want to see the original failure outside dom0 and a successful connection after the change. No testing section is visible here.
