# Council DOCS-PROOFS-08-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 61 cuts applied, 2 not found | - | - | 105 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 84 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-08-A2/round-1/cut-docs.patch` (61 cuts applied, 2 not found in the text).

### Cuts

- REPLACE "These logs test a fix for each of two qrexec bugs, in Fedora 41 and 44 containers rather than on a Qubes OS system." WITH "Both fixes were tested in Fedora 41 and 44 containers, not on Qubes OS."
- REPLACE "The harness lines behind the first row:" WITH "Harness output for the first row:"
- REPLACE "The three fuzzers of the repository ran 100,000 times each on that build without a crash." WITH "Each of the repository's three fuzzers ran 100,000 times on that build without crashing."
- REPLACE "The files are copied unchanged from the working directory of the test run, so they still show the lab's scratch paths." WITH "The files retain the test run's original contents and scratch paths."
- REPLACE "The file is copied unchanged from the working directory of the test run, so it still shows the lab's scratch paths." WITH "The file retains the test run's original contents and scratch paths."
- REPLACE "The files are copied unchanged from the working directory of the test run." WITH "The files are unchanged copies from the test run."
- REPLACE "The revision leaves the file mode as it is, so rows 3 and 4 below apply only to the head tested here." WITH "The revision leaves the file mode unchanged, so rows 3 and 4 apply only to the tested head."
- REPLACE "Two throwaway qubes took part, a caller and a named frontend, with their own policy file `29-e2e-qifix.policy`." WITH "Two throwaway qubes, a caller and a named frontend, used their own policy file `29-e2e-qifix.policy`."
- REPLACE "These unit tests show it on the tested `main` of qubes-app-linux-usb-proxy, at 4591e95c, before and with the fix of that time." WITH "The unit tests compare qubes-app-linux-usb-proxy `main` at 4591e95c with the fix available then."
- REPLACE "The two tests that fail on `main`:" WITH "Failing tests on `main`:"
- DELETE "These unit tests cover two webcam bugs of Qubes Video Companion."
- REPLACE "The tests ran in a container on `main` at b9a06e94 and with both fixes of that time. This is not a Qubes OS run." WITH "The tests ran in a container, not on Qubes OS, on `main` at b9a06e94 and with both fixes available then."
- REPLACE "The label check of upstream accepts all eight test labels. Two versions of the patch, v1 and v2, refuse three of them:" WITH "Upstream accepts all eight test labels. Both patches, v1 and v2, refuse three:"
- REPLACE "Both patch versions also change two other checks." WITH "Both patches change two more checks."
- REPLACE "The lsblk 2.39.3 of the host reads the same label from a loop device:" WITH "The host's lsblk 2.39.3 reads the same label from a loop device:"
- REPLACE "The unit and regression tests on this page ran in a container against the earlier versions of the fix in" WITH "The unit and regression tests ran in a container against earlier versions of the fix in"
- REPLACE "So the base run shows that the check is missing, not how the base handles such a backup. The run of the issue's steps shows that." WITH "The base run shows only that the check is missing. The issue's reproduction steps show how the base handles the backup."
- REPLACE "So a name with an ampersand shows as an empty row, and a name with tags changes how the text looks." WITH "An ampersand leaves the row empty, and tags change the text's appearance."
- REPLACE "These checks ran in a Fedora 44 container with the file from the official fedora-44-xfce template and with the patched one." WITH "A Fedora 44 container tested the official fedora-44-xfce template file and the patched file."
- REPLACE "These harnesses run the real scripts and C sources in containers, before and after each fix. They are not Qubes OS runs. They cover three issues:" WITH "The harnesses ran the real scripts and C sources before and after each fix in containers, not on Qubes OS:"
- REPLACE "Part 4 of the log covers qubes-vmm-xen-stubdom-legacy, which none of the three issues is about." WITH "Part 4 covers qubes-vmm-xen-stubdom-legacy, unrelated to all three issues."
- REPLACE "This was measured with the real template as a NetVM on bare-metal Qubes OS 4.3.2, by capturing what leaves it." WITH "An uplink capture measured traffic leaving the NetVM on bare-metal Qubes OS 4.3.2."
- DELETE "Failing open means forwarding traffic without the Qubes firewall."
- DELETE "Nothing passes."
- REPLACE "A template that has the PR and happens to have conntrack-tools fails open." WITH "The PR template with conntrack-tools alone fails open."
- REPLACE "The build folder is not in this proof folder. The working data of the tracker has a copy of it, with the chroot build script and the diff against the template's ebuild" WITH "The tracker's working data holds the build folder, including the chroot build script and the diff against the template's ebuild"
- REPLACE "Two container checks, neither of them a Qubes OS run:" WITH "Two container checks, neither on Qubes OS:"
- REPLACE "An empty field is what `passwd -d user` leaves. A locked field, `!!`, is what a kickstart install without a password leaves, and a normal `$6$` hash is what the Anaconda GUI sets." WITH "`passwd -d user` leaves an empty field. A kickstart install without a password leaves `!!`. The Anaconda GUI sets a normal `$6$` hash."
- REPLACE "Signing again is what a re-run of the sign stage does." WITH "Rerunning the sign stage signs the file again."
- REPLACE "On this page the real installer Makefile target `iso-templates-cache` ran in Fedora 41 and 44 containers against a local repository." WITH "The installer Makefile target `iso-templates-cache` ran against a local repository in Fedora 41 and 44 containers."
- REPLACE "With the fix, the signature check fails and so does the target, which stops the build." WITH "With the fix, the failed signature check makes the target stop the build."
- REPLACE "This page runs the real `install.sh` with real git and gpg, and with mocked `qvm-*` commands, before and with an earlier version of the fix. It did not run in dom0." WITH "The tests ran `install.sh` with real git and gpg and mocked `qvm-*` commands outside dom0, before and with an earlier fix."
- REPLACE "The version of the fix tested here also changed two error paths, which the revised pull request no longer touches:" WITH "The tested fix also changed two error paths omitted from the revision:"
- REPLACE "The comment answers that: the device identity from #9325 doesn't help for block devices that dom0 exposes itself." WITH "The device identity from #9325 doesn't help for block devices that dom0 exposes itself."
- REPLACE "Only the loop case was run. LVM volumes (`dm-N`) take the same code path by reading." WITH "Only loop devices were tested. Code inspection shows LVM volumes (`dm-N`) use the same path."
- REPLACE "The runs were live, in Qubes OS R4.3.2 installed in a KVM virtual machine." WITH "The live runs used Qubes OS R4.3.2 in a KVM virtual machine."
- REPLACE "That was not built or tested as an installer change. Only the resulting state was tested (case 4 above, arm 2 of its log)." WITH "Only the resulting state was tested (case 4, arm 2 of its log). No installer change was built or tested."
- DELETE "With the official RPM, the paste delivered the old 400x300 image of the source qube instead of the log text. With the PR, the image is truncated, the metadata says `dom0`, and the paste delivered the text."
- REPLACE "The run was done twice with the same result." WITH "Both runs gave the same result."
- REPLACE "This prints a table, and the time left is in its EXPIRE column, e.g. `+55s`." WITH "EXPIRE shows the time left, e.g. `+55s`."
- REPLACE "The full output is in [`raw/run2-issue.log`](raw/run2-issue.log), which has the commands and their output." WITH "[`raw/run2-issue.log`](raw/run2-issue.log) contains the commands and their full output."
- DELETE "It is unrelated to this report."
- REPLACE "When the name of a qube contains a dot, the Clone qube dialog suggests a clone name that its own validator does not accept." WITH "For a qube with a dot in its name, the Clone qube dialog suggests a name its own validator rejects."
- DELETE "The fix is merged."
- REPLACE "with the fix and its tests in two commits that together have the tree of the commit tested here" WITH "with separate fix and test commits whose combined tree matches the tested commit"
- REPLACE "Real hardware. Only the virtual machine was used." WITH "Real hardware."
- REPLACE "Qube Manager crashes when a second qube operation finishes while the error message of a first one is open." WITH "Qube Manager crashes when a second qube operation finishes while the first error dialog is open."
- REPLACE "Renaming a qube from Qube Settings renames it and closes the window as before." WITH "Renaming a qube in Qube Settings succeeds and closes the window."
- REPLACE "The second run of the official package, after the build with the commit, gave the same results as the first" WITH "The second official run matched the first"
- REPLACE "So the option can be turned on in this window but not off again, and the window shows it as off while it is on." WITH "The window can enable the option but can't disable it."
- REPLACE "The upstream tests of the settings window pass with and without the commits." WITH "The upstream settings tests pass with and without the commits."
- REPLACE "It fails before `unassign()` is reached, and it was left outside the scope of this fix." WITH "It fails before `unassign()` and is outside this fix."
- REPLACE "The revision quotes the hash and keeps the upstream result for an empty field, so the `!` for an empty field applies only to the head tested here." WITH "The revision quotes the hash and keeps the upstream result for an empty field. Only the tested head returns `!` for that case."
- REPLACE "The RPM build of this repository needs the Qubes builder's `Makefile.vars`, so no RPM was built. The file was copied." WITH "The RPM build requires the Qubes builder's `Makefile.vars`, so the test copied the file instead."
- REPLACE "Two Salt states that set up disposable templates take the user for one command from the qubes group, and they go wrong when that group has no member or more than one." WITH "Two Salt states for disposable templates choose the wrong command user when the qubes group has zero or multiple members."
- DELETE "This was found by reading the code."
- REPLACE "Neither state was applied. Only the render was tested." WITH "Both states were rendered but not applied."
- REPLACE "This change was not sent upstream. It stays in this tracker as a policy consistency change, for three reasons:" WITH "This policy consistency change stays in the tracker for three reasons:"
- DELETE "Writing that narrower policy is what this change does, as a policy choice."
- REPLACE "The change also takes a choice away." WITH "There is a trade-off."
- DELETE "Tested with real Salt state rendering, `qubes-policy-lint`, `FilePolicy`, and `qrexec-policy-exec` on live Qubes OS 4.3.2 `dom0`."

### Reader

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
