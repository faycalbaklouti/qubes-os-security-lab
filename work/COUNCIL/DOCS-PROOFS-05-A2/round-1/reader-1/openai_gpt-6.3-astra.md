1. This updates 26 test records for the Linux and Windows agents, qrexec and QubesDB. It explains what each test showed, which version it covered and what happened to the proposed fix afterwards.

2. Maintainers and users reading older test records could mistake a successful test of an earlier revision for verification of the current PR. Some records also overstated what the tests established. For example, the qrexec#261 test sent long commands over standard input, so it didn't establish that long qrexec command lines worked.

3. The change labels earlier revisions, links newer test records, identifies closed and unsent fixes, and puts the observed results before the test setup. It also corrects earlier claims and makes untested cases explicit.

4. Keeping the original results alongside the revision history lets readers check the evidence without attributing it to code that wasn't tested. The comparison tables make it easier to see whether the fix worked and whether ordinary use still worked.

5. I'd check that the revision links point to the right tests and that the tables agree with the raw logs. I'd also ask about three apparent inconsistencies:

   - Linux agent #709 says the shipped script is byte-identical to the one tested live, but later describes differences between the installed script and the PR head. Which two files were identical?
   - qrexec#262 says the tested script matched the PR head byte for byte, then says the installed file differed in its first line.
   - The firewall startup record says the audit sends only security fixes upstream since 14 December. Is that still accurate, or was it the reason this particular fix was held?

6. I would have skipped these sentences where they repeat information already given in the heading, table or preceding paragraph:

   - “This page records the earlier head.”
   - “Each check sent 4 pings in the net qube under test.”
   - “The last two rows are the regression checks.”
   - “The script is `logs/s705.sh`.”
   - “Raw logs: `run.log` is the raw output.”
   - “`traces.md` holds the same traces as folded blocks, one per run.”
   - “KSM was off, and the test measures pass or fail, not a timing or memory figure.”
   - “The test measures pass or fail, not a timing or memory figure.”
   - “All throwaway qubes were removed afterwards.”
   - “The window titles show the names of the test qubes.”
   - “Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.”
   - “Written with AI assistance.”

7. There is no section labelled “Testing and verification” in the supplied text. The test results are already visible. I'd open the individual firewall run tables to check automatic recovery and the distinction between a failed start and an intentional stop.
