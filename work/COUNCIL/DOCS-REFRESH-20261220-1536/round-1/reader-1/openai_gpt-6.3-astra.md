1. **What is this about?**  
   This updates the audit’s upstream status for 20 December 2026. The RemoteVM routing fix has received a change request, Kicksecure has fixed the sdwdate bug but hasn’t released it, and the paranoid restore concern remains unresolved.

2. **What goes wrong today, and for whom?**  
   When several RemoteVMs share a relay qube, a call can reach a different RemoteVM than the user approved or the policy specified. The receiving system’s policy still applies. The effects of the sdwdate and paranoid restore bugs are not stated in the new entries.

3. **What does the change do?**  
   It moves qubes-core-qrexec#263 from “No reaction yet” to “Fix under review” and updates the corresponding counts, advisory, index and workaround. It records the other two upstream developments in the README. No software changes.

4. **Why this approach?**  
   The maintainer’s review meets the tracker’s definition of a fix under review. The separate release status makes clear that users cannot install the sdwdate fix yet.

5. **What would you check or ask before merging?**  
   I’d check the three upstream references, confirm that no sdwdate release contains the fix, and verify that advisory 34 reflects that distinction. I’d also check the advisory links for 34 and 67, since the status page uses those numbers for other findings. The revised counts still add up to 104.

6. **Which sentences would you skip?**
   - “On the changed line, he asked: "`self.target` as in the non-remote case?"”
   - “It fixes the RemoteVM item.”
   - “On the line the fix changes, he asked: "`self.target` as in the non-remote case?"” (Repeated in the advisory and upstream status.)
   - “GitHub was checked again at 20:30 UTC, on 19 December at 02:52, 09:13, 15:30 and 21:37 UTC, and on 20 December at 09:53 and 15:53 UTC.”

7. **Would you open “Testing and verification”?**  
   No such section is visible. For this documentation update, I’d check the linked upstream reviews, release status and counts rather than reopen the original software test results.
