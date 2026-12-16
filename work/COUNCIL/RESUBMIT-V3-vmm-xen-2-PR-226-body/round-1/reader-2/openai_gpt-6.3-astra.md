1. The Qubes patch for sequential domain IDs can leave the domctl lock held. This PR fixes that lock leak.

2. The domctl lock remains held. What triggers it, what stops working, and who is affected are not stated.

3. It fixes the lock leak in the sequential domid patch. The specific change is not stated.

4. Not stated.

5. Which exit path leaves the lock held? Does the fix release it exactly once on every path? Can the original failure be reproduced, and does normal domain creation still work?

6. None.

7. Yes. I’d want to see the failure before the fix and successful domain creation afterward. No “Testing and verification” section is visible in the supplied text.
