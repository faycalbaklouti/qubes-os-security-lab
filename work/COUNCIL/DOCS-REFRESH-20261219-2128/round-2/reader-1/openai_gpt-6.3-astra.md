1. **What is this about?**

   The audit tracker updates two findings as of 19 December 2026. The Arch Linux template builder fix has merged but hasn't reached users, while the corrected single-port firewall instructions are already published.

2. **What goes wrong today, and for whom?**

   Arch Linux template users, including new installations, still receive a public template containing a secret key that can sign packages their package manager trusts. No remote compromise was demonstrated. Users who copied the old firewall recipe allowed connections to every listening localhost TCP port in the target qube instead of just port 444.

3. **What does the change do?**

   It updates the README, advisories, workarounds and proof records. It distinguishes the merged Arch builder fix from the installed-template fix still under review, links the bare-metal Qubes test and tells new installations to rotate their keys too. It moves the firewall documentation finding from unanswered to fixed, bringing the fixed count to 13 out of 104.

4. **Why this approach?**

   A merged builder fix doesn't protect users until a corrected template is published. The documentation correction needs no package release because both published versions already show the corrected rules. The manual merge also explains why GitHub shows the documentation PR as closed rather than merged.

5. **What would you check or ask before merging?**

   - Does the repository establish that no fixed template was *built*, or only that none was *published*? The README makes both claims, and the proof describes a successful test build.
   - Do the latest template listings, the two Arch PRs and both published firewall pages support the reported status?
   - Does the new proof link resolve to the 12 December bare-metal test?
   - Should the firewall finding use past tense under “Fixed upstream” and tell readers that previously copied rules still need correcting?
   - Should the definition of “Fixed upstream” explicitly include published documentation?

6. **Which sentences would I skip?**

   - “All three were open on 17 December 2026.”
   - “On 16 December DemiMarie asked on `#712` whether it should also import a revocation for the published keys, and the audit answered the same day.”
   - “Why `--gpgdir`? The intention is to adjust keyring that pacman will use, regardless of its location, no?” (After the first occurrence.)
   - “GitHub was checked again at 20:30 UTC and on 19 December at 02:52, 09:13, 15:30 and 21:37 UTC.”
   - “The two pull requests were opened on 14 December 2026 and revised on 15 December.”

7. **Would I open “Testing and verification”?**

   Yes, although no such section is visible here. I'd want to see the repository listing that establishes the publication status and the checks of both published firewall pages. Those are the facts that determine whether the new advice and classification are correct.
