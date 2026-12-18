1. This rewrites eight READMEs in the verified patch archive. It explains what each patch fixes, which revision it applies to, how it was tested and what happened to it upstream.

2. Anyone choosing a patch from the archive can mistake an older version for the one submitted upstream, or rely on test results from a superseded revision. Some patches are kept only as historical records.

3. It replaces wide tables and long introductory paragraphs with sections grouped by patch or project. It adds upstream submission links and statuses, corrects the bare-metal folder’s file count, and brings the withdrawal of Alpine patch 39 into the introduction. It changes no patch files.

4. Not stated explicitly. The new layout makes it easier to find a particular patch and read its limitations alongside its results.

5. I’d check three things before merging:
   - The core Python page says all but one patch apply independently, but describes dependencies for both `main` and `release4.3` versions of `11319`. Does the exception count fixes or files?
   - The ecosystem page says only `v2` remains where review found a bug, but entries 39 and 53 describe `v3`. Which versions are actually in the manifest?
   - Do the linked submissions cover the entire archived patch or only part of it? I’d also check the status labels against the submission ledger and make sure the historical test counts aren’t presented as results for the current files.

6. I would have skipped these sentences:

   > Each includes all the fixes from the first round of hostile review ([round-1 report], [full summary and logs]).

   > One test was renamed, a few lines rewrapped and two clock-dependent tests given a 5-second margin.

   > Two model families reviewed each step.

   > All reviews passed:

   > Each patch applies with `git am` on its listed base and has a subject of at most 60 characters.

   And, after the first occurrence, the repeated footer:

   > Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

   > Written with AI assistance.

7. There’s no “Testing and verification” section in the supplied text. I would open one if it showed how the revised inventories, links, application order and upstream statuses were checked. The existing “Review records” sections concern the underlying patches, which is a different question.
