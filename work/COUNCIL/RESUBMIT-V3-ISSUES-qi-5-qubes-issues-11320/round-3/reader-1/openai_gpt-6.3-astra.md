1. A network qube forwards unsolicited packets arriving from its uplink to interfaces other than `vif` interfaces. The issue is classified as a medium-priority bug.

2. Unsolicited incoming traffic is forwarded to non-`vif` interfaces. Who is affected is not stated.

3. Not stated.

4. Not stated.

5. Which interfaces and configurations are affected? Can the packets reach a destination that should be isolated? Does the fix preserve legitimate forwarding and established connections?

6. None. I read the entire title.

7. Yes. I’d want to see which interfaces received the packets before and after the fix, and whether legitimate traffic still passes. No testing section is visible in the supplied text.
