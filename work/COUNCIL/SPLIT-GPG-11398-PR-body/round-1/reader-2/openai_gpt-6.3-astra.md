1. This PR proposes blocking the `--trusted-key` option in Split GPG. It labels the change as a low-priority security fix.

2. Not stated.

3. It disallows `--trusted-key`.

4. Not stated.

5. What can a client qube do with this option today? Which security boundary does that cross? Would blocking it break legitimate workflows?

6. None.

7. Yes. I'd want to see the security impact demonstrated and confirm that ordinary GPG operations still work. No testing section is visible in the supplied text.
