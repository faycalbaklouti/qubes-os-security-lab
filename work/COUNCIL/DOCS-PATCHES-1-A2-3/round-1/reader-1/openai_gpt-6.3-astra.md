1. This rewrites eight READMEs in the verified patch archive. It groups patches by project, describes what each fixes and how it was tested, and links to upstream issues and pull requests where available.

2. Not stated explicitly. Readers looking for a particular fix have to work through dense tables, and the old bare-metal README counts nine diffs where it lists eight.

3. It replaces wide tables with individual patch sections or smaller tables grouped by project. It adds upstream status, corrects the file count and makes some warnings about withdrawn patches and application order more prominent. The patch files themselves are unchanged.

4. The reason for changing the layout is not stated. The new headings make individual patches easier to find and link to.

5. I'd check three things before merging:
   - The core Python README says every patch applies independently, but its application instructions say `11319` requires earlier patches. Which branches and base commits support standalone application?
   - The ecosystem README says every patch passed review and a test rerun, but patch 39 was withdrawn after failing verification, and several entries list only source inspection. What does “passed” mean here?
   - Do the upstream links identify the actual submitted fixes, particularly where only part of an archived patch was submitted? Do the reported test counts correspond to the files currently in the archive?

6. I would have skimmed these sentences, along with repetitions of the same disclosure across the READMEs:

   > One test was renamed, a few lines were wrapped again, and two tests that depend on the clock got a margin of 5 seconds.

   > The stack gives the tree `035f75e8fb0c`.

   > Both model families passed every step:

   > Each patch applies with `git am` on the base named below and has a subject of 60 characters or less.

   > Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.

   > Review by GPT 6.3 Astra.

   > Written with AI assistance.

7. There is no “Testing and verification” section to open. I'd open one to check whether the archived files, their checksums, application instructions and upstream links were verified against the rewritten documentation. The existing “Review records” sections answer a different question.
