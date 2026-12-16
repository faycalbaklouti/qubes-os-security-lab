1. Split SSH should read `.ssh-add-option` whenever the file exists. The title marks this as a medium-priority security fix.

2. Not stated. I can't tell when the file is currently ignored or who is affected.

3. It reads `.ssh-add-option` whenever the file exists.

4. Not stated.

5. Under what conditions does Split SSH currently ignore the file? Which security restriction does that bypass, and what happens if the file exists but cannot be read?

6. None.

7. Yes. I'd want to see the affected configuration, the behavior before and after the fix, and confirmation that setups without the file still work. No testing section is visible in the supplied text.
