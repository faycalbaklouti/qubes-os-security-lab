1. A compromised stubdomain can retain access to a memory page after it's freed. If that page is reused by another qube, the stubdomain can access memory belonging to that qube.

2. Other qubes lose memory isolation from the compromised stubdomain.

3. Not stated.

4. Not stated.

5. Has access to another qube's memory been demonstrated on a supported Qubes release? Which configurations are affected, and does the fix prevent access after the page is freed?

6. None.

7. Yes, if available. I'd want to see evidence of cross-qube memory access, not just a mapping that survives the page being freed.
