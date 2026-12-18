1. **What is this about?**  
   This updates 26 proof READMEs covering Qubes OS bugs, proposed fixes and regression tests. It explains what each run demonstrated, which version it tested and whether that version is still relevant.

2. **What goes wrong today, and for whom?**  
   Maintainers reading an older proof can mistake a passing test for evidence that the current fix works. For example, the original Gentoo harness reported that the stock firewall failed open, but a live test showed that the client had no network at all. Several pull requests have also dropped changes that their earlier tests covered.

3. **What does the change do?**  
   It puts the observed behavior and results near the top of each page, distinguishes container tests from live runs, identifies superseded fixes and links to later evidence. It also records failed tests, limitations and the status of the corresponding issues and pull requests.

4. **Why this approach?**  
   It preserves the original test records while explaining what conclusions readers can still draw from them. The before-and-after tables make it easier to compare results without reading every log.

5. **What would you check or ask before merging?**
   - For #11392, the table says the script was installed in dom0, although the test used mocked commands outside dom0. Can the result describe what the harness actually observed?
   - For #11378, can the opening sentence state that the malformed service name requires a policy rule the shipped configuration does not provide?
   - For #11391, does “refused” mean the build stopped, rather than the RPM being removed from the cache? The trace shows the file remained.
   - For qubes-linux-utils#156, the branch has three commits, but the environment table still says “both commits.” Which commits were installed?
   - Do the links to revised fixes and later runs resolve, and do the cited revisions match the results attributed to them?

6. **Which sentences did I skim or would I have skipped?**

   The repeated file provenance and environment notes, after their first occurrence:

   > The files are copied unchanged from the working directory of the test run, so they still show the lab's scratch paths.

   > Only lab host names, addresses and instance IDs would have been replaced.

   > KSM was on in the host, and nothing here depends on timing or memory.

   > KSM is off in this dom0, and nothing here depends on timing or memory.

   The repeated result and incidental cleanup details:

   > Before that, dry run 1 had set the property from `default-dvm` to `""` with the stock package.

   > The cropped window screenshots from run 1 are not used.

   > The full-screen captures show the same states.

   > Two leftover qrexec "Operation execution" prompts were closed before run 2.

   > They were `qubes.Filecopy` requests from a qube that no longer existed.

   > The screensaver and DPMS were left as found.

   > At the end DPMS was enabled again.

   > This run didn't do that, something else on the machine did.

   The repeated disclosure after reading it on the first page:

   > Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.

7. **Would I open “Testing and verification”? Why or why not?**  
   There is no fold with that title in the supplied text. The proof pages already show their results and limitations. I would open the linked logs for the disputed Gentoo result and the revised fixes, where the distinction between what was tested and what shipped matters most.
