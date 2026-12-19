1. This updates the audit’s documentation as of 19 December 2026. Five client fixes have merged into the R4.4 development branch, but none is available in an R4.3 package yet. It also corrects which backup restore problems those fixes actually cover.

2. Readers could mistake a merged fix for one they can install, or assume that backup restore now detects missing archives, failed volume imports and excessive scrypt costs. R4.3 users and administrators deciding whether they still need workarounds are most affected.

3. It updates the README, advisories, upstream status tables and proof references. It records the five merges, explains why #1010 was withdrawn, documents the revised split-ssh implementation and distinguishes the earlier backup restore tests from what actually merged.

4. The distinction matters because the backup restore PR was narrowed after the original live tests. Those results cover checks that the merged version no longer includes.

5. I’d check the merged #545 against the claims about data import failures. What distinguishes a failed data import process, which reportedly returns an error, from a failed volume import, which reportedly only gets logged? I’d also check whether the coverage table makes clear that its successful test used the earlier revision, and whether the package availability claims and status counts match the dated records.

6. I would have skimmed these sentences:

   - “At 21:10 UTC on 12 December, GitHub showed every pull request in table 1 as open.”
   - “Our revision and answer went out on 16 December.”
   - “The commits of all four pull requests in the table are signed, and GitHub showed them as verified on 15 December 2026.”
   - “Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon, patches by a model the records don't name, text by Claude Opus 5.5, text review by GPT 6.3 Astra, the upstream row of 18 December by Claude Fable 5.1 and the split-ssh update of 19 December by Claude Opus 5.5, both reviewed by GPT 6.3 Astra.”

7. No “Testing and verification” section is visible. I would open the linked #545 rework record to check exactly which failure cases the merged revision covers.
