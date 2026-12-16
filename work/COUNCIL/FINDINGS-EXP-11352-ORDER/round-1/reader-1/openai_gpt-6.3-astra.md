1. The audit checked whether firewall rules hold while a firewall qube starts or shuts down. They held in the normal cases tested, but the audit found a separate leak when a qube reconnects to a net qube that still has less restrictive rules for its address. It also documents a startup failure that produces a misleading error.

2. Users who tighten firewall rules while a qube is halted or connected elsewhere, or whose new qube inherits an old address, can have traffic pass that their current rules prohibit. The exposure lasts until the firewall loads the new rules. Separately, users starting a qube while its net qube shuts down can get an empty-response error from qubesd.

3. This change adds an advisory, an audit report and evidence for the startup failure. It documents a workaround and links to a separate qubesd patch that replaces old rules with a drop-all policy when a qube leaves, unless another running qube shares its address. The patch stopped four tested cases but left a fifth unresolved.

4. Replacing the old rules when the qube leaves gives the firewall a chance to block traffic before the address is reused. Keeping the rules for an address still in use avoids disconnecting another qube. Why the fix stops at qubesd rather than addressing the remaining firewall-service race is not stated.

5. I'd check three things before merging:

   - Does the opening recommendation to use the workaround until a release contains the fix account for the case where 242 blocked packets still passed with the fix installed?
   - Does “IPv6 traffic” under “Not covered” refer only to the startup and shutdown audit? The advisory reports an IPv6 traffic test.
   - Can a reader run the startup-failure test from the published files? The script expects `EV` and `LOGDIR` to be set, but the instructions don't say how.

6. I would have skimmed these sentences:

   - “The precondition is a running net qube that holds older rules for the address.”
   - “The window lasts seconds.”
   - “It needs older, less strict rules for the same address in a running net qube, and a slow rule load.”
   - “Pull request QubesOS/qubes-core-admin#1042, opened on 15 December 2026 and open on that day.”
   - “A bot closed QubesOS/qubes-issues#6733 as not planned on 5 August 2023, after Qubes OS 4.0 reached end of life.”
   - “Since 14 December 2026 this audit sends upstream only verified security issues.”
   - “Where the two passes disagree, the independent verification pass takes precedence.”
   - “No fuzzing was done.”
   - “The table comes from events.log.”
   - “The test machine is shared, so the test qubes had unique names there.”
   - “The driver saved each `qvm-start` output separately and in events.log.”

7. There is no collapsed “Testing and verification” section in the supplied text. I would open one if available, primarily to check why the fifth case still leaks with the fix and whether the workaround covers it.
