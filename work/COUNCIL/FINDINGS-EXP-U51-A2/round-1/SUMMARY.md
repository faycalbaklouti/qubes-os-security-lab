# Council FINDINGS-EXP-U51-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-pages.patch: openai/gpt-6.3-astra | 42 cuts applied, 0 not found | - | - | 90 s |
| reader docs-pages.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 68 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-pages.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U51-A2/round-1/cut-docs-pages.patch` (42 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The [test record of the fix][proof] has the runs, scripts and logs of the main bug, the [revert record][revert] those of the revert, and the [audit notes][notes] the rest of the audit." WITH "See the [fix tests][proof] and [revert tests][revert] for scripts and logs, and the [audit notes][notes] for the other findings."
- REPLACE "The Salt formula for the GUI domain gives the qube its Admin API rights by adding lines to include files of the qrexec policy in dom0." WITH "The GUI domain's Salt formula grants Admin API rights through qrexec policy include files in dom0."
- REPLACE "The state of both files without lines was tested only as the result of the fix, not after a deletion by hand." WITH "Removing the lines from both files was tested only with the fix, not by hand."
- REPLACE "The test record installed five packages on one Qubes OS 4.3.2 system:" WITH "Five packages were tested on one Qubes OS 4.3.2 system:"
- REPLACE "With the fix, all 15 checks of the script pass, and they include a new `rwx` setup, unchanged runs and other lines in the files." WITH "All 15 checks pass with the fix, including a new `rwx` setup, unchanged runs and other lines in the files."
- REPLACE "To remove what the revert leaves, both labs ran these commands after the revert, and every Admin API call from a later qube with that name was refused:" WITH "Both labs ran these commands after the revert. Every Admin API call from a later qube with that name was refused:"
- DELETE "An earlier pass of this audit had run a first set of pages."
- REPLACE "This pass took eight pages of advanced topics and how-to guides that it had left out," WITH "This pass covered eight advanced topics and how-to pages missed earlier,"
- DELETE "Where the verifier corrected the first report, this page follows the verifier and says so."
- REPLACE "The submission of finding 01 built its fix as RPMs and tested five packages on a third private Qubes OS 4.3.2 system" WITH "The fix for finding 01 was built as RPMs and tested across five packages on a third private Qubes OS 4.3.2 system"
- DELETE "These are the main results:"
- DELETE "Two claims of the page hold there."
- DELETE "These are its logs and scripts."
- REPLACE "The excerpt leaves out two sections of the original log, because neither is evidence for a finding. One counts the models in the finder's transcript, and the other is a style check of a draft text that was never sent." WITH "The excerpt omits two unrelated sections: model counts from the finder's transcript and a style check of an unsent draft."
- REPLACE "This record lists the pages of the Qubes OS documentation and the forum guides that the audit ran or read and found to hold. It has the runs and the checks with no finding, with their logs." WITH "These logs cover Qubes OS documentation and forum guides that the audit ran or read without finding a problem."
- DELETE "The audit wrote six patches for qubes-doc."
- REPLACE "Each log has the script that wrote it under the same name with `.sh`, with two exceptions." WITH "Except for two logs, each script shares its log's name with a `.sh` extension."
- REPLACE "The templates page says that by default a template can reach only the Fedora repositories, and that this is enforced at the firewall qube." WITH "The templates page says the firewall qube restricts templates to Fedora repositories by default."
- REPLACE "The patch applies to qubes-doc `43dfee9c`, and the documentation builds with it without new warnings" WITH "The patch applies to qubes-doc `43dfee9c` and builds without new warnings"
- REPLACE "It was not sent upstream: it fixes documentation and has no security impact." WITH "It stayed in the tracker because the documentation error has no security impact."
- DELETE "The first attempt shows what happens when the target starts with the wrong device."
- REPLACE "Its cleanup used `qvm-pci detach`, which on Qubes OS 4.3 doesn't remove a persistent assignment, and the next step started the target qube." WITH "The first run used `qvm-pci detach`, which leaves persistent assignments on Qubes OS 4.3, then started the target qube."
- REPLACE "changes the section, with 13 lines added and 2 removed." WITH "updates the section."
- DELETE "Must keep working: the main flow of the page with the stick."
- REPLACE "The page on managing qube kernels explains how a qube can boot the kernel installed in its template. The page also says that kernel options are set with `qvm-prefs`." WITH "The VM kernels page describes booting a template's kernel and setting kernel options with `qvm-prefs`."
- DELETE "The rest of the section holds."
- DELETE "The page on managing qube kernels tells readers to install a dom0 package that doesn't exist."
- REPLACE "The command is `sudo qubes-dom0-update pvgrub2-pvh`, and it fails." WITH "`sudo qubes-dom0-update pvgrub2-pvh` fails."
- REPLACE "changes the notes in both sections, with 4 lines added and 6 removed." WITH "corrects both sections."
- DELETE "The wrong command is removed."
- REPLACE "The tool restarts the service qubes of an updated template by default, such as the net, firewall and USB qubes." WITH "The Qubes Update tool restarts an updated template's service qubes by default."
- REPLACE "The command that the page recommends, `qubes-vm-update -T`, restarts nothing unless `--restart` is given." WITH "The recommended `qubes-vm-update -T` restarts nothing without `--restart`."
- REPLACE "So after an update from the command line, those qubes keep running the old root filesystem of their template until their next restart." WITH "Those qubes keep using the template's old root filesystem until they restart."
- REPLACE "When the Salt top file of the USB qube is still enabled, every highstate rewrites the USB input policy in dom0. That throws away what the user chose in Qubes Global Config. The top file is `qvm.sys-usb`." WITH "While the Salt top file `qvm.sys-usb` remains enabled, every highstate overwrites the USB input choices saved by Qubes Global Config in dom0."
- REPLACE "No security impact is claimed, because the user's own command undoes a choice that the user made." WITH "No security impact is claimed because the user's own command resets their choice."
- REPLACE "A forum guide for hardened Firefox profiles in disposables turns a preferences file into code that Firefox ESR runs with full privileges. The guide is [forum topic 11786](https://forum.qubes-os.org/t/11786), and it converts the arkenfox `user.js` into the AutoConfig file `firefox.cfg`." WITH "The [guide to hardened Firefox profiles in disposables](https://forum.qubes-os.org/t/11786) converts the arkenfox `user.js` into the AutoConfig file `firefox.cfg`."
- REPLACE "The stand-in is not the real arkenfox file, and the real file was not reviewed for this note." WITH "The test used a stand-in. The real arkenfox file was not reviewed."
- DELETE "This is a note on a community guide, kept in this tracker."
- DELETE "A forum guide for building a Kali Linux template installs a key that can't verify the Kali repository any more."
- REPLACE "The first run of the log fetched the index without following a redirect, so its `gpgv` lines are not used." WITH "The first run didn't follow a redirect, so its `gpgv` output is excluded."
- REPLACE "The problem is a protection the guide promises, because it can lead a reader to skip a reinstall after a suspected dom0 compromise." WITH "The promised protection could lead a reader to skip a reinstall after a suspected dom0 compromise."
- DELETE "By reading only."

### Reader

1. This is an audit of Qubes OS 4.3.2 documentation and community guides. It reports one security finding, five documentation errors, a conditional USB policy reset and three problems with forum guides. The main finding is that lowering or removing a GUI domain's permissions can leave its old administrative rights in place.

2. Users who set up a GUI domain with the default permissions and later restrict them can get a successful Salt run without the restriction taking effect. A compromised GUI domain can still create qubes and change global settings. Users who remove the GUI domain as documented can also leave those rights available to a later qube with the same name.

3. This change adds an advisory, audit notes and individual test records with links to logs, patches and workarounds. The separately submitted Salt fix removes obsolete permission entries when the formula runs. It doesn't clean up the policy after the documented removal procedure. The five documentation patches remain in the tracker.

4. The Salt formula creates the permission entries, so it is the right place to remove obsolete ones. Correcting the documentation alone would leave existing installations with the wrong permissions. The other documentation fixes stayed in the tracker because the audit prioritizes security fixes and problems users have reported.

5. I would check three things before merging:
   - The findings table says templates can reach only Fedora repositories and calls that finding confirmed. The supporting record says the opposite. Is the table quoting the incorrect documentation or stating the observed result?
   - The advisory says the documented revert removes the qube “and nothing else.” The accompanying record says it also resets GUI assignments. Does the advisory mean that it removes none of the policy files?
   - Do the linked logs and patches support the stated results, including the distinction between the 15 passing checks for the Salt fix and the unresolved removal case? I would also check that the reported test environments and untested cases agree across the pages.

6. I would have skimmed or skipped these sentences, particularly where the same information appears on several pages:

   - “The GUI domain is `sys-gui` or one of its variants.”
   - “The boundary is the Admin API policy in dom0, which the user restricted in pillar.”
   - “The precondition is the opt-in GUI domain, set up with the shipped pillar and then lowered to `ro`, or with the pillar key removed.”
   - “The pages come from the Qubes OS documentation at one commit.”
   - “Its host was overloaded for long stretches.”
   - “The first report covered this change and the revert.”
   - “The verifier refuted that part.”
   - “These are not findings, and nothing was sent for them:”
   - “The excerpt omits two unrelated sections: model counts from the finder's transcript and a style check of an unsent draft.”
   - “The IDs in the patch's example are made up.”
   - “The `-y` was added only to run without a prompt.”
   - “Nothing new was filed for it.”
   - “It was not sent upstream: it fixes documentation and has no security impact.”
   - “This is a note on a community guide, kept in this tracker.”
   - “KSM was on at the host, and nothing here depends on timing or memory.”
   - “Nothing else was changed.”
   - “Written with AI assistance.”

7. Yes. I would want to see the before-and-after results for the permission change and confirm which removal cases remain unresolved. There is no collapsed “Testing and verification” section in the supplied text, so I would follow the advisory's fix and revert test links instead.
