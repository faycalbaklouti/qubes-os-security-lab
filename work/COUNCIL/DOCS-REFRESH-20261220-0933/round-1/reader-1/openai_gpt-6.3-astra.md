1. This updates the audit’s account of two upstream changes on 20 December 2026. Kicksecure fixed the sdwdate bug but hasn’t released the fix, and the author of qubes-core-admin#1013 reworked the proposed SR-IOV extension without resolving the paranoid-restore concern.

2. Released sdwdate versions still lack the fix. The effect on users isn’t stated in the visible text. With the proposed SR-IOV extension, an untrusted backup can cause disposables created from a restored template to receive a PCI virtual function. Only the unmerged proposal is affected.

3. It updates the advisories, upstream status and patch index. It identifies the revision tested for #1013, distinguishes those results from the untested rework, and records the author’s explanation about named disposables.

4. Readers need to distinguish a fix on `master` from one they can install, and results on an earlier revision from evidence about the current proposal.

5. I’d check the sdwdate commit and latest release tag, and compare the account of #1013 with the author’s comment. The upstream status entry should make clear that the extension is unmerged and the rework untested. Why does the patch index still introduce its table as the state on 18 December when it includes a 20 December fix?

6. I skimmed these sentences:

   - “It was last checked on 18 December 2026 at 05:57 UTC against GitHub, the mailing lists and their archives, the mail of this audit and the code of the projects.”
   - “GitHub was checked again at 20:30 UTC, on 19 December at 02:52, 09:13, 15:30 and 21:37 UTC, and on 20 December at 09:53 UTC.”
   - “The fixed findings follow at the end.”
   - “No fix yet.”

7. There’s no “Testing and verification” section in the supplied text. I’d follow the upstream links instead. The question for this documentation change is whether the recorded status and limits of the earlier tests are accurate.
