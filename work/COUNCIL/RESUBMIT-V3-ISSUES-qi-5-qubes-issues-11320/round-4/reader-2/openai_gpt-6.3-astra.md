1. A net qube forwards unsolicited packets arriving from its uplink to interfaces other than `vif` interfaces. The title identifies a forwarding bug but doesn't say which network configurations expose it.

2. Unsolicited inbound packets reach non-`vif` interfaces. Who is affected: not stated.

3. Not stated.

4. Not stated.

5. Which non-`vif` interfaces are affected in practice? What traffic should be blocked, and how would the fix preserve legitimate forwarding and replies to established connections?

6. None. I read the whole title.

7. Yes. I'd want to see the network configuration and packet traces showing where unsolicited traffic goes before and after the fix. No testing section is visible in the supplied text.
