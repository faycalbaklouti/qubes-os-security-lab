1. This rewrites 26 proof READMEs covering Linux Xen, Heads, Mirage and other Qubes components. It puts the observed results first and distinguishes earlier patch versions, current upstream fixes and findings that didn't reproduce.

2. The individual records explain what breaks and who is affected. What goes wrong with the existing documentation, and for whom, is not stated.

3. The change reorganizes the test results into before-and-after tables, adds links to later revisions, updates upstream submission status and spells out what each test didn't cover. It also adds attribution for the tests and documentation.

4. Not stated. The apparent reason is to let reviewers find the result quickly without mistaking an older test for evidence about the current patch.

5. I'd check that the revision links point to the right test records and that the new summaries agree with the logs. Three points stood out:
   - The x86/xen table says the patched kernel used the right order in 16 of 30 boots. What happened in the other 14?
   - The `qubesctl` page says serial execution resolves the same-class collision, but the serial result shown is for the Whonix-like pair. Is there a separate run for the same-class pair?
   - The first SSH agent record says “both prefixes are rejected” in the oversized-frame test. Was it the frame length that was rejected with either prefix? The normal-use results say the new prefix works.

6. I would have skimmed these repeated or administrative sentences:

   - “The first fold lists commands and messages for each scenario.”
   - “The logs are copied unchanged from the working directory of the test run, except that lab host names, addresses and instance IDs would be replaced.”
   - “Paths under `/srv/` in them are the lab's scratch directories.”
   - “The scripts are the same as in the earlier #84 record, with renamed qubes.”
   - “The scripts are the same as in the earlier #13 record, with renamed qubes.”
   - “All three qubes were throwaway and were removed afterwards.”
   - “Log name suffixes are in parentheses.”
   - “Nothing here depends on it.”
   - “Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no fold titled “Testing and verification” in the supplied text. These pages are themselves the verification records. I'd open the individual trace folds where a result needs checking, particularly the privcmd cases where the first patch and v2 behave differently.
