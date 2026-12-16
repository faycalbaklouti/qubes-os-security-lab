1. This is about DNS connection tracking when a qube switches DNS servers. The change clears existing DNS connection tracking entries on that switch.

2. Not stated.

3. It deletes DNS conntrack entries when the DNS servers change.

4. Not stated.

5. What user-visible failure do stale entries cause? Which entries get deleted, and could that disrupt DNS traffic for other qubes? I'd check that queries reach the new servers after the switch.

6. None. Only the title was visible.

7. Yes. I'd want to see the failure before the change and successful DNS resolution afterward. No “Testing and verification” section was visible.
