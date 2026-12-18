1. This rewrites 26 Qubes OS test records so readers can see what failed, what the tested patch changed and where to find the evidence. It also distinguishes earlier patches from later revisions and fixes that maintainers merged independently.

2. Readers checking a fix against its published evidence can mistake an earlier test for verification of the current code. Some records also misstate what ran. For example, the Whonix #32 page identified the wrong source revisions, and the backup restore #543 page listed a case as untested that the test actually covered.

3. The revised pages lead with the observed result, compare builds in tables, link the logs and describe the test environment and limitations. They correct earlier claims and link to newer test records where available. The patch changes documentation only.

4. The distinction between what was tested and what eventually shipped matters. For example, the builderv2 #273 record tests a proposal that maintainers replaced with their own fix. A passing result for that proposal doesn't establish that the merged fix passed.

5. I'd check the new revision links and compare the corrected claims with the original logs. Three points deserve particular attention:
   - Does the YubiKey record's opening claim about granting a login accurately describe a dedicated PAM test service with simulated tokens?
   - Does admin-client #544 establish that audio worked, or only that the audio process connected to its sink?
   - Is the repeated statement that only security fixes go upstream still accurate? It reads as current project policy rather than a dated explanation of an individual decision.

6. I would have skipped these repeated or redundant sentences after their first occurrence:

   - “Nothing in this test depends on timing or memory accounting.”
   - “This functional test measures no timing or memory.”
   - “No pull request was opened for this fix.”
   - “It stays in this tracker, because we send only security fixes upstream for now.”
   - “The installed file hashes below show it.”
   - “Only tests changed, so verification used the QubesOS project's GitLab CI runners.”
   - “The job logs were downloaded from gitlab.com.”
   - “Models used: tests by Claude Opus 5.5, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. Yes, if it covered verification of the documentation changes themselves. I'd want to know whether the links resolve, the revised tables match the logs and the pages render correctly. I didn't see a “Testing and verification” section in the supplied text.
