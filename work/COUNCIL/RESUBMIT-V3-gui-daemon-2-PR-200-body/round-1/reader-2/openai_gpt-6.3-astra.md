1. This fixes two problems in the audio daemon's handling of cork commands. One can cause an abort, and the other is a resource leak.

2. Cork commands can trigger an abort and a leak. Who is affected and under what conditions are not stated.

3. Not stated beyond preventing the abort and leak.

4. Not stated.

5. What triggers each failure? What resource leaks? Does the fix preserve normal cork and uncork behavior, including repeated commands?

6. None. Only the title is visible.

7. Yes, to check that both failures were reproduced and that normal audio playback still works. No “Testing and verification” section is visible in the supplied text.
