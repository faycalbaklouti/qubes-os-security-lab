# Council FINDINGS-EXP-U51-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-pages.patch: openai/gpt-6.3-astra | 40 cuts applied, 3 not found | - | - | 79 s |
| reader docs-pages.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 58 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-pages.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U51-A2/round-3/cut-docs-pages.patch` (40 cuts applied, 3 not found in the text).

### Cuts

- REPLACE "A test on Qubes OS 4.3.2 with the stock package showed this: Salt reported success after the change to `ro`, but `sys-gui` created a qube in dom0 and changed a global property." WITH "On stock Qubes OS 4.3.2, Salt reported success after the change to `ro`, but `sys-gui` created a qube in dom0 and changed a global property."
- REPLACE "The documented way to remove the GUI domain leaves the same policy in dom0." WITH "The documented removal leaves the same policy in dom0."
- REPLACE "Live on three private Qubes OS 4.3.2 systems, each in a KVM virtual machine: the finder's, the verifier's, and the system of the fix's test record, with five packages." WITH "Three private Qubes OS 4.3.2 systems in KVM: the finder's, the verifier's and a third testing five packages."
- REPLACE "But the state only adds the lines for the current value and never removes the others." WITH "The state adds the current lines without removing the old ones."
- REPLACE "Those two were checked as policy decisions only, in the [verifier's runs][ver]." WITH "The [verifier][ver] checked only the policy decisions for those two."
- REPLACE "With the fix, the state adds the lines for the permission in pillar and removes the ones it wrote for the other permission." WITH "The fixed state adds the configured permission's lines and removes those it wrote for the other permission."
- REPLACE "The revert sets the GUI qube of the qubes back to dom0 and removes the qube" WITH "The revert restores dom0 as the GUI domain and removes `sys-gui`"
- REPLACE "One side effect of Salt was narrowed by the verifier, and three forum guides have problems a reader should know about." WITH "The verifier narrowed one Salt finding. Three forum guides also have problems."
- REPLACE "Pages were run as written where possible, otherwise read." WITH "Pages were run as written when possible, otherwise read."
- REPLACE "A private Qubes OS 4.3.2 system in a KVM virtual machine ran the pages as written." WITH "A private Qubes OS 4.3.2 system in KVM ran the pages as written."
- REPLACE "In the test, `qvm-pci` accepted the address of dom0's console device, and a start of the target took that device from dom0." WITH "In the test, `qvm-pci` accepted dom0's console address. Starting the target took the device from dom0."
- REPLACE "Each patch applies to qubes-doc `43dfee9c`, and the documentation builds with it without new warnings." WITH "Each patch applies to qubes-doc `43dfee9c` and builds without new warnings."
- REPLACE "[The record of the checks][held] lists each page and guide with what was run or read." WITH "[The record][held] lists what was run or read for each page and guide."
- DELETE "In two labs, a plain app qube created with that name after the revert created a qube in dom0, and in the second lab it also changed a global property."
- REPLACE "This is the second part of the advisory" WITH "This is part two of"
- REPLACE "The first part, rights that stay after they are lowered, has its own test record in" WITH "For rights retained after a downgrade, see"
- REPLACE "The pull request for the first part removes old lines during a new Salt setup." WITH "The pull request removes stale lines during a new Salt setup."
- REPLACE "A prototype change to the Salt formula, written by the verifier to check where a fix belongs. It is not the change that was sent upstream, which has [its own test record][fix]." WITH "The verifier's prototype tested where the fix belongs. The upstream change has [a separate test record][fix]."
- REPLACE "The USB qube of the other lab had only the emulated controller of QEMU, so it gives no passthrough evidence for finding 02. The evidence for finding 02 is the passthrough run in [its own folder](../QubesOS__qubes-doc__usb-controller-address/README.md)." WITH "The other lab's USB qube had only QEMU's emulated controller. See [finding 02](../QubesOS__qubes-doc__usb-controller-address/README.md) for the passthrough run."
- DELETE "This record covers the documentation recipes and forum guides that passed the audit's checks, with the logs of the runs."
- REPLACE "The findings of the same audit, and why each page was in scope, are on the [audit notes page](../../docs/audits/exp-u51-2026-12-14.md)." WITH "The [audit notes](../../docs/audits/exp-u51-2026-12-14.md) explain the findings and why each page was in scope."
- DELETE "That is our earlier report below."
- REPLACE "Two more points come from how dnf works and were not tested here." WITH "Two dnf behaviors were not tested here."
- REPLACE "The verifier repeated the check on its own lab." WITH "The verifier repeated the check independently."
- REPLACE "Each arm only assigned the device. The target stayed halted, and `qvm-device pci unassign` removed each assignment." WITH "Each arm assigned the device without starting the target, then removed the assignment with `qvm-device pci unassign`."
- REPLACE "The verifier read the logs and the page again and agreed." WITH "The verifier confirmed the logs against the page."
- REPLACE "The top of the page gives an example of setting options from dom0" WITH "The page shows how to set options from dom0"
- DELETE "The patched and reverted arms are in [88-kernel-cmdline-patched.log](88-kernel-cmdline-patched.log)."
- DELETE "The page on managing qube kernels names a dom0 package that doesn't exist."
- REPLACE "The verifier repeated both points on its own lab and from the repository metadata" WITH "The verifier confirmed both points in its lab and the repository metadata"
- REPLACE "On the shared lab, `--targets` replaced the page's `-T`. With `-T`, the run would have updated every template there and restarted the service qubes of other users of that lab." WITH "The shared lab used `--targets` instead of `-T` to avoid updating every template and restarting other users' service qubes."
- REPLACE "While the Salt top file of the USB qube remains enabled, every highstate overwrites the USB input choices saved by Qubes Global Config in dom0. That top file is `qvm.sys-usb`." WITH "While the USB qube's Salt top file `qvm.sys-usb` remains enabled, every highstate overwrites the USB input choices saved by Qubes Global Config in dom0."
- REPLACE "The top stays enabled in two cases:" WITH "The top stays enabled when:"
- REPLACE "A file `autoconfig.js` then points Firefox ESR at `firefox.cfg`." WITH "`autoconfig.js` then points Firefox ESR at `firefox.cfg`."
- REPLACE "The real arkenfox file was not reviewed." WITH "The actual arkenfox file wasn't reviewed."
- REPLACE "It fetches the archive key from `keys.openpgp.org` and installs it in the template, and today that step exports an empty key file." WITH "It fetches the archive key from `keys.openpgp.org` for the template, but that step now exports an empty file."
- REPLACE "The guide warns, correctly, that adding repositories extends trust to their providers." WITH "The guide correctly warns that adding repositories extends trust to their providers."
- DELETE "The guide and script contradict that claim for an attacker with root in dom0."
- REPLACE "Each point follows from the guide's text or from the script" WITH "Sources: the guide and"
- DELETE "The live modes don't stop a deliberate attacker who has root in dom0."

### Reader

1. This is an audit of Qubes OS documentation and community guides. It reports ten findings, including one security issue: the GUI domain retains administrative rights after the user reduces its permissions or removes it. The other findings concern incorrect instructions, unexpected behaviour and overstated protections.

2. Users who set up `sys-gui` with the default permissions and later switch to read-only can still have a GUI domain capable of creating qubes and changing global properties in dom0. Removing the GUI domain as documented also leaves those rights available to a new qube with the same name. Other users following the audited instructions can assign the wrong PCI device, leave service qubes running outdated software or lose kernel options they expected to keep.

3. This change adds an advisory, audit notes and supporting test records. It documents how to check for and remove stale permissions, links the separate Salt fix and records five tested documentation patches. It doesn't itself change Qubes OS or its official documentation.

4. The Salt formula creates the stale permissions, so correcting it addresses the cause rather than asking users to clean up after every permission change. The separate removal problem remains unresolved because creating a qube manually doesn't run the formula. The non-security findings stay in the tracker because maintainers asked contributors to prioritise problems users have reported.

5. I'd check three things before merging:
   - Do all the linked logs, scripts and patches exist in the resulting tree? In particular, the advisory's 15-check result depends on a separate proof page.
   - Does the evidence support “Every Admin API call from a later qube with that name was then refused,” or only the calls exercised in the tests?
   - Why hasn't the removal problem been reported upstream alongside the permission downgrade? It survives the proposed fix and has been reproduced independently.

6. I would have skimmed these sentences, particularly where they repeat information from the advisory or earlier proof pages:

   > The boundary is the Admin API policy in dom0, which the user restricted in pillar.

   > The precondition is the opt-in GUI domain, set up with the shipped pillar and then lowered to `ro`, or with the pillar key removed.

   > The verifier narrowed one Salt finding.

   > Three forum guides also have problems.

   > The other pages and guides held within the [tested scope][held].

   > This pass read the other eight, and rank 31, which was rank 30 the day before.

   > The excerpt omits two unrelated sections: model counts from the finder's transcript and a style check of an unsent draft.

   > The proposed documentation change is unpublished because the fix went into the Salt formula instead.

   > Each patch applies to qubes-doc `43dfee9c` and builds without new warnings.

   > It stayed in the tracker because the documentation error has no security impact.

   > Nothing here depends on timing or memory.

   > Nothing else was changed.

   > Written with AI assistance.

   I also skimmed the repeated model credits and virtual machine boot identifiers after the first occurrence.

7. Yes, to check the evidence for the permission downgrade and the remaining removal problem. There is no section titled “Testing and verification” in the supplied text, though. I'd follow the advisory's two test-record links instead.
