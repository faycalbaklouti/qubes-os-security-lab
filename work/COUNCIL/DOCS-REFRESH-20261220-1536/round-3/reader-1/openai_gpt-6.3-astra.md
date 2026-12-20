1. This updates the audit tracker for 20 December 2026. The RemoteVM routing fix has received a review, Kicksecure has fixed the sdwdate issue but hasn't released it, and the revised restore PR still leaves the paranoid restore concern unresolved.

2. When several RemoteVMs share a relay, a call can reach a different RemoteVM than the one the user or policy approved. The receiving system's policy still applies. The consequences of the sdwdate and paranoid restore findings are not stated in the new entries.

3. It records the review of qubes-core-qrexec#263 across the README, advisory, index, workaround and upstream status page. It moves that finding from “No reaction yet” to “Fix under review” and updates the counts. It adds the other two developments to the README.

4. A maintainer requested changes to the RemoteVM fix, so “No reaction yet” is no longer accurate. The reason for recording the other two developments only in the README is not stated.

5. I'd check the linked review, the sdwdate commit and release status, and Zrubi's comment. Does the sdwdate fix warrant a corresponding change in the upstream status table, or does that table exclude this finding? The revised counts still add up to 104.

6. I would have skimmed these sentences:

   - “GitHub was checked again at 20:30 UTC, on 19 December at 02:52, 09:13, 15:30 and 21:37 UTC, and on 20 December at 09:53 and 15:53 UTC.”
   - “The fixed findings follow at the end.”
   - “GPT 6.3 Astra reviewed the 20 December fix state.”
   - “On the changed line, he asked: ‘`self.target` as in the non-remote case?’” I had already read the same question in the advisory.

7. No. There is no “Testing and verification” section in the supplied text. For a documentation-only status update, I'd check the linked upstream records and the table counts rather than reopen the original test results.
