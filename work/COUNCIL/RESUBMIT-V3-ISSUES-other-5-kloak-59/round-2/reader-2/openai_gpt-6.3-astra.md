1. This reports a bug in how kloak handles Wayland paths containing newlines. It writes more environment entries than intended.

2. A newline in a Wayland path causes kloak to write extra environment entries. Who is affected is not stated.

3. Not stated.

4. Not stated.

5. Which paths can contain newlines, who controls them, and what reads the resulting entries? I'd check that the fix handles those paths without breaking ordinary Wayland sessions.

6. None.

7. Yes. I'd want to see the extra entries reproduced and an ordinary Wayland session tested. No testing section is visible in the supplied text.
