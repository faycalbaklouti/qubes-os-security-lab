1. **What is this about?**

   This updates 26 test records for Qubes OS administration and Linux agent changes. It explains which revision each test covered, points readers to newer results where available, and distinguishes proposed fixes from changes that were withdrawn or never submitted.

2. **What goes wrong today, and for whom?**

   A maintainer or user reading an older test record could mistake it for evidence about the current pull request. In particular, the original HVM networking fix is no longer in #1029, and the audit withdrew its claim that restoring a non-default disposable template was a security issue in #1033.

3. **What does the change do?**

   It puts the observed behaviour, before-and-after results and relevant logs near the top of the proof pages. It adds dated PR status notes, links to subsequent tests, explains limitations and corrects earlier claims about security impact.

4. **Why this approach?**

   Keeping the original records preserves the evidence for each revision. Linking the newer records lets reviewers find the applicable results without losing the history of what was actually tested.

5. **What would you check or ask before merging?**

   - Do all the links to newer records resolve, and do those records cover the revisions the status notes identify?
   - In #1022, the opening says the daemon started the GUI, but the limitations say `qubes-guid` failed on Xvnc. Can the opening say the daemon attempted to start the GUI?
   - In #1036, can the opening mention that 17 UDP packets and 4 TCP SYNs still passed after expiry? The 0.9 s result measures removal from QubesDB, not when traffic stopped.
   - In the ZFS record, is the statement that the audit stopped sending non-security changes on 14 December still accurate?

6. **Which sentences would I have skipped?**

   - “The results below document what ran and what it showed.”
   - “Both answers are accepted.”
   - “Earlier core-dom0 proofs here used the same method.”
   - “The error path in `qubes/backup.py` gains 10 lines and loses 4, half of them comments.”
   - “The commands use the full names of the test qubes.”
   - “The fix is in qubesd.”
   - “Every S3 run on this page counts.”
   - “Every check passed.”
   - “These runs came first, and they give the same result for QubesDB.”
   - “The second and third columns are the first form too: its first run, and a run with a client that has 82 rules.”
   - “The base is upstream `main` at `d6f47cb4`.” (The preceding paragraph already identifies the base.)
   - “This is the second version of this proof.”
   - “Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.”

7. **Would I open “Testing and verification”?**

   There is no section with that title in the supplied rendering. The proof pages already show the results and limitations directly. I'd follow the links to the revised tests before merging a corresponding fix. I wouldn't open the collapsed security grounds for the withdrawn report unless I needed to understand the original assessment.
