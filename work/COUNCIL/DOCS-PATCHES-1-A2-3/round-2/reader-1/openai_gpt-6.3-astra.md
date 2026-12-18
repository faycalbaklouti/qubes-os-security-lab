1. This rewrites eight README files that catalogue patches from the Qubes OS audit. It groups patches by project, identifies the versions they apply to, and records what was tested and what happened upstream.

2. The old bare-metal index counts nine diffs when it lists eight and a script. Someone choosing a patch could also mistake an archived proposal for a recommended fix or assume the archived file matches the version submitted upstream.

3. It replaces wide tables with individual patch entries or smaller tables grouped by project. It adds upstream status, flags withdrawn proposals, explains patch dependencies, and distinguishes historical test results from checksums for the current files. The patches themselves don't change.

4. The reason for reorganizing the pages isn't stated. The individual headings make it easier to find one patch and read its limitations without scanning an entire table.

5. I'd check the file counts, links and upstream statuses against the manifests. I'd also ask why the core Python page says every patch applies alone when `11319` depends on earlier patches, why `H12-03` links to `h12-04` files, and whether “accepted as is” means accepted by the audit reviewers or merged upstream.

6. I skimmed these sentences, particularly the rebase history and repeated review disclosures:

   - “On 6 December 2026, `QubesOS/qubes-core-admin` `main` moved to `da440b65e2`.”
   - “That commit merged pull request #992 (as `99478535f5`) and pull request #979, which removed `has_firewall()` and `import os` from `qubes/vm/mix/net.py`.”
   - “One test was renamed, a few lines rewrapped and two clock-dependent tests given a 5-second margin.”
   - “The seven-file stack applies cleanly onto `da440b65e2`, with the final tree `0ddb0d11bf59` and no new unit-test failure at any commit.”
   - “The stack gives the tree `035f75e8fb0c`.”
   - “Two model families reviewed each step.”
   - “All reviews passed:”
   - “Two model families reviewed each patch.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section in the supplied text. I would open one if it showed how the revised inventories, links, checksums and apply instructions were checked. The “Review records” sections don't answer those questions.
