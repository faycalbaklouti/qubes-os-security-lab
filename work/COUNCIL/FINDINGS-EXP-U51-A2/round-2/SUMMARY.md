# Council FINDINGS-EXP-U51-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-pages.patch: openai/gpt-6.3-astra | 62 cuts applied, 3 not found | - | - | 92 s |
| reader docs-pages.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 57 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-pages.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U51-A2/round-2/cut-docs-pages.patch` (62 cuts applied, 3 not found in the text).

### Cuts

- REPLACE "The GUI domain is `sys-gui` or one of its variants." WITH "This affects `sys-gui` and its variants."
- REPLACE "A test on Qubes OS 4.3.2 with the stock package showed it: after the change to `ro`, `sys-gui` created a qube in dom0 and changed a global property, while Salt reported success." WITH "On stock Qubes OS 4.3.2, Salt reported success after the change to `ro`, but `sys-gui` created a qube in dom0 and changed a global property."
- REPLACE "A pillar key, `admin-global-permissions`, decides which include file gets them: the one for global write access or the one for read access." WITH "The `admin-global-permissions` pillar key selects the global write or read include file."
- DELETE "Then the lines of both files stay."
- REPLACE "With the lines left in place, `sys-gui` created a qube in dom0 and changed the global property `stats_interval`." WITH "`sys-gui` created a qube in dom0 and changed `stats_interval`."
- REPLACE "The first lab and the verifier ran the command on `admin-global-rwx`, then applied the state again with `ro`." WITH "Both labs ran the command on `admin-global-rwx` and reapplied the state with `ro`."
- REPLACE "The state adds the lines for the value in pillar and removes those for the other value." WITH "The state keeps only the lines for the permission in pillar."
- REPLACE "After the update, apply the state once more with its pillar enabled, so that it removes the lines left from before." WITH "After updating, reapply the state with its pillar enabled to remove stale lines."
- REPLACE "This needs the user to give a new qube the old name, by hand or with some other tool." WITH "This requires reusing the old name, manually or through another tool."
- REPLACE "That is the audit's one security finding, tagged `sec:low`, and it has [an advisory][adv]." WITH "It is the audit's only [security finding][adv], tagged `sec:low`."
- DELETE "The audit ran Qubes OS documentation pages that touch a boundary as written, and read the forum guides ranked 11 to 31 by views."
- REPLACE "The other pages and guides held, within the limits that [the record of the checks][held] states." WITH "The other pages and guides held within the [tested scope][held]."
- REPLACE "Each page was run as written where it could be, or read where it has nothing to run." WITH "Pages were run as written where possible, otherwise read."
- REPLACE "The forum guides came from the guides category of the Qubes OS forum, sorted by views on 14 December 2026." WITH "The Qubes OS forum guides were ranked by views on 14 December 2026."
- REPLACE "The fix for finding 01 was built as RPMs and tested across five packages on a third private Qubes OS 4.3.2 system ([test record][proof01])." WITH "A third private Qubes OS 4.3.2 system tested five RPMs for finding 01 ([test record][proof01])."
- REPLACE "The Salt formula of the GUI domain adds lines for the current permission to the policy in dom0, but never removes the others." WITH "The GUI domain's Salt formula adds the current permission to dom0's policy without removing old entries."
- REPLACE "The pull request fixes these cases in the formula, and its test record shows 15 of 15 checks passing with it and 11 of 15 failing without it." WITH "The formula fix passes all 15 checks. Without it, 11 fail."
- REPLACE "Inside an HVM USB qube, the `readlink` method of the page finds the address that the controller has in the qube, which belongs to a different device in dom0." WITH "In an HVM USB qube, the page's `readlink` command returns a controller address that belongs to another device in dom0."
- REPLACE "The same tests reproduced the crash of `--restart` together with `--no-progress` on 4.3, which is the open [QubesOS/qubes-issues#9449][i9449], so nothing new was filed." WITH "The tests also reproduced the open [QubesOS/qubes-issues#9449][i9449] crash on 4.3 with `--restart --no-progress`. No new issue was filed."
- REPLACE "While the fix for finding 01 was tested, Salt in dom0 kept rendering its cached copy of a formula file after a test build replaced the file with one of the same modification time." WITH "In finding 01's tests, Salt in dom0 kept rendering a cached formula file after a test build replaced it without changing its modification time."
- REPLACE "The first report proposed a change to the documentation. The fix went into the Salt formula instead, so that change is not published." WITH "The proposed documentation change is unpublished because the fix went into the Salt formula instead."
- REPLACE "The pull request for the advisory's first part doesn't change this. With it, a new setup through the Salt formula removes the old lines. A qube created by hand never runs the formula, so it still gets them." WITH "The pull request removes old lines during a new Salt setup. A manually created qube bypasses the formula and still gets those rights."
- REPLACE "The first lab also ran the lowering case and the hand fix of the advisory, as arms P1 to P3 of [22-gui-arms.log](22-gui-arms.log):" WITH "First lab, arms P1 to P3 of [22-gui-arms.log](22-gui-arms.log):"
- REPLACE "The space after the name in the pattern keeps the lines of the GPU and VNC variants." WITH "The trailing space preserves the GPU and VNC variants' lines."
- REPLACE "A second model family checked every finding of the audit again, on its own Qubes OS 4.3.2 system and with read-only checks elsewhere." WITH "A second model family checked every finding on its own Qubes OS 4.3.2 system and through read-only checks elsewhere."
- REPLACE "It confirmed eight findings, strengthened finding 01, and corrected finding 03, whose claim about default installs it refuted." WITH "It confirmed eight findings, strengthened finding 01 and refuted finding 03's claim about default installs."
- REPLACE "The findings themselves are on the [audit notes page](../../docs/audits/exp-u51-2026-12-14.md)." WITH "See the [audit findings](../../docs/audits/exp-u51-2026-12-14.md)."
- REPLACE "The look at another lab's USB qube is not evidence for finding 02. That qube had only QEMU's emulated USB controller, not a passed-through one." WITH "The other lab's USB qube had only QEMU's emulated controller, so it provides no passthrough evidence for finding 02."
- REPLACE "This record covers the Qubes OS documentation pages and forum guides that the audit ran or read without finding a problem, with the logs of the runs." WITH "These logs cover the documentation recipes and forum guides that passed the audit's checks."
- REPLACE "The run in [70-secondary-storage.log](70-secondary-storage.log) tried to write the header with `pvcreate` inside the qube, which failed because the qube has no such command." WITH "The qube lacked `pvcreate`, so the header write failed in [70-secondary-storage.log](70-secondary-storage.log)."
- REPLACE "So on Btrfs, the devices file is the only thing that keeps dom0 from the qube's header." WITH "On Btrfs, only the devices file keeps dom0 from using the qube's header."
- REPLACE "These guides were read on 14 December 2026. The audit ran nothing in them, except one command line of the multiboot guide, checked on a Linux host." WITH "The guides were read on 14 December 2026. Only one multiboot command ran, on a Linux host."
- REPLACE "The five that fix the pages of the findings are in their proof folders, and none was sent upstream." WITH "Five are in the findings' proof folders. None was sent upstream."
- REPLACE "On Qubes OS 4.3.2, a template has no net qube at all, so no firewall qube is involved." WITH "On Qubes OS 4.3.2, templates have no net qube, so no firewall qube is involved."
- REPLACE "It says that templates have no network access by default, that the package manager downloads through the updates proxy, and that the proxy doesn't limit which servers can be reached." WITH "It distinguishes the default lack of direct network access from unrestricted downloads through the updates proxy."
- REPLACE "In the test, that device was dom0's own console device, and `qvm-pci` accepted it without a warning." WITH "In the test, `qvm-pci` accepted dom0's console device without warning."
- REPLACE "The target qube stayed halted, and every assignment was removed again with `qvm-device pci unassign`." WITH "The target stayed halted, and `qvm-device pci unassign` removed each assignment."
- REPLACE "On real hardware, the address found inside the qube belongs to some other dom0 device, or to none. Which device that is depends on the machine." WITH "On real hardware, the address may identify another dom0 device or none, depending on the machine."
- REPLACE "The main flow of the page still works: the stick was listed, attached to the target, seen there, and gone from it after the detach" WITH "The stick was listed, attached, visible in the target and gone after detach"
- DELETE "The VM kernels page explains how a qube can boot the kernel of its template, and how to set kernel options in dom0."
- REPLACE "For a qube that boots its own kernel, dom0 passes no kernel command line at all." WITH "dom0 passes no command line to a qube that boots its own kernel."
- REPLACE "Arms 2 and 2b of [86-kernel-cmdline.log](86-kernel-cmdline.log) were set-up mistakes, kept as they ran. Arm 2 edited a `GRUB_CMDLINE_LINUX` line that the template doesn't have. Arm 2b used `grubby`, which the template doesn't have either." WITH "In [86-kernel-cmdline.log](86-kernel-cmdline.log), arm 2 assumed a `GRUB_CMDLINE_LINUX` line and arm 2b assumed `grubby`. The template had neither."
- REPLACE "Then they show how to add an option in a Fedora template, with the two commands of arm P." WITH "They give arm P's two commands for adding a Fedora kernel option."
- DELETE "The page on managing qube kernels names a dom0 package that doesn't exist."
- DELETE "Its notes for PV mode also name the PVH boot loader."
- REPLACE "The repository metadata of Qubes OS 4.3 and Fedora 41 agrees, fetched on 14 December 2026" WITH "Qubes OS 4.3 and Fedora 41 metadata confirmed this on 14 December 2026"
- REPLACE "So after a command-line update, the service qubes keep using the template's old root filesystem until they restart." WITH "Service qubes keep using the template's old root filesystem until they restart."
- REPLACE "Each arm records the Xen domain ID of the service qube and whether its root volume is outdated. A new ID means the qube was restarted." WITH "Each arm records the service qube's Xen domain ID and root volume status. A changed ID shows a restart."
- DELETE "The patch below recommends plain `--restart`, which arm P shows working."
- REPLACE "While the Salt top file of the USB qube remains enabled, every highstate overwrites the USB input choices saved by Qubes Global Config in dom0. That top file is `qvm.sys-usb`." WITH "While the `qvm.sys-usb` Salt top file remains enabled, every highstate overwrites the USB input choices saved by Qubes Global Config in dom0."
- DELETE "That is wrong."
- REPLACE "The source for the corrected precondition is" WITH "The corrected precondition follows from"
- REPLACE "The arkenfox file, a `user.js`, only sets preferences." WITH "The original `user.js` only sets preferences."
- REPLACE "The point is the trust the guide adds without saying so: whoever controls the downloaded file can run code in Firefox, not only set preferences." WITH "The guide doesn't warn that whoever controls the download can run Firefox code, not just set preferences."
- DELETE "The test used a stand-in."
- REPLACE "The same key fetched from another keyserver is the 2012 key, and Kali's archive has been signed with a newer key since April 2025." WITH "Another keyserver returns the 2012 key, but Kali has signed its archive with a newer key since April 2025."
- REPLACE "The risk is what a reader does next, such as marking the repository as trusted to make the error go away." WITH "A reader might mark the repository as trusted to bypass the error."
- REPLACE "The verifier repeated every step on another host and got the same results" WITH "The verifier reproduced every result on another host"
- REPLACE "The guide's own text and its script show that this doesn't hold for an attacker with root in dom0." WITH "The guide and script contradict that claim for an attacker with root in dom0."
- REPLACE "The storage of the qubes stays persistent, and the disk below the root filesystem of dom0 is only mounted read-only, which root can change." WITH "Qube storage persists, and root can remount the disk beneath dom0's root filesystem read-write."
- DELETE "The only assumption is the one the sentence makes, an attacker with root in dom0."
- REPLACE "So the live modes do keep accidental changes to dom0's root filesystem from persisting, and qubes in the `varlibqubes` pool do lose their changes at shutdown." WITH "Live modes discard accidental changes to dom0's root filesystem. Qubes in the `varlibqubes` pool lose their changes at shutdown."

### Reader

1. This is an audit of Qubes OS documentation and community guides. Its main finding is that `sys-gui` can retain administrative rights after the user restricts or removes it. The remaining findings cover misleading instructions, unexpected configuration changes and incorrect assumptions about what the guides protect against.

2. Users who lower their GUI domain's permissions can unknowingly leave it able to create qubes and change global settings in dom0. Users who remove it can leave those rights available to a later qube with the same name. Other readers risk assigning the wrong PCI device, losing kernel hardening settings, leaving service qubes on outdated software or following instructions that fail.

3. It adds an advisory, an audit report and supporting evidence for ten findings. It documents a tested Salt fix for permission changes, a separate workaround for removal, five documentation patches and suggested corrections to community guides. The changes shown here don't themselves install the Salt fix.

4. Salt owns the policy entries, so correcting the formula makes subsequent runs remove obsolete permissions. That doesn't cover manually recreating a removed qube, which is why the removal case needs separate treatment. The non-security documentation corrections stay in the tracker because maintainers asked to prioritize problems users have reported.

5. Before merging, I'd check:

   - Does the linked Salt fix cover every permission transition the advisory claims? The instructions about disabling the pillar top and reapplying the state with it enabled need clarification.
   - Is there a separate upstream report planned for the removal case? The existing PR explicitly leaves it unresolved.
   - Do the linked scripts, logs and five published patches exist at the referenced paths? They aren't in this diff.
   - Does the kernel evidence establish that AppArmor and SELinux protection was actually lost, or only that dom0's requested command-line options were absent?
   - Does the Firefox test establish the claimed privilege level, or only that JavaScript executed and created a file?
   - Can the suggested Kali correction and the USB instructions for multiple identical controllers be verified? The recorded tests don't cover those cases.

6. I skimmed these sentences, particularly where they recur across the proof pages:

   - “The rest of the labs:”
   - “Of ranks 11 to 30, an earlier pass had read seven, and five network guides are in the forum NetVM guides audit.”
   - “This pass read the other eight, and rank 31, which was rank 30 the day before.”
   - “The excerpt omits two unrelated sections: model counts from the finder's transcript and a style check of an unsent draft.”
   - “Except for two logs, each script shares its log's name with a `.sh` extension.”
   - “The patch applies to qubes-doc `43dfee9c` and builds without new warnings ([sphinx-check.log](../QubesOS__qubes-doc__recipes-that-held/sphinx-check.log)).”
   - “It stayed in the tracker because the documentation error has no security impact.”
   - “KSM was on at the host, and nothing here depends on timing or memory.”
   - “KSM was on at the host of both systems, and nothing here depends on timing or memory.”
   - “Nothing here depends on timing or memory.”
   - “Test qube names and work paths were replaced with neutral ones, such as `test-...` and `<workdir>`.”
   - “Nothing else was changed.”
   - “The guide was read on 14 December 2026, when it was rank 18 of the forum's guides by views (14,086 views).”
   - “Its first post was last edited on 22 January 2023.”
   - “The guide was read on 14 December 2026, when it was rank 17 of the forum's guides by views (15,242 views).”
   - “Its first post was last edited on 15 August 2023.”
   - “The guide was then rank 27 of the forum's guides by views (12,000 views).”
   - “Its first post was last edited on 19 September 2026.”
   - “Models used: finding and patch by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5, review of the text by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. Yes, if it were present. I'd want to see the before-and-after results for the Salt fix and confirm which cases remain unresolved. There is no “Testing and verification” fold in the supplied text. The evidence is spread across the advisory, audit notes and individual proof pages.
