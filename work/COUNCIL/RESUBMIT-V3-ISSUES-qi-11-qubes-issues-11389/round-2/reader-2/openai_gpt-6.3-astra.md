1. `qubesctl` fails to render the Salt pillar for `sys-gui`. The failure occurs when the dom0 user's password is locked.

2. Users with a locked dom0 password can't render the `sys-gui` pillar with `qubesctl`.

3. Not stated.

4. Not stated.

5. Why does pillar rendering depend on the password state? Does the proposed fix work with both locked and unlocked passwords?

6. None. I read the whole title.

7. Yes, if available. I'd want to see the failure reproduced with a locked password and successful rendering in both cases after the fix.
