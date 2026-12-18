1. This updates the audit’s upstream status page. The Xen grant-table finding has now been reported privately, and the firewall fix has been revised to address a problem raised on a related draft.

2. An x86 PV guest can crash Xen, causing a denial of service for Qubes OS users. Separately, a qube can briefly inherit another qube’s firewall rules when it reuses its address. An error updating one qube can also prevent other qubes from receiving a change to the default net qube.

3. It moves the Xen finding from “Not reported yet” to “No reaction yet,” updates the counts and timestamp, and records the 18 December firewall revision.

4. The Xen report was sent and hasn’t received a reply. The firewall revision addresses ben-grande’s concern that one qube’s failure could interrupt updates to the others.

5. I’d check the outgoing Xen report and subsequent replies, then confirm whether the firewall revision landed on #1042 or #1044. The paragraph names both without saying which was revised. I’d also check that “No review of the fix yet” still applies.

6. I would have skimmed these sentences:
   - “This page lists the confirmed security findings of this audit that are not fixed upstream yet, highest priority first, with what each project has done about them.”
   - “The fixed findings follow at the end.”
   - “Findings mailed as security reports on 10 to 12 December, before the tags existed, and the reports of 16 December that the Xen security team classifies itself are listed as not rated.”
   - “The Qubes Forum guides are not rated either, because they get courtesy notes instead of tagged reports.”

7. No. There’s no “Testing and verification” section in the supplied text. For this status update, I’d check the correspondence and linked pull requests directly.
