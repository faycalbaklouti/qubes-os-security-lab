# Council FINDINGS-ENTRY-POINTS-20261217, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 25 cuts applied, 0 not found | - | - | 67 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-ENTRY-POINTS-20261217/round-3/cut-docs-prose.patch` (25 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The setup is opt-in. The boundary is dom0's hardware and the device configuration, which the maintainer said the limited setup should not change." WITH "The maintainer said this opt-in setup should not change dom0's hardware or device configuration."
- REPLACE "Live on two bare-metal Qubes OS 4.3.2 systems with the stock packages: all three setups on one, and the steps of the issue as written on the other." WITH "Two bare-metal Qubes OS 4.3.2 systems with stock packages: all three setups on one, the issue's exact steps on the other."
- REPLACE "The Salt formula of the GUI domain grants Admin API rights through the qrexec policy files in dom0." WITH "The GUI domain's Salt formula grants Admin API rights through dom0's qrexec policy."
- REPLACE "The default Admin API policy uses that file for the device calls that change something, such as assigning and attaching, and for changes to properties, features, volumes and firewall." WITH "The default Admin API policy uses that file for device changes, including assignment and attachment, and for changes to properties, features, volumes and firewall rules."
- REPLACE "The test restored the files and added the lines, without running these exact commands." WITH "The test restored the files and added the lines without using these exact commands."
- REPLACE "No fix exists yet, because the maintainers first have to choose which local rights a limited GUI domain keeps." WITH "A fix awaits the maintainers' decision on which local rights a limited GUI domain keeps."
- REPLACE "One security finding came out, rated low:" WITH "The one security finding was rated low:"
- REPLACE "On Qubes OS 4.4, which is still in development, every qube can also see when the other qubes shut down." WITH "On Qubes OS 4.4 development builds, every qube can see when other qubes shut down."
- REPLACE "The verification passes named seven entry points that none of the lists had, among them two opt-in services of a GUI domain and the Window Menu plugin of the panel. They aren't in these counts." WITH "Verification found seven entry points outside these counts, including two opt-in GUI domain services and the panel's Window Menu plugin."
- REPLACE "The device calls that change something use that file." WITH "Device changes use that file."
- REPLACE "The verification pass confirmed it from the source and the logs of the run, and found that a Windows qube, which uses the qrexec clipboard on purpose, can hold the lock in the same way." WITH "Source and log review confirmed the stall. A Windows qube, which uses the qrexec clipboard by design, can hold the same lock."
- REPLACE "The dom0 panel lists excess windows in its overflow menu and grouped windows in its group menu." WITH "The dom0 panel has overflow and group menus."
- REPLACE "The click opened the overflow menu. The full-screen capture taken after it shows the first window's entry styled and the second one as plain text." WITH "The full-screen capture after the click shows the overflow menu with the first entry styled and the second in plain text."
- REPLACE "Only the event that the handler raises is rate-limited." WITH "Only the handler's event is rate-limited."
- REPLACE "The input proxy forwards dom0's keyboard LED changes to the USB qube, by design, to keep the keyboard LEDs in step." WITH "The input proxy deliberately forwards dom0's LED changes to the USB qube to keep the keyboard LEDs in sync."
- REPLACE "The verification pass found two services of an opt-in GUI domain that the list missed, `qubes.PowerSupply` and `qubes.SetBrightness`." WITH "The list missed two opt-in GUI domain services: `qubes.PowerSupply` and `qubes.SetBrightness`."
- REPLACE "The file goes in the app menu directory of the qube, under the home directory of the dom0 user." WITH "The file goes in the qube's app menu directory under the dom0 user's home directory."
- REPLACE "The verification pass repeated it and found that, without the `menu-items` feature, dom0 also keeps a tinted copy of every icon, which doubles the space." WITH "A second run confirmed the result. Without `menu-items`, dom0 also keeps a tinted copy of every icon, doubling storage."
- REPLACE "Another note: a template or standalone qube can request a default user for a boot mode, and that value skips the character check of the `default_user` property." WITH "A template or standalone qube can request a boot mode's default user without the `default_user` character check."
- REPLACE "Found by the verification pass, which read them: the Qubes app menu on the panel, the window action menu and window selector of libwnck, the screensaver packages and the audio plugin of the panel." WITH "Verification also covered the panel's Qubes app menu and audio plugin, libwnck's window action menu and selector, and the screensaver packages."
- REPLACE "Any qube can learn when other qubes shut down, and which domain ID (domid) each had, on Qubes OS R4.4 development builds. It needs no root. A watch program running as the normal user gets a xenstore watch event for each qube that stops, disposables included." WITH "On Qubes OS R4.4 development builds, a normal user in any qube can receive xenstore watch events showing when other qubes stop and their domain IDs (domids), including disposables."
- REPLACE "The events carry only a path and the watch's token, so only domids and times reach the watching qube: no qube names, no xenstore values and no memory contents." WITH "Events carry only a path and the watch's token. They reveal domids and times, not qube names, xenstore values or memory contents."
- REPLACE "The [audit notes of 17 December 2026](../../docs/audits/entry-points-2026-12-17.md) list it with the other results of that day." WITH "See the [audit notes of 17 December 2026](../../docs/audits/entry-points-2026-12-17.md) for the other results."
- REPLACE "A watcher that moves its range forward, to follow more qubes than one range of watches covers." WITH "A watcher that advances its range to follow more qubes."
- REPLACE "The logs and scripts are copies of the runs' own files with two edits." WITH "The logs and scripts have two edits from the originals."

