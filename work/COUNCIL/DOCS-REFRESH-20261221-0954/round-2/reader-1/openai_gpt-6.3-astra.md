1. **What is this about?**  
   The audit updates its public record for 21 December 2026, including seven newly filed Qubes issues covering Xen and Linux disk-driver bugs. It also corrects the reporting history of the highest-ranked Xen finding and updates several existing advisories.

2. **What goes wrong today, and for whom?**  
   Readers get conflicting information about which bugs were reported, when they were reported, and which were reproduced on Qubes OS. The underlying bugs can expose memory across qubes, crash the host or a receiving qube, or prevent other virtual CPUs from running. The affected configurations differ, and some findings were demonstrated only on upstream Xen or an emulator.

3. **What does the change do?**  
   It adds a dated table linking issues #11431–#11437, records their impact and testing limits, and updates the corresponding advisory indexes and upstream status entries. It corrects the initial report date for #11325 from 10 December to 2 December and distinguishes that finding from #11435, which the existing patch doesn't fix. It also updates the Windows storage-driver and AMD FPU-switching information. No software changes are included.

4. **Why this approach?**  
   The dated table lets readers see what changed without opening seven issues. The advisory updates keep the detailed records consistent with the summary. The upstream status page explicitly retains the original ordering when a later Qubes issue supplies a priority tag.

5. **What would you check or ask before merging?**
   - Advisory 37 still labels its table “State on 17 December 2026,” but the revised row includes events from 21 December. Should the heading change?
   - The upstream status page describes two ioreq findings with nearly identical effects, one acknowledged and one unanswered. Could the #11435 entry identify the distinct path and say that the #11325 patch doesn't cover it?
   - I'd check the corrected reporting dates against the original correspondence, the seven issue links against their reports, and the claims about unfixed upstream versions against the dated source checks.
   - I'd confirm that the unchanged total of 104 findings is intentional and that the seven new issue filings don't introduce any previously uncounted findings.

6. **Which sentences did you skim or would you have skipped?**
   - “Eleven more GitHub checks followed, the last on 21 December at 10:30 UTC.”
   - “The team had answered neither earlier mail.”
   - “A source check found no fix in Xen.”
   - “The team hadn't answered the first two when the third went out.”
   - “The 21 December upstream state by Claude Opus 5.5, reviewed by GPT 6.3 Astra.” (Repeated in three advisories.)

7. **Would you open “Testing and verification”? Why or why not?**  
   No such section is visible in the supplied text. If there were one, I'd open it to check the reporting dates, upstream source checks and link validation. I wouldn't expect new runtime tests for a documentation-only update.
