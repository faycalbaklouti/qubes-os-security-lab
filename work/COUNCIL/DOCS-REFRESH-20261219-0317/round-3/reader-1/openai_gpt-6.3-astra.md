1. This updates the audit’s documentation for 19 December 2026. Five fixes merged into the R4.4 development branch, but none has reached R4.3. It also corrects which backup restore failures the merged fix covers and updates the status of several other findings.

2. Qubes users checking whether they’re protected could mistake a merged fix for an available update. Anyone relying on the earlier backup restore results could also think the merged fix detects missing archives, failed volume imports and excessive scrypt parameters.

3. It records the five merges, updates the status tables and workarounds, explains why the protected-tag PR was closed, and documents the revised split-SSH behavior. It distinguishes the earlier backup tests from what actually merged.

4. The distinction between merged and released matters because users need to know what they can install. The distinction between tested revisions and merged code matters because the backup PR lost several checks before merging.

5. I’d check the final diff of #545 against advisory 12 and coverage row U8-04. Does a failed import process return an error while a failed individual volume import still returns success? The historical test results in U8-04 need a clear revision date. I’d also check the R4.3 package availability and whether the 19 December status date implies a broader recheck than the GitHub-only refresh described on the status page.

6. I would have skimmed these sentences:

   - “The commits of all four pull requests in the table are signed, and GitHub showed them as verified on 15 December 2026.”
   - “Our revision and answer went out on 16 December.”
   - “On 18 December marmarek mentioned valpackett on the issue.”
   - “At 21:10 UTC on 12 December, GitHub showed every pull request in table 1 as open.”
   - “The fixed findings follow at the end.”

7. There’s no “Testing and verification” section in the supplied text. I would open the linked #545 rework proof because the earlier live results cover a broader fix than the one that merged.
