1. A new firewall rule can block a port range or ICMP while existing connections continue to work. The report flags this as a security issue of medium priority.

2. Users who expect a new firewall rule to stop existing traffic can still have connections that the rule should block.

3. Not stated.

4. Not stated.

5. Does the rule block new connections immediately? Should it also terminate existing ones? I'd check both cases for port ranges and ICMP, and verify that unrelated connections survive the fix.

6. None. I read the entire title.

7. No “Testing and verification” section is visible. I'd open one to see whether traffic still passes after the rule takes effect.
