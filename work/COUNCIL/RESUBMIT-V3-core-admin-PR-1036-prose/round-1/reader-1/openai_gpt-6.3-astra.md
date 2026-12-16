1. Temporary firewall rules can keep allowing traffic after their expiry time if the system suspends while they're active. The change makes dom0 refresh those rules on resume, though traffic can still pass until the firewall qube applies the update.

2. A user who grants a qube temporary network access and suspends before the grant expires can find that the qube still has access after the deadline. Software in that qube can use it even though `qvm-firewall list` shows the rule as expired.

3. `internal.SuspendPost` saves the firewall configuration of every qube with a temporary rule before starting any resume tasks. This removes expired rules, updates QubesDB for running qubes and reschedules expiry for rules that are still valid.

4. The existing timer stops during suspend. Calling `Firewall.save()` on resume reuses the code that already handles expiry and publishes the updated rules.

5. I'd check whether a rule that expires *after* resume still expires at its original deadline, whether a failed save can prevent other qubes from resuming, and what accounts for the 29.1 seconds of continued access. I'd also clarify whether “whichever is shorter” describes the excess access beyond the deadline or the rule's total lifetime after resume.

6. I skimmed these sentences:

   > On Qubes OS 4.3.2 with the signed `qubes-core-dom0` 4.3.53-1 I showed that the rule stayed in the firewall qube's QubesDB 157.8 s after the wake-up, and that 655 UDP packets and 132 TCP SYNs that only this rule allowed reached the qube upstream of the firewall qube after the rule's end.

   > With this change the rule left QubesDB 1.1 s after the wake-up.

   > Reusing `Firewall.save()` adds no expiry logic.

7. Yes. I'd want to see how the test distinguished removal from QubesDB at 1.1 seconds from actual enforcement at 29.1 seconds, and whether it covered rules that should remain valid after resume.
