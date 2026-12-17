# Council FINDINGS-ENTRY-POINTS-20261217, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 53 cuts applied, 0 not found | - | - | 92 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-ENTRY-POINTS-20261217/round-2/cut-docs.patch` (53 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An attacker who controls a GUI domain with limited rights can assign dom0's PCI devices to the qubes it displays, and to itself. It can also change the settings of those qubes." WITH "An attacker controlling a limited GUI domain can assign dom0's PCI devices to itself and the qubes it displays, and change those qubes' settings."
- REPLACE "The same assignment works when the pillar sets the key to `ro`, a setting that the [GUI domain page][guidoc] offers." WITH "The same assignment works with `ro`, an option on the [GUI domain page][guidoc]."
- REPLACE "Whether `ro` should limit the local rights too is an open question for the maintainers." WITH "The maintainers haven't decided whether `ro` should also limit local rights."
- REPLACE "the GUI domain is opt-in, the limited setups are opt-in on top of it, and the attacker first needs control of the GUI domain, which already shows and controls the windows of the qubes it displays." WITH "both the GUI domain and its limited settings are opt-in. The attacker must already control the GUI domain, which controls the displayed windows."
- REPLACE "Upstream `main` (`e0836d54`) has the same lines, by source reading." WITH "Source review found the same lines on `main` (`e0836d54`)."
- REPLACE "See the [proof page][proof] for the scripts and logs, and the [audit notes][notes] for the other findings of that day." WITH "See the [scripts and logs][proof] and [that day's other findings][notes]."
- REPLACE "The GUI domain's Salt formula grants Admin API rights through qrexec policy include files in dom0." WITH "The GUI domain's Salt formula grants Admin API rights through dom0's qrexec policy files."
- REPLACE "But the lines for `admin-local-rwx` are written in every mode, for the GUI domain itself and for every qube it displays" WITH "Every mode grants `admin-local-rwx` to the GUI domain for itself and every qube it displays"
- REPLACE "The default Admin API policy sends every device call to that file, assigning and attaching included. So do the calls that change a qube's properties, features, volumes and firewall." WITH "The default Admin API policy uses that file for all device calls, including assignment and attachment, and for changes to properties, features, volumes and firewall."
- REPLACE "The throwaway qube `test-gui` used the installed formula's policy and displayed `work`:" WITH "The test qube `test-gui` displayed `work` under the installed formula's policy:"
- REPLACE "`work` never started, so no device was passed through, and what a qube can do with a dom0 device it controls was not tested." WITH "`work` never started, so neither passthrough nor use of the device was tested."
- REPLACE "The space after the name keeps out the lines of the GPU and VNC variants." WITH "The trailing space excludes the GPU and VNC variants."
- REPLACE "For those, use `sys-gui-gpu` or `sys-gui-vnc`, with their pillar files in the same directory." WITH "For those, use `sys-gui-gpu` or `sys-gui-vnc` and the corresponding pillar file."
- REPLACE "The test restored the include files and added the two lines instead of running these exact commands." WITH "The test restored the files and added the lines, without running these exact commands."
- REPLACE "No GUI session ran with this change, so other tools in the GUI domain may stop working as well." WITH "No GUI session was tested, so other GUI domain tools may also fail."
- REPLACE "The next run of the formula adds the two lines to `admin-local-rwx` again, so run the first command again after each run." WITH "The formula restores both `admin-local-rwx` lines, so repeat the first command after each run."
- REPLACE "The formula would have to give a limited GUI domain a smaller set of local rights, and which set is the maintainers' decision." WITH "The maintainers must decide which local rights the formula should remove in limited mode."
- DELETE "The control run shows that `admin-local-ro` alone also blocks shutting qubes down."
- REPLACE "Six audits listed every place where a qube, or a compromised system qube, hands data to code that Qubes OS trusts." WITH "Six audits listed where qubes, including compromised system qubes, pass data to trusted Qubes OS code."
- DELETE "That covers the qrexec services, the GUI, audio and input code, Xen, the qubesd handlers for data that a qube controls, the Admin API, and the update path into dom0 with its kernels."
- REPLACE "They found 377 entry points. 231 of them had an earlier review in this audit's records, and 132 others were reviewed now." WITH "Of 377 entry points, 231 had a recorded review and 132 others were reviewed this time."
- REPLACE "Two security findings came out, both rated low." WITH "Both security findings were rated low."
- DELETE "The rest are bugs without security impact, reports this audit had filed before, and claims that the verification pass refuted."
- REPLACE "Each area had an initial review and a verification pass that tried to refute every claim. Verification of the GUI, audio and input area was still under way when this page was written." WITH "Each initial review was followed by an attempt to refute every claim. Verification of GUI, audio and input was still under way."
- REPLACE "source reading, found by the verification pass" WITH "source review only"
- REPLACE "An earlier review counted only if the records showed a line-level code review, a test or a trace." WITH "Earlier reviews counted only with a recorded line-by-line review, test or trace."
- REPLACE "Each area's list came from the default policy files, the Salt states, the services installed in a real 4.3.2 dom0 and the code on both branches." WITH "The lists came from default policies, Salt states, services installed in a 4.3.2 dom0 and code on both branches."
- REPLACE "Every entry point was matched against this audit's earlier records, and each one without a record was read line by line." WITH "Reviewers checked earlier records and read each undocumented entry point line by line."
- REPLACE "The cause is the Salt macro for `sys-gui` and its variants. In every mode, it adds the domain to `admin-local-rwx` for itself and for every qube it displays, and every device call goes to that file." WITH "In every mode, the Salt macro for `sys-gui` and its variants grants `admin-local-rwx` for the domain itself and every qube it displays. All device calls use that file."
- REPLACE "On bare-metal Qubes OS 4.3.2 with the stock packages, dom0 accepted an assignment of one of its PCI devices to a displayed qube and saved it." WITH "On stock Qubes OS 4.3.2 on bare metal, dom0 accepted and saved a PCI device assignment to a displayed qube."
- REPLACE "That crosses the isolation between qubes, though only the domid and the time cross, and no names or data." WITH "This breaks qube isolation but reveals only the domid and time, not names or data."
- REPLACE "Both passes used the same model family. Review by another family is pending." WITH "Both passes used one model family; another family's review is pending."
- DELETE "None crosses a Qubes security boundary."
- REPLACE "From the qube's next start on, its GUI daemon then uses the qrexec clipboard." WITH "From the next start, its GUI daemon uses the qrexec clipboard."
- REPLACE "When the user then presses Ctrl+Shift+C or Ctrl+Shift+V in one of the qube's windows, its GUI daemon takes `/run/qubes/appviewer.lock`." WITH "When the user presses Ctrl+Shift+C or Ctrl+Shift+V in that qube, its GUI daemon takes `/run/qubes/appviewer.lock`."
- REPLACE "It affects availability only, so it is `bug:low`, and killing the qube ends it." WITH "This is `bug:low`: only availability suffers, and killing the qube ends the stall."
- REPLACE "The dom0 panel shows windows that don't fit in an overflow menu, and grouped windows in a group menu." WITH "The dom0 panel lists excess windows in its overflow menu and grouped windows in its group menu."
- REPLACE "For a window that is active or asks for attention, xfce4-panel 4.18 wraps the title in bold markup and parses the result as Pango markup. It doesn't escape the title, which the qube chose." WITH "For active windows or those requesting attention, xfce4-panel 4.18 wraps the qube's unescaped title in bold tags and parses it as Pango markup."
- REPLACE "The group menu, the Window Menu plugin, which has the same code and the same fix, and a GUI domain were not tested." WITH "The group menu, the Window Menu plugin and a GUI domain were untested. The plugin shares the code and fix."
- REPLACE "Smaller notes from this area, all from source reading:" WITH "Other source findings:"
- REPLACE "No new bugs came out of this area. These notes were already known or have no effect:" WITH "No new bugs: these were known or had no effect."
- REPLACE "Both are clean: the first reads nothing from the caller, and the second accepts only a number from 0 to 100." WITH "The first reads nothing from the caller; the second accepts only a number from 0 to 100."
- REPLACE "Smaller notes from the Xen review:" WITH "Other Xen findings:"
- REPLACE "The file goes into the qube's app menu directory, under the home directory of the dom0 user." WITH "The file goes in the qube's app menu directory under the dom0 user's home."
- REPLACE "A fix would limit what one qube can store and fetch icons only for entries that become menu entries. It would also delete the icons of entries that are gone, as dom0 already does for their menu files." WITH "A fix would cap storage per qube, fetch icons only for accepted entries and delete stale icons along with their menu files."
- REPLACE "The microphone code in dom0 checks whether the audio qube uses the old microphone services. It also checks the audio qube's net qube for those features." WITH "dom0 checks both the audio qube and its net qube for support for the old microphone services."
- REPLACE "This rests on source reading of both branches, and the shipped 4.3.20 file has the same lines." WITH "Source review found the same code on both branches and in the shipped 4.3.20 file."
- DELETE "A smaller note from this area: "
- REPLACE "The verification pass found that two of those calls pass it to `qrexec-client` without an end-of-options marker." WITH "Two calls pass it to `qrexec-client` without an end-of-options marker."
- REPLACE "When the USB proxy refuses an assignment that carries options, dom0 has already added it to the qube's list. The event that can refuse the assignment fires after the change." WITH "dom0 adds the assignment to the qube's list before firing the event that lets the USB proxy refuse assignments with options."
- REPLACE "Smaller notes from the verification pass: `qubes-check-reboot-required` doesn't list `kernel-612` among the packages that need a reboot." WITH "`qubes-check-reboot-required` omits `kernel-612` from its list of packages requiring a reboot."
- REPLACE "A plain watch on the exact path works, which is what a program in a Linux qube can send, and the verification pass used that." WITH "Verification used a plain watch on the exact path, which a Linux qube can send."
- REPLACE "These entry points had no earlier line-by-line review, and they hold up." WITH "These entry points had no earlier line-by-line review."

