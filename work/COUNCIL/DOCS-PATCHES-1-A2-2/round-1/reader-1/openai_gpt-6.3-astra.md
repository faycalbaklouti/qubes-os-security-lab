1. This rewrites eight pages documenting the first round of tests for Qubes OS hardening patches. It explains which patches were subsequently withdrawn, rebuilt or left unchanged, and which fixes have since reached upstream.

2. Readers looking for evidence that the patches currently in the repository work can mistake results from earlier versions for tests of the current ones. Some of those earlier versions introduced regressions, including a DNS leak and a clipboard failure after about 25 days.

3. The change puts patch status and test limitations near the top of each page, links to later evidence and upstream work, and reorganizes findings and test output. It changes the documentation, not the patches or their tests.

4. The original results remain useful as a historical record, but readers need to know which version they describe before relying on them. The status sections make that distinction without discarding the original evidence.

5. I would check that the linked evidence and pull requests correspond to the stated fixes, and that the November `git am` checks still support claims about “current upstream.” I would also reconcile the GUI agent’s seven icon test cases with its eight passes, check the Split GPG introduction against the signer test’s stub GPG, and inspect the rendered finding paragraphs for missing sentence breaks between test names and results.

6. I would have skipped these sentences, including their repetitions across pages:

   - “All working trees were clean after the commit.”
   - “That repository was not modified.”
   - “The patch has 71271 bytes and was made with `git format-patch -1`.”
   - “The secret regex scan found no matches.”
   - “The fix diff was then applied again, and its sha256 matched the one taken before the revert.”
   - “The hunk header is updated to `+20241,20`, with the later hunk offsets and the diffstat to match.”
   - “The context line of 0011 changes from `}` to `g_clear_pointer(&tmp, g_free);`, and its header from `-20291` to `-20294`.”
   - “The hunk headers and the diffstat are updated (+3 lines).”
   - “The new tests ran against the unpatched code.”
   - “The runs used the committed trees.”
   - “After the fix: PASS.”

7. There is no section called “Testing and verification” in the supplied text. I would open the individual before-and-after sections for a finding I was reviewing, but I would follow the second-pass evidence first for any patch that was replaced.
