1. The Mirage firewall skips a rule that blocks a destination by hostname if DNS resolution fails. The title flags this as a low-priority security issue.

2. Users relying on `drop dsthost=` rules lose that protection when the lookup fails. Whether the firewall then allows the traffic is not stated.

3. Not stated.

4. Not stated.

5. I'd ask which DNS failures trigger this, whether a later rule actually permits the blocked traffic, and how the proposed fix handles DNS recovery.

6. None. I read the whole title.

7. Yes. I'd want to see whether traffic actually gets through during a lookup failure and whether the fix restores the intended behavior. No such section is visible in the supplied text.