### Reader

1. This documents six audits of how untrusted qubes interact with trusted Qubes OS components. It reports one new low-priority security finding, several functional bugs, and a change in what qubes can learn about other qubes shutting down on 4.4 development builds.

2. Users who configure a GUI domain with limited permissions still give it local write access. A compromised GUI domain can assign dom0's PCI devices to itself or the qubes it displays and change their settings. The tests demonstrated persistent assignment, not actual device use. Separately, on 4.4 development builds, ordinary users in a qube can observe other qubes' shutdown times and domain IDs.

3. It adds an advisory with an affected-system check and a workaround, an audit report covering 377 entry points, and a proof page comparing shutdown notifications on 4.3 and 4.4. It changes no shipped code or policy.

4. The advisory documents the confirmed permissions problem while maintainers decide which local rights a limited GUI domain should retain. The workaround restricts those rights but also prevents some legitimate operations. The shutdown notifications are documented separately because Xen deliberately enabled them and the observed disclosure was limited to lifecycle metadata.

5. Before merging, I'd check:
   - Whether the workaround commands work as printed and whether a real GUI session remains usable afterward. The advisory explicitly says neither was tested.
   - Whether the affected-system check distinguishes an omitted pillar key from `ro` clearly enough, given that the intended local rights for `ro` remain unsettled.
   - Why the audit says no 4.4 system was reachable for audio testing when another section reports live testing on a 4.4 development build.
   - Why the Window Menu plugin appears under “Checked and found clean” when the same paragraph identifies a markup bug in it.
   - Whether the linked proof pages, logs and scripts are present and support the stated results, particularly the distinction between policy decisions and completed operations.

6. I would have skimmed these sentences because they repeat information nearby or describe the review process rather than its results:

   - “In each area, a second pass tried to refute every claim.”
   - “Source and log review confirmed the stall.”
   - “A second run confirmed the result.”
   - “The plugin shares the code and fix.”
   - “The [proof page][p-l1] has the full runs.”
   - “KSM doesn't affect which domains receive watch events.”
   - “Counts come from completed assistant messages in the session transcripts.”

7. No section titled “Testing and verification” appears in the rendered text. I would open the linked proof for the GUI domain finding because the distinction between saving an assignment and actually using a device matters to the security claim. The shutdown notification proof already shows the relevant comparison and controls inline.