### Reader

1. This documents a review of 377 entry points into trusted Qubes OS components. It reports two low-severity security findings, several functional bugs and the claims that didn't survive verification. A separate advisory explains the GUI domain finding and a workaround.

2. On Qubes OS 4.3.2, a compromised GUI domain configured with limited rights can still assign dom0's PCI devices to itself and the qubes it displays, and change their settings. The default configuration already grants those rights by design. On the 4.4 development build, any qube can learn when unrelated qubes shut down and see their domain IDs.

3. The change adds the audit report and advisory 92. The advisory explains how to check the configuration and restrict local permissions, at the cost of losing some management functions. It doesn't change Qubes OS itself.

4. The local permissions are independent of the global setting, so restricting global access alone doesn't solve the problem. The workaround demonstrates that read-only local permissions prevent the assignment, but maintainers still need to decide which operations a limited GUI domain should retain.

5. I'd check four things before merging:
   - Does the workaround work as written in a real GUI session, and which ordinary operations stop working?
   - Should the affected-configuration check distinguish `ro` from an omitted key, given that the intended local rights for `ro` are unsettled?
   - Why does the results table describe both panel menus as demonstrated live when the detailed account says the group menu was untested?
   - Are the two qrexec services found during verification included in the 377 entry points? Has the independent review of the 4.4 finding finished?

6. I would have skimmed these sentences because they repeat earlier information or describe the review process rather than its results:

   > The setup is opt-in.

   > The boundary is dom0's hardware and the device configuration, which the maintainer said the limited setup should not change.

   > Which local rights a limited GUI domain keeps is for the maintainers to decide.

   > The maintainers must decide which local rights the formula should remove in limited mode.

   > Each initial review was followed by an attempt to refute every claim.

   > The verification pass then checked the claims, reran the live tests where it could and searched the tracker and GitHub for duplicates.

   > These entry points had no earlier line-by-line review.

7. There is no “Testing and verification” section to open. I'd follow the advisory's proof link and open the decisive lines for the 4.4 finding. Those are the two security claims I'd want to check against the recorded results before merging.
