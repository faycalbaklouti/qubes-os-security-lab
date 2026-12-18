1. This documents six audits of how untrusted qubes interact with trusted Qubes OS components. It reports one new low-priority security finding, several functional bugs, and a change in what qubes can learn about other qubes shutting down on 4.4 development builds.

2. Users who configure a GUI domain with limited permissions still give it local write access. A compromised GUI domain can assign dom0's PCI devices to itself or the qubes it displays and change their settings. The tests demonstrated persistent assignment, not actual device use. Separately, on 4.4 development builds, ordinary users in a qube can observe other qubes' shutdown times and domain IDs.

3. It adds an advisory with an affected-system check and a workaround, an audit report covering 377 entry points, and a proof page comparing shutdown notifications on 4.3 and 4.4. It changes no shipped code or policy.

4. The advisory documents the confirmed permissions problem while maintainers decide which local rights a limited GUI domain should retain. The workaround restricts those rights but also prevents some legitimate operations. The shutdown notifications are documented separately because Xen deliberately enabled them and the observed disclosure was limited to lifecycle metadata.

5. Before merging, I'd check:
   - Whether the workaround commands work as printed and whether a real GUI session remains usable afterward. The advisory explicitly says neither was tested.
   - Whether the affected-system check distinguishes an omitted pillar key from `ro` clearly enough, given that the intended local rights for `ro` remain unsettled.
   - Why the audit says no 4.4 system was reachable for audio testing when another section reports live testing on a 4.4 development build.
   - Why the Window Menu plugin appears under “Checked and found clean” when the same paragraph identifies a markup bug in it.
   - Whether the linked proof pages, logs and scripts are present and support the stated results, particularly the distinction between policy decisions and completed operations.

6. I would have skimmed these sentences because they repeat information nearby or describe the review process rather than its results:

   - “In each area, a second pass tried to refute every claim.”
   - “Source and log review confirmed the stall.”
   - “A second run confirmed the result.”
   - “The plugin shares the code and fix.”
   - “The [proof page][p-l1] has the full runs.”
   - “KSM doesn't affect which domains receive watch events.”
   - “Counts come from completed assistant messages in the session transcripts.”

7. No section titled “Testing and verification” appears in the rendered text. I would open the linked proof for the GUI domain finding because the distinction between saving an assignment and actually using a device matters to the security claim. The shutdown notification proof already shows the relevant comparison and controls inline.
