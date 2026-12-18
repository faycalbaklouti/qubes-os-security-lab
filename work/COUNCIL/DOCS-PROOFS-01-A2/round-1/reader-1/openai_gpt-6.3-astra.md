1. This rewrites 26 test records for Qubes OS, Kicksecure, Whonix and related projects. Each page explains what failed, what the tests showed, which version was tested and whether the fix that went upstream was the same one.

2. Maintainers and users reading an older test record can mistake a successful test of an earlier patch for evidence that the current or merged fix works. For example, the tested image converter patch also fixed filenames starting with a dash, but the merged change didn't include that fix.

3. The rewritten pages lead with the observed result, compare the original and patched behavior, link the logs and identify what wasn't tested. They also distinguish historical patches from later revisions and point to newer test records where available.

4. A reader can tell which conclusions the evidence supports without reconstructing the history of each pull request. The distinction between a container test, a live qube and a test on bare metal is particularly useful.

5. I'd check three things before merging:

   - The privleap page says, “A direct check of `parse_config_file` gives the same result on both revisions,” but the quoted output shows different results. Does this mean the unit check agrees with the live test on each revision?
   - The USB keyboard page says each screenshot was “checked by eye” and later says “nothing checked by hand.” Who inspected the screenshots?
   - Do the links to later test records resolve to the revisions they claim to cover? I'd check the image and PDF converter pages first, since both describe merged fixes that differ from the patches tested here.

6. I would have skipped these sentences on a first pass:

   - “The host display is `:0`.”
   - “The nests are `:11` and `:12`.”
   - “It wrote `/etc/devfs.rules` as well.”
   - “The files are copied unchanged from the working directory of the test run.”
   - “Lab host names, addresses and instance IDs would have been replaced, and these files contain none.”
   - “The packages were built as Debian packages from the base and from the head.”
   - “Each run held the dom0 lock file `/root/e2e/LOCK`, which keeps other tests from changing dom0 packages at the same time.”
   - “The throwaway qube was removed after the run.”
   - “The other parts of these logs belong to other checks made in the same lab.”

   I also skimmed the package hashes, boot identifiers, repeated file inventories and model credits.

7. There is no “Testing and verification” section to open in the supplied text. These pages are themselves the test records. I'd read the results and limitations first, then open the linked logs where a claim is ambiguous or the tested revision differs from the merged one.
