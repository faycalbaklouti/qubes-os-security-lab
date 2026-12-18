1. This updates 26 test records for Qubes OS changes, mostly in qubes-core-admin. It explains what each test demonstrated, which revision it covered, and whether the proposed fix has since changed or been withdrawn.

2. Maintainers and users following older proof links can mistake a test of an earlier revision for evidence about the current PR. In one case, the audit had also classified intended backup restore behaviour as a security issue.

3. The revised pages put the observed behaviour and test results first, link newer records, distinguish live tests from unit tests and harnesses, and identify what was not tested. The `default_dispvm` report now opens with its withdrawal and the maintainers' reasons.

4. Keeping the original records preserves the evidence behind existing links. Pointing readers to newer tests makes it possible to check the current change without losing the history of what was actually tested.

5. I'd check that the revision links resolve, that the dated PR statuses are accurate, and that the rewritten results agree with the original logs. Three claims deserve particular attention:

   - #1022 says the daemon started the GUI, but the test observed only the decision to start it. `qubes-guid` failed under Xvnc.
   - #1036 reports removal from QubesDB after 0.9 seconds. The firewall took 29.6 seconds to apply the change, and 21 packets still passed. I'd want that distinction in the opening paragraph.
   - The PCI page says live detach fails for every kind of qube. The recorded tests cover HVM and PV qubes. What supports the broader claim?

6. I would have skipped these sentences on a first pass, particularly where the adjacent table or paragraph already gives the information:

   - “This test used an earlier PR head.”
   - “This page tested an earlier head of the PR.”
   - “The script used that template:”
   - “Both answers are accepted.”
   - “The error path in `qubes/backup.py` gains 10 lines and loses 4, half of them comments.”
   - “Earlier core-dom0 proofs here used the same method.”
   - “The fix is in qubesd.”
   - “Every check passed.”
   - “These earlier runs give the same QubesDB result.”
   - “The second and third columns also use the first form: its first run and a client with 82 rules.”
   - “It is unsigned here.”
   - “A PR commit would be this tree, signed: compare the tree hash, which signing does not change.”
   - “Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, other steps as in the table above.”
   - “Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.”

7. There is no “Testing and verification” fold in the supplied text. The test results are already visible. I'd follow the linked logs for the three claims above and leave the withdrawn security rationale collapsed.
