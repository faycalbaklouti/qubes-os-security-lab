1. This is about keeping the stubdomain's virtual network interface in sync with NIC hotplug. The title marks it as a medium-priority security fix.

2. Not stated.

3. It adds the stubdomain's vif when a NIC is attached and removes it when the NIC is detached.

4. Not stated.

5. What security boundary is affected, under what conditions, and how was the impact demonstrated? I'd also check that repeated attach and detach operations leave the stubdomain's interfaces in the expected state.

6. None. Only the title was visible.

7. Yes. I'd want to see the security impact before the fix and the results after it. No “Testing and verification” section was visible in the supplied text.
