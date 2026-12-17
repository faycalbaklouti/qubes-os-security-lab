1. **What is this about?**  
   This is a snapshot of where 98 security findings from the audit stand upstream as of 17 December 2026. It lists unresolved findings by priority, describes how maintainers responded, and identifies which fixes users can already install.

2. **What goes wrong today, and for whom?**  
   Users of Qubes OS and related projects still face unresolved security problems. Of the 98 findings, 36 have received no maintainer response and 16 haven't been reported upstream. The page describes the affected users or configurations for most individual findings. What was wrong with the previous tracking method is not stated.

3. **What does the change do?**  
   It puts the findings into six status categories, gives counts for each, and links individual entries to reports, proposed fixes, advisories and releases. It distinguishes merged fixes from fixes users can install.

4. **Why this approach?**  
   Putting unresolved findings first makes it easy to see which problems still need attention. Separating merged and released fixes helps readers determine whether they can install a fix. The reason for the particular six categories is not stated.

5. **What would you check or ask before merging?**  
   - Why does “No reaction yet” include issues a maintainer reprioritized or reopened? Does only a substantive technical response count?
   - Why does “Fixed upstream” include builder fixes available only from Git, when its definition requires a tagged release or package?
   - Does “No fix is in progress” mean no *publicly known* fix? A private acknowledgement doesn't establish that nobody is working on one.
   - Can readers distinguish fixes available in stable releases from those available only in testing without reading every entry?
   - Are the counts consistent with the individual entries, and do the linked sources support each status at the stated cutoff?

6. **Which sentences did you skim or would you have skipped?**  
   I would have skimmed these, particularly where they repeat information already conveyed by the heading or neighboring entries:

   - “Fixed findings come last.”
   - “It remains unreviewed and unmerged.”
   - “No review comments yet.”
   - “Not merged yet.”
   - “It is not merged yet.”
   - “No answer yet.”
   - “Our writing model declined this report.”
   - “The user's decision is pending.”
   - “The report is written and reviewed, and waits for the 15 December pause on new reports to be lifted for it.”
   - “On 17 December the user decided that the agents send this RFC patch.”
   - “It waits for its final mail check.”
   - “The issue text is ready and waits for its final check before posting.”
   - “The model that writes our reports declined to write this one, so it waits for the user's decision.”
   - “The Xen security team answered privately on 16 December and acknowledged the new reports.”
   - “No advisory or fix is public yet.”
   - “A series already on the list isn't sent again.”
   - “Our pull request was closed in its favour.”

7. **Would you open "Testing and verification"? Why or why not?**  
   Yes, but the rendered page has no section with that name. I would read “How this was checked” because the distinction between no response, no known fix and an available fix depends on which sources were checked. I would also want to know how the status classifications were verified, particularly since the disclosure says nobody checked the page by hand.
