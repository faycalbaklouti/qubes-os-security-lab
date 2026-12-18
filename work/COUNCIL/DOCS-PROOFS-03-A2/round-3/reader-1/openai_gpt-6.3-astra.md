1. This rewrites 26 proof pages for Qubes OS bugs and proposed fixes. It explains what the tests showed, which version was tested, and what happened to the proposal afterwards.

2. Maintainers and users reading an old proof can mistake it for evidence about the current fix. For example, the original backup verification tests cover limits that are no longer in qubes-core-admin-client#545. Several other pages describe proposals that were withdrawn.

3. The pages now lead with the observed result, compare stock and patched behavior in tables, link to the logs and later tests, and identify gaps in the evidence. They also explain why some fixes were withdrawn or never submitted.

4. Keeping the original results alongside links to later versions lets readers check an earlier claim without attributing it to code that changed afterwards.

5. I'd check three things before merging:
   - In qubes-core-admin-linux#254, R1 says the keyring existed during each run, including `--check-only`. R4 says `--check-only` creates no keyring. Which does the log show?
   - In the same record, the opening suggests a package signed by a disabled repository's key was accepted outside an update. S1 used an R4.3-signed package, and S2 used the devel-signed package during an update. Was the combination tested?
   - Do the links to later revisions and raw logs resolve, particularly where the original patch or supporting log is missing from the folder?

6. I would have skipped these sentences, including their repetitions across pages:

   > The record of that version tests it.

   > The logs show the test qubes under longer lab names.

   > Nothing in this path depends on hardware, timing or memory sharing.

   > KSM is not relevant to this test, which doesn't depend on timing or memory.

   > This list was written before the runs.

   > At the time of the test it was titled "perf(qmemman): do not re-balance surplus on every meminfo update".

   > The audit's open #541 changes another part of `app.py` and doesn't touch these files.

   > Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

   > Written with AI assistance.

7. There is no collapsed section titled “Testing and verification” in the supplied text. These pages are themselves the verification records. I'd open the individual trace folds where the result needs checking, particularly the package acceptance cases in #254.
