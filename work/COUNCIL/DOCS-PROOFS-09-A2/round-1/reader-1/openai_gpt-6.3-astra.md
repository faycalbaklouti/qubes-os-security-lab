1. This updates 26 proof pages covering Qubes OS, Xen, Windows tools, Whonix and related projects. It explains what each test demonstrated, which version it tested and what happened to the proposed fix afterwards.

2. Maintainers and users reading the original proofs could mistake a superseded patch for the current fix, or a successful standalone test for a result on a running system. For example, the original Salt proof tests random disposable names, whereas the current PR refuses an existing name.

3. The rewrite leads with the observed problem and result, adds dated upstream status, links revised proofs and spells out what each test didn't cover. It also distinguishes merged fixes, withdrawn proposals and findings kept in the tracker.

4. Keeping the original results alongside links to newer tests lets readers check the evidence for each version without attributing an older test to code that changed afterwards.

5. I'd check three things before merging:

   - The webcam #48 page gives two different `release4.3` revisions, `76269512` and `59c77ad4`. Which one was built and tested?
   - The shared-folders page says remounting the granted root and prompting an ungranted client worked as before, but its table says neither was tested on stock. What supports that comparison?
   - The qubes-pass and shared-folders pages say their patch files are missing. Can readers recover the exact tested changes from the linked upstream commits?

6. I would have skipped these sentences, counting repeated wording once:

   - “The list is `qvm-device webcam list`.”
   - “These come from the random name of the fix tested here.”
   - “The steps in detail:”
   - “The cases in detail:”
   - “The files are copies of the logs in the working directory of the test run.”
   - “The copy replaces lab host names, addresses and instance IDs, if a log has any, and changes nothing else.”
   - “Paths in the logs point into the scratch directories of the test machine.”
   - “This isn't a timing or memory-accounting test.”
   - “The code review of the current commit, by GPT 6.3 Astra, asked to drop the made-up message, then approved tree `259f669e` twice, the second time after the plan review.”
   - “Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.”
   - “Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the tables above.”
   - “Written with AI assistance.”

7. No “Testing and verification” fold appears in the supplied text. The results and limitations are already visible. I'd open the linked run logs for the disputed comparisons and the revised proof pages where the implementation changed.
