1. This updates the audit’s documentation after five `qubes-core-admin-client` fixes merged on 19 December 2026. It distinguishes fixes merged into the R4.4 development branch from fixes available to R4.3 users and corrects which backup restore problems remain open.

2. R4.3 users still lack the five fixes. The existing documentation also points readers to a merged backup restore PR for problems it no longer addresses, including missing archives and excessive scrypt costs. Fedora split-ssh users can still have keys loaded without their restrictions.

3. It updates the README, advisories, workarounds, upstream status tables and proof references. It records the five merges, explains why the protected-tag PR was closed, documents the revised split-ssh behavior and separates the remaining backup restore issues from the merged fix.

4. The distinction between merged and released fixes tells users whether updating will actually protect them. The dated proof references also distinguish what earlier revisions demonstrated from what ultimately merged.

5. I would check three things before merging:
   - Does the final version of #545 still detect failed volume imports? Advisory 12 says it does, but the other pages describe the merged fix as covering only inner `tar` errors. The coverage table still cites the earlier revision’s results.
   - Does the R4.3 package record support the statements about which fixes users can install?
   - In `UPSTREAM-STATUS.md`, what does “The same takeover through qubes-ansible” refer to now that the preceding restore-tag finding has moved to another section?

6. I would have skipped these sentences on the first pass:
   - “The latest R4.3 client, 4.3.36, predates the fixes.”
   - “The commits of all four pull requests in the table are signed, and GitHub showed them as verified on 15 December 2026.”
   - “The earlier tag-protection proof notes that `#1010` needs a rework before it can be merged together with `#1032` ([proof][proof-tags]).”
   - “The revised `#1032` proof does not test that combination.”
   - “Our revision and answer went out on 16 December.”
   - “At 21:10 UTC on 12 December, GitHub showed every pull request in table 1 as open.”

7. There is no “Testing and verification” section in the supplied text. I would open the linked #545 rework proof to establish exactly which failure cases the merged revision covers.
