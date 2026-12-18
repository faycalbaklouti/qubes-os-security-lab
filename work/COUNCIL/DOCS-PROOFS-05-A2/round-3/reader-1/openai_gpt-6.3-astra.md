1. This updates 26 proof pages for Qubes OS networking, file handling, Windows Tools, qrexec and QubesDB. It explains what each test demonstrated, which revision it covered and whether the proposed fix is still under consideration.

2. Maintainers and users reading the older records could mistake results from an earlier revision for evidence that the current fix works. In particular, the original qrexec#261 record drew a conclusion about long command lines that its test didn't support.

3. The pages identify the tested revisions, link newer results, distinguish closed and unsent patches from open ones, and put the observed results and limitations alongside the supporting logs. They also correct earlier claims and add model disclosures.

4. Keeping the original evidence available lets readers check what actually ran. Linking newer records separately avoids attributing those results to code that changed afterwards.

5. I'd check that the revision links point to the right tests, that the reported PR states are accurate as of 18 December 2026, and that the corrected claims match the logs. I'd particularly check qrexec#261's distinction between standard input and command-line arguments, and QubesDB#88's replacement binary hashes. Why do some pages repeat the model credits after an existing per-step table?

6. I would have skipped these sentences, counting repeated wording once:

   - “The test measures pass or fail, not a timing or memory figure.”
   - “KSM was off, and the test measures pass or fail, not a timing or memory figure.”
   - “There is no KSM in dom0, and the test measures pass or fail, not a timing or memory figure.”
   - “`traces.md` groups the same traces by run in folded blocks.”
   - “`traces.md` holds the same traces as folded blocks.”
   - “The window titles show the names of the test qubes.”
   - “The Windows qube's name ends in `-win`.”
   - “All throwaway qubes were removed afterwards.”
   - “Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” fold in the supplied text. These pages are themselves the testing records. I'd open the linked logs for the corrected or disputed results rather than read every run.
