# Council FINDINGS-FORUM-GUIDES-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut audit-notes.md: openai/gpt-6.3-astra | 24 cuts applied, 0 not found | - | - | 61 s |
| reader audit-notes.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |
| cut proof-18987-nvidia.md: openai/gpt-6.3-astra | 18 cuts applied, 0 not found | - | - | 221 s |
| reader proof-18987-nvidia.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |
| cut proof-20126-salt.md: openai/gpt-6.3-astra | 22 cuts applied, 0 not found | - | - | 59 s |
| reader proof-20126-salt.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 60 s |
| cut proof-9515-cuda.md: openai/gpt-6.3-astra | 19 cuts applied, 1 not found | - | - | 54 s |
| reader proof-9515-cuda.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |
| cut proof-checks.md: openai/gpt-6.3-astra | 26 cuts applied, 0 not found | - | - | 52 s |
| reader proof-checks.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 46 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## audit-notes.md

Cut text: `/srv/lanes/council/FINDINGS-FORUM-GUIDES-A2/round-1/cut-audit-notes.md` (24 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Three of the ten guides cause real trouble, and none of the three problems is a security issue under the Qubes OS threat model." WITH "Three of the ten guides have problems. None qualifies as a security issue under the Qubes OS threat model."
- REPLACE "The audit that found the three problems also reproduced them, in a private Qubes OS 4.3.2 lab, on 13 December." WITH "The audit reproduced all three problems in a private Qubes OS 4.3.2 lab on 13 December."
- REPLACE "The log files of that run were lost before this page was written. The results quoted here come from the reports written the same day (see Records)." WITH "The logs were lost. Results come from the reports written that day (see Records)."
- REPLACE "The seven other guides held up in the steps that were checked." WITH "The checked steps in the other seven guides held up."
- REPLACE "reproduced in the audit run with a benign stand-in package; a documentation gap, no attacker shown" WITH "reproduced with a benign stand-in package; documentation gap, no attacker shown"
- REPLACE "If sys-backup ran before that, which section 3.3 does, qubesd keeps its allow-all rules until qubesd and the qube both restart." WITH "If sys-backup ran earlier, as in section 3.3, qubesd keeps its allow-all rules until both restart."
- REPLACE "reproduced in the audit run in six flows; the method of the guide, not a Qubes bug" WITH "reproduced in six flows; a guide error, not a Qubes bug"
- DELETE "The RAM limit the patch worked around was fixed in Qubes OS in January 2024."
- REPLACE "reproduced in the audit run; reliability only" WITH "reproduced; reliability only"
- REPLACE "The tags are the estimate of this page. No separate priority judge ran, because nothing here is filed anywhere." WITH "The tags are estimates. Nothing was filed, so no separate priority review ran."
- DELETE "The guide opens no path that Qubes OS closes."
- REPLACE "It leaves out which path the reader opens, while its own" WITH "The RPM Fusion section omits the warning, but the"
- REPLACE "The guide promises a restriction that only arrives at the next reboot." WITH "The promised restriction takes effect only at the next reboot."
- REPLACE "The disk writes of the qube use dom0 RAM until the tmpfs fills (1,018 MiB in the lab), then fail inside the qube." WITH "The qube's disk writes use dom0 RAM until the tmpfs fills (1,018 MiB in the lab), then fail inside the qube."
- REPLACE "Keeping sys-usb up is what the tip is for; the cost is that it can't be stopped the normal way. The other tip changes nothing." WITH "The restart is intentional. The login tip has no effect."
- REPLACE "They read the qube name from a window property that the GUI daemon of dom0 sets, so a qube can't redirect them to another qube." WITH "They read the qube name from a window property set by dom0's GUI daemon, so a qube can't redirect them to another qube."
- REPLACE "The review covered each first post and any later post the author marks as current. It also covered linked steps that are part of the method: the automation script of the gaming guide, the Qubes-Community page the CUDA guide links, and the article the Flatpak guide links." WITH "The review covered each first post, later posts the author marks as current, and linked instructions: the gaming guide's automation script, the CUDA guide's Qubes-Community page and the Flatpak guide's linked article."
- REPLACE "The [checks record][p00] lists the lab settings that differ from a default install. None of them touches the three findings." WITH "The [checks record][p00] lists the lab's nondefault settings. None affects the three findings."
- REPLACE "Whether dom0 had the newest packages from the `security-testing` repository was not checked." WITH "The audit didn't check whether dom0 had the latest `security-testing` packages."
- REPLACE "Each finding has a proof folder with the scripts of its run and the small output files that survived. The log files of the run are gone." WITH "Each proof folder contains the scripts and surviving small output files."
- REPLACE "The lab was removed on 13 December when the audit ended, and the host that held the copies of its logs was rebuilt on 16 December, before this page was written." WITH "The lab was removed when the audit ended on 13 December. The host holding the log copies was rebuilt on 16 December, before this page was written."
- REPLACE "Every result quoted on these pages comes from the reports written on 13 December from those logs." WITH "All quoted results come from the 13 December reports based on those logs."
- REPLACE "Each proof page lists the steps and the expected output, so anyone with a Qubes OS 4.3.2 system can check the results." WITH "Each proof page gives the steps and expected output for checking the results on Qubes OS 4.3.2."
- REPLACE "The three findings and the observations are published here only." WITH "Only this tracker carries the findings and observations."

### Reader

1. The audit checked ten popular Qubes Forum guides against Qubes OS 4.3.2 and found three problems. It explains why none qualifies as a security issue under the Qubes threat model and records what the lab tested, what it missed and what evidence survives.

2. Readers following the Nvidia guide can give an untrusted build qube control of dom0 without realizing it. Readers following the Salt guide can leave sys-backup unrestricted until reboot despite configuring firewall rules. Readers applying the CUDA guide's linked patch can prevent every HVM from starting, including sys-net and sys-usb.

3. The change documents the findings, links the surviving evidence and gives readers steps to check the results. It doesn't fix the guides or change Qubes OS. Nobody has notified the authors.

4. The Nvidia installation requires an explicit trust decision, qubesd behaves as designed, and the CUDA failure affects availability. The report therefore treats all three as guide problems and leaves notification to the user.

5. I'd check whether the surviving scripts and outputs support each finding, especially the claim that every HVM fails to start. With the original logs gone and no independent verification, I'd want a fresh reproduction before relying on that claim. I'd also ask what “until both restart” means in the Salt finding, why the title implies all ten guides change privileged components, and whether `MODELS_REVIEW` will be replaced before merging.

6. I would have skimmed these sentences:

   - “Only the CUDA guide still points to a stubdomain change.”
   - “The tags are estimates.”
   - “Nothing was filed, so no separate priority review ran.”
   - “Those are the VPN and net qube guides, the MAC address and Whonix pointer guides, the audio qube guide, the Kali template, the arkenfox, dark mode and archlinux-minimal guides, and the live mode guide.”
   - “The VirtualBox guide wasn't part of this audit.”
   - “The lab was removed when the audit ended on 13 December.”
   - “The host holding the log copies was rebuilt on 16 December, before this page was written.”
   - “Forum guides have no issue tracker, the forum account belongs to the user, and the agents never post there.”
   - “Only this tracker carries the findings and observations.”

7. There is no “Testing and verification” section to open. I'd open the three proof links because the original logs are gone, and I want to see which results I can independently check against surviving evidence.

## proof-18987-nvidia.md

Cut text: `/srv/lanes/council/FINDINGS-FORUM-GUIDES-A2/round-1/cut-proof-18987-nvidia.md` (18 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The RPM Fusion section of the Nvidia driver guide has dom0 install packages built in an app qube, and dom0 installs them unsigned" WITH "Nvidia driver guide: dom0 accepts unsigned RPM Fusion packages built in an app qube"
- REPLACE "who follow its RPM Fusion section hand control of dom0 to the qube they build the packages in. The section doesn't tell them." WITH "who follow its RPM Fusion section give the build qube control of dom0 without warning."
- REPLACE "It has the reader build the driver packages on a Fedora system, which it says can be a Qubes app qube." WITH "The guide suggests building the drivers on Fedora, including in an app qube."
- REPLACE "This is a documentation gap, not a Qubes OS bug. It isn't a security issue under the Qubes OS threat model either: the reader runs the install, and copying files into dom0 is their own trust decision." WITH "This is a documentation gap, not a Qubes OS bug or a security issue under its threat model. The reader chooses to trust the files and install them in dom0."
- REPLACE "The page is here so the user can decide whether to tell the authors of the guide. Nobody posted to the forum." WITH "The user decides whether to notify the guide's authors. Nobody posted to the forum."
- REPLACE "A benign stand-in package took the place of the driver packages: a package called u30-marker, built outside dom0, unsigned, whose only install script writes one marker file (`u30-marker.spec`)." WITH "The test used `u30-marker`, a benign unsigned package built outside dom0. Its only install script writes one marker file (`u30-marker.spec`)."
- REPLACE "The results below are quoted from the report written on 13 December 2026 from the output of the two runs. The output files themselves are gone (see Records)." WITH "The table quotes the 13 December 2026 report. The original logs are gone (see Records)."
- REPLACE "Every Qubes and Fedora repository file in dom0 sets `gpgcheck=1`, and only a local file skips the check." WITH "All Qubes and Fedora repository files in dom0 set `gpgcheck=1`. Only local files skip the check."
- REPLACE "The guide's own build steps target Fedora 18 and driver 260.19, and they weren't run." WITH "The guide's Fedora 18 and driver 260.19 build steps weren't run."
- REPLACE "The test qube had a lab prefix in its name. The scripts here show it as `test-build`, and placeholders replace lab host names and addresses." WITH "The scripts omit the lab prefix from `test-build` and replace lab host names and addresses with placeholders."
- REPLACE "In dom0, list installed packages that carry no signature at all:" WITH "In dom0, list unsigned installed packages:"
- REPLACE "The first suggestion of the guide, `sudo qubes-dom0-update kernel-latest`, installs a signed Qubes package." WITH "The guide first suggests `sudo qubes-dom0-update kernel-latest`, which installs a signed Qubes package."
- REPLACE "The GRUB line, a separate observation" WITH "The GRUB line"
- REPLACE "A system where someone added that option by hand to the first line would lose it." WITH "The replacement would drop that option if added manually to the first line."
- REPLACE "Only the generated configurations were compared." WITH "Only generated configurations were compared."
- REPLACE "The USB-stick transfer the guide suggests. The lab virtual machine has no USB controller. A USB stick makes dom0 mount a filesystem from the device, which is a second trust step the guide doesn't mention." WITH "USB transfer. The lab VM lacks a USB controller. Mounting the stick's filesystem in dom0 adds a trust step the guide doesn't mention."
- DELETE "The output files of the two runs are not here."
- REPLACE "The results above are quoted from the report written on 13 December from those logs, and the steps under" WITH "The 13 December report quotes those logs. The steps under"

### Reader

1. The Nvidia installation guide tells readers to install packages built in an app qube into dom0 without explaining that they must trust the build qube. A test on Qubes OS 4.3.2 showed that an unsigned local package could run its installation script as root in dom0.

2. Readers following the RPM Fusion instructions could give a compromised build qube control of dom0. The guide warns about untrusted files elsewhere, but omits that warning from this section. The ordinary installation command failed in the test; the installation succeeded with repositories disabled.

3. The page documents the missing warning, the test results, a check for unsigned installed packages and alternatives to installing the proprietary driver in dom0. It also documents a separate problem with the suggested GRUB configuration. No change to Qubes OS or the forum guide is reported.

4. The author treats this as a documentation gap because the reader explicitly chooses to install the files in dom0. A harmless stand-in package demonstrates what the installer permits without requiring a working Nvidia driver.

5. I'd ask for a fresh run with preserved logs, given that the original logs are gone and nobody independently verified the result. I'd also ask whether the opening claim should distinguish the guide's failing command from the successful modified command, whether the package check reliably identifies unsigned packages, and whether the GRUB finding belongs on a separate page.

6. I skimmed or would have skipped these sentences:

   - “The user decides whether to notify the guide's authors.”
   - “Nobody posted to the forum.”
   - “No result depends on timing or memory, so KSM doesn't affect it.”
   - “The scripts omit the lab prefix from `test-build` and replace lab host names and addresses with placeholders.”
   - “A reader who follows the guide will probably disable that repository or run the install inside `qubes-dom0-update`, which is why the second run turns the repositories off.”
   - “The lab was removed on 13 December when the audit ended, and the host that held the copies of its logs was rebuilt on 16 December.”
   - “The 13 December report quotes those logs.”
   - “Models used: finding and lab reproduction by Claude Opus 5.5, no independent verification, text of this page by Claude Fable 5.1.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” fold in the rendered text. If there were one, I'd open it to check why the guide's command failed, what changed in the successful run and what evidence survives.

## proof-20126-salt.md

Cut text: `/srv/lanes/council/FINDINGS-FORUM-GUIDES-A2/round-1/cut-proof-20126-salt.md` (22 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The Salt beginner's guide writes the sys-backup firewall rules into a file, and they stay off until qubesd and the qube restart" WITH "Salt beginner's guide: sys-backup's firewall rules can stay off until qubesd and the qube restart"
- REPLACE "On a system where sys-backup already ran, that restriction doesn't arrive until the next reboot, and until then sys-backup reaches any host." WITH "If sys-backup already ran, it can reach any host until the next reboot."
- DELETE "qubesd reads that file once, the first time it needs the rules of the qube after qubesd started."
- REPLACE "A reader who followed section 3.3 first has already run sys-backup, so qubesd keeps the allow-all rules until both qubesd and the qube restart." WITH "Section 3.3 starts sys-backup, so following it first leaves the allow-all rules in effect until both qubesd and the qube restart."
- REPLACE "This is the method of the guide, not a Qubes OS bug." WITH "The problem is in the guide, not Qubes OS."
- REPLACE "The page is here so the user can decide whether to tell the authors of the guide." WITH "The user decides whether to notify the guide's authors."
- REPLACE "The states of section 3.3 and 3.4 ran with `qubesctl` on Qubes OS 4.3.2, with a different test qube for each flow." WITH "Each flow ran the guide's states with `qubesctl` on a separate Qubes OS 4.3.2 test qube."
- REPLACE "After each step, three things were read. The rules qubesd holds come from `qvm-firewall <qube> list`. The rules in sys-firewall come from QubesDB. Whether the qube reaches `https://www.qubes-os.org/`, which the rules should drop, comes from `curl` inside the qube." WITH "After each step, `qvm-firewall <qube> list` showed qubesd's rules and QubesDB showed sys-firewall's rules. Inside the qube, `curl` checked a site the rules should block."
- REPLACE "The results below are quoted from the report written on 13 December 2026 from the output of the runs. The output files themselves are gone (see Records)." WITH "The results come from the 13 December 2026 report. The original logs are gone (see Records)."
- REPLACE "Why: qubesd creates the rule set of a qube in memory the first time something needs it, and loads the file then. Starting the qube needs it, and so does listing the rules." WITH "qubesd loads the file into memory the first time it needs the qube's rules, including when starting the qube or listing its rules."
- REPLACE "The reload call of the Admin API only re-announces the rules already in memory." WITH "The Admin API reload only resends the cached rules."
- REPLACE "A new qubesd process reads the file again, but it pushes no rules to qubes that are already running, which is the fourth row." WITH "Restarting qubesd reloads the file but doesn't push rules to running qubes."
- REPLACE "The code paths are quoted, as installed in dom0, in the interactive checks file of the [checks record](../forum__guides__top10-dom0-xen-policy-checks/README.md)." WITH "The [checks record](../forum__guides__top10-dom0-xen-policy-checks/README.md) quotes the installed dom0 code in its interactive checks file."
- DELETE "Template debian-13-xfce."
- REPLACE "One test qube per flow instead of `sys-backup`. The qubes had a lab prefix in their names, and the scripts here show them with the prefix `test-` (`test-sba` for scenario A, and so on)." WITH "Each flow used a separate qube instead of `sys-backup`. The scripts replace the lab prefix with `test-` (`test-sba` for scenario A)."
- REPLACE "The dom0 package state and the Wyng install state were left out, because they don't touch the firewall." WITH "The tests omitted the dom0 package and Wyng install states because neither affects the firewall."
- REPLACE "Apply the section 3.3 state of the guide, which creates the qube and starts it." WITH "Apply section 3.3's state to create and start the qube."
- REPLACE "Apply the section 3.4 state of the guide, which writes the rules file." WITH "Apply section 3.4's state to write the rules file."
- DELETE "`t2-salt-firewall.sh` holds the exact states and checks of scenarios A, B and C. `t2b-salt-firewall-clean.sh` repeats scenario B on a qube that nothing queried between the two states."
- REPLACE "To set the rules through qubesd, replace the file state in the backup state file of the guide with the Salt firewall state, in the form that scenario C ran:" WITH "In the guide's backup state file, replace the file state with the Salt firewall state tested in scenario C. This sets the rules through qubesd:"
- REPLACE "The output files of the runs, the Salt output and the result of the cache check are not here." WITH "The run logs, Salt output and cache check result are unavailable."
- REPLACE "The results above are quoted from the report written on 13 December from those logs, and the steps under "How to reproduce" give the expected output on any Qubes OS 4.3.2 system." WITH "The 13 December report quotes those logs. The reproduction steps give the expected output on any Qubes OS 4.3.2 system."

### Reader

1. The Qubes Salt Beginner's Guide can leave the backup qube with unrestricted network access even though its firewall configuration file contains restrictive rules. The page explains why this happens, reports test results and shows how to apply the rules correctly.

2. Users who follow section 3.3 before section 3.4 start `sys-backup` before installing its firewall rules. The qube can then reach any host despite the intended restriction to cloud storage. Restarting the qube alone or reloading the firewall doesn't fix it.

3. The page recommends replacing the Salt file state with `qvm.firewall` and provides a command-line alternative. It doesn't change Qubes OS or the original forum guide.

4. qubesd caches firewall rules and doesn't watch the configuration file. The Salt firewall state updates the rules through qubesd, so they take effect immediately.

5. I'd ask for a link to the 13 December report or a fresh run with preserved logs. I'd also check whether the command-line alternative was tested, whether the guide still contains the affected instructions, and why the absence of an attacker is enough to dismiss the security implications of an unenforced network restriction.

6. I would have skimmed or skipped these sentences:

   - “The user decides whether to notify the guide's authors.”
   - “Nobody posted to the forum.”
   - “`rpm -V` reported the qubesd package unchanged apart from Python caches, and `pyc-check.py` showed that those caches match the packaged sources.”
   - “The scripts replace the lab prefix with `test-` (`test-sba` for scenario A).”
   - “Placeholders replace lab host names and addresses.”
   - “It inherits the archive swap described in [advisory 55](../../advisories/02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md).”
   - “The guide runs Wyng unattended through `qubesctl` without showing its output, so the one-line notice Wyng prints for an unencrypted archive wouldn't be seen.”
   - “That was read in the guide, not run.”
   - “The lab was removed on 13 December when the audit ended, and the host that held the copies of its logs was rebuilt on 16 December.”

7. There is no “Testing and verification” fold in the rendered text. I'd open one if it contained the original evidence or an independent reproduction. The visible results table already explains the reported behavior well.

## proof-9515-cuda.md

Cut text: `/srv/lanes/council/FINDINGS-FORUM-GUIDES-A2/round-1/cut-proof-9515-cuda.md` (19 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "who follow its first step on Qubes OS 4.3.2 end up with a system where no HVM starts. That includes sys-net and sys-usb." WITH "who follow its first step on Qubes OS 4.3.2 can't start any HVM, including sys-net and sys-usb."
- REPLACE "The R4.1 version of that page unpacks the stubdomain root filesystem that xen-hvm-stubdom-linux ships and inserts into its `init` a line that reads the name of the qube from xenstore." WITH "The R4.1 instructions unpack the stubdomain root filesystem from xen-hvm-stubdom-linux and add a line to `init` that reads the qube's name from xenstore."
- REPLACE "Then it repacks the archive and moves it over the packaged file, without a backup." WITH "They then repack the archive and overwrite the packaged file without a backup."
- REPLACE "The link in the guide to the Qubes-Community page now returns 404, which limits how many readers still find the patch." WITH "The guide's Qubes-Community link now returns 404, so fewer readers find the patch."
- REPLACE "The current versions of the forum's gaming guide ([topic 19000](https://forum.qubes-os.org/t/19000)) and of the article it builds on no longer carry it." WITH "Neither the forum's gaming guide ([topic 19000](https://forum.qubes-os.org/t/19000)) nor its source article still carries the patch."
- REPLACE "The page is here so the user can decide whether to tell the authors of the guide." WITH "The user decides whether to notify the guide's authors."
- REPLACE "The patch was applied exactly as the Qubes-Community page writes it. `stubdom-r41-snippet.sh` is the inserted text, taken from the repository history of that page." WITH "The test applied the Qubes-Community patch verbatim. `stubdom-r41-snippet.sh` contains the inserted text from the page's repository history."
- DELETE "Then two HVMs were started, the file was put back, and an HVM was started again."
- REPLACE "The results below are quoted from the report written on 13 December 2026 from the output of the runs. Two rows name the file in this folder that holds their result. The other output files are gone (see Records)." WITH "The table quotes the 13 December 2026 report based on the run logs. Two rows name surviving output files. The rest are lost (see Records)."
- REPLACE "The anchor line the patch inserts before, in the shipped `init` (xen-hvm-stubdom-linux 4.3.4)" WITH "Patch insertion point in the shipped `init` (xen-hvm-stubdom-linux 4.3.4)"
- REPLACE "sys-net and sys-usb were not restarted with the patched file, because that would have cut the network of the lab. They boot through the same stubdomain `init`." WITH "Restarting sys-net and sys-usb with the patch would have cut the lab's network, so neither was restarted. Both use the same stubdomain `init`."
- DELETE "The per-qube route doesn't reach the goal of the guide either."
- REPLACE "Passing the same QEMU option through the `qemu-extra-args` feature of core-admin reached QEMU on the stock root filesystem, but the 3,700 MB test HVM then printed nothing." WITH "On the stock root filesystem, core-admin's `qemu-extra-args` passed the same option to QEMU, but the 3,700 MB test HVM printed nothing."
- REPLACE "The second run gave them 3,700 MB of RAM. The first run asked for 4,000 MB, which the lab couldn't give, so its HVM starts failed on memory. Its patch steps and `rpm -V` lines are still valid, and the second run repeats everything." WITH "The first run's HVM starts failed because the lab couldn't provide 4,000 MB of RAM. Its patch steps and `rpm -V` results remain valid. The second run repeated everything with 3,700 MB."
- REPLACE "The test qubes had a lab prefix in their names. The files here show them as `gpu_test` and `test-hvm`, and placeholders replace lab host names and addresses." WITH "The files omit the lab prefix from `gpu_test` and `test-hvm` and replace lab host names and addresses with placeholders."
- REPLACE "A root-level comparison of the guest memory map with and without `qemu-extra-args`. It was planned as `t4c-e820.sh` and cancelled after the hang. The script is here, its run isn't." WITH "A root-level comparison of the guest memory map with and without `qemu-extra-args`. The hang led to its cancellation. The unrun script is `t4c-e820.sh`."
- REPLACE "What `qvm-start` printed for the `gpu_test` start with the patched file" WITH "`qvm-start` output for `gpu_test` with the patched file"
- REPLACE "What `qvm-start` printed for the last `test-hvm` start, the one with `qemu-extra-args` (the script wrote each `test-hvm` start to the same file, so the earlier starts are not here)" WITH "`qvm-start` output for the last `test-hvm` start, with `qemu-extra-args`. Each start overwrote the previous output."
- REPLACE "The log files of the two runs and the console logs of the stubdomain and the guest are not here." WITH "Both run logs and the stubdomain and guest console logs are missing."

### Reader

1. An old workaround linked from the CUDA passthrough guide prevents HVMs from starting on Qubes OS 4.3.2. The page documents the failure, explains why the workaround is obsolete and tells affected users how to recover.

2. Anyone who follows the old R4.1 instructions on Qubes OS 4.3.2 changes the shared stubdomain filesystem. Every HVM then fails to start, potentially leaving the user without networking or USB access.

3. The change adds a report with reproduction steps, diagnostic checks, recovery instructions and the surviving test evidence. It doesn't change Qubes OS or the forum guide.

4. Qubes already fixed the original RAM limitation in Xen. Restoring the packaged filesystem removes the obsolete workaround without introducing another one.

5. I'd ask for a fresh run with preserved logs showing both HVMs failing and then starting normally after restoration, without extra QEMU arguments. The surviving evidence doesn't establish that full sequence. I'd also ask whether the recovery procedure without a backup was tested, and whether the claim about the cause of the separate QEMU hang is justified given the cancelled memory-map comparison.

6. I skimmed or would have skipped these sentences:

   - "The user decides whether to notify the guide's authors."
   - "Nobody posted to the forum."
   - "The table quotes the 13 December 2026 report based on the run logs."
   - "Two rows name surviving output files."
   - "The rest are lost (see Records)."
   - "Its guest console stayed at 0 lines from the boot at 16:47:47 until it was killed at 16:53:04, while its CPU time kept rising: 86.7 s at 16:49:26, 194.1 s at 16:52:03, 222.8 s at 16:52:40 (`hang-evidence.txt`)."
   - "The files omit the lab prefix from `gpu_test` and `test-hvm` and replace lab host names and addresses with placeholders."
   - "The R4.0 variant of the community patch names files that no longer exist on 4.3, so it fails at its first copy command."
   - "The lab was removed on 13 December when the audit ended, and the host that held the copies of its logs was rebuilt on 16 December."

7. Yes, if there were one. The rendered page has no "Testing and verification" fold. I'd look there for direct evidence of the failure and a successful recovery, especially because the original console logs are missing.

## proof-checks.md

Cut text: `/srv/lanes/council/FINDINGS-FORUM-GUIDES-A2/round-1/cut-proof-checks.md` (26 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Lab checks of the forum guide steps that held up, and the baseline of the lab" WITH "Forum guide steps that held up and the lab baseline"
- REPLACE "This folder holds the record behind the" WITH "This folder documents the"
- REPLACE "It covers the steps that were checked and found clean, the observations that aren't findings, and the state of the lab before any test." WITH "It covers clean checks, other observations and the lab baseline."
- REPLACE "The three findings of that audit have their own folders:" WITH "The three findings have separate folders:"
- REPLACE "The results below are quoted from the reports written on 13 December 2026 from the output of the runs, except where a file in this folder holds the result itself." WITH "Unless a file here contains the result, the table quotes the reports written on 13 December 2026 from the test output."
- REPLACE "The log files of the runs are gone (see Records)." WITH "The run logs are gone (see Records)."
- REPLACE "The whole-value `GRUB_CMDLINE_LINUX` of the guide, applied to a copy of `/etc/default/grub`, and the generated configuration compared with the one from appending the options" WITH "Compared the configurations generated by replacing `GRUB_CMDLINE_LINUX` as shown in the guide and by appending the options to a copy of `/etc/default/grub`"
- REPLACE "The automation script the guide links, run against the `lspci` output of the lab" WITH "The linked automation script run against the lab's `lspci` output"
- REPLACE "The first script of the guide, run verbatim as the dom0 user" WITH "The guide's first script run verbatim as the dom0 user"
- REPLACE "dom0 swap is off during the run and still off after the cleanup of the script." WITH "dom0 swap stays off during the run and after cleanup."
- REPLACE "The disk writes of the qube use dom0 RAM up to the tmpfs size, 1,018 MiB, and then fail inside the qube." WITH "The qube's disk writes use dom0 RAM up to the 1,018 MiB tmpfs limit, then fail inside the qube."
- REPLACE "The five rules of the `waydroid-firewall.service` unit of the guide, on an emulated Waydroid bridge in a debian-13-xfce qube" WITH "The guide's five `waydroid-firewall.service` rules on an emulated Waydroid bridge in a debian-13-xfce qube"
- REPLACE "a connection from the net qube to the container timed out the same way with and without them, and the Internet access of the container worked in every state." WITH "a connection from the net qube to the container timed out with or without the rules. The container had Internet access in every state."
- REPLACE "After `qvm-shutdown sys-usb`, the units started sys-usb again 42 seconds later." WITH "The units restarted sys-usb 42 seconds after `qvm-shutdown sys-usb`."
- REPLACE "`interactive-checks.txt` records the checks that were run by hand, with their commands and output. It is the one record of those checks that survived in full." WITH "`interactive-checks.txt` is the only complete surviving record of the manual checks, including commands and output."
- REPLACE "They also cover the line in the Salt management code that copies `/srv` into management disposables, and the installed pciback script." WITH "They also cover the Salt code that copies `/srv` into management disposables and the installed pciback script."
- REPLACE "The rest is the state of the upstream checkouts used for source claims, the GitHub data on qubes-issues#4321, and the link checks on the pages the guides hand off to." WITH "The file also records the upstream checkouts used for source claims, GitHub data on qubes-issues#4321 and checks of links to external pages."
- REPLACE "The lab differed from a default install in a few settings, none of which touches a finding." WITH "These differences from a default install affect no finding."
- REPLACE "Scatter-gather offload was off on the interface of the net qube, because the nested network card loses forwarded HTTPS otherwise." WITH "Scatter-gather offload was disabled on the net qube's interface because the nested network card otherwise loses forwarded HTTPS."
- REPLACE "The test qubes had a lab prefix in their names, which the files here show as `test-`." WITH "The files show the test qubes' lab prefix as `test-`."
- DELETE "The lab was destroyed when the audit ended."
- REPLACE "A tmpfs size above the free memory of dom0, which the TODO note in the RAM qube script mentions." WITH "A tmpfs larger than dom0's free memory, as noted in the RAM qube script's TODO."
- REPLACE "Bare metal, and a run without KSM." WITH "Bare metal or runs without KSM."
- REPLACE "The RAM qube script, verbatim, the harness around it (a stubbed `notify-send`, because there is no desktop session over the console of the lab), and what the script printed" WITH "The verbatim RAM qube script, its harness and its output. The harness stubbed `notify-send` because the lab console has no desktop session."
- REPLACE "The log files of the runs, the baseline and the teardown are not here." WITH "The run, baseline and teardown logs are missing."
- DELETE "The results above are quoted from the reports written on 13 December from those logs."

### Reader

1. This is the evidence page for an audit of popular Qubes forum guides that change privileged parts of the system. It records which steps worked, which had unexpected results, and what evidence survives from the lab. The three main findings are documented separately.

2. Users following the Nvidia guide can lose boot options, although the resulting configuration wasn't boot-tested. The gaming guide's automation fails to hide or attach the PCI device, the CUDA guide's misspelled reset option is silently ignored, and RAM-backed qubes encounter write failures when their storage fills. The Waydroid firewall and login-time tips had no observed benefit in the tested setup.

3. It documents the checks, lab configuration, limitations and surviving evidence. It doesn't change Qubes or the guides themselves.

4. The original logs are missing, so the page distinguishes results supported by surviving files from observations taken from the December 13 reports. Keeping the three main findings separate makes this page useful as a reference for the other checks.

5. I'd ask for links to the December 13 reports supporting observations whose output is missing. I'd also check why the baseline script is described as a record of baseline facts when the baseline log is gone, and what supports the claim that the lab differences affected no finding.

6. I would have skimmed these sentences:

   - “It covers clean checks, other observations and the lab baseline.”
   - “They also cover the Salt code that copies `/srv` into management disposables and the installed pciback script.”
   - “The file also records the upstream checkouts used for source claims, GitHub data on qubes-issues#4321 and checks of links to external pages.”
   - “The files show the test qubes' lab prefix as `test-`.”
   - “Placeholders replace lab host names and addresses.”

7. There is no “Testing and verification” fold in the rendered text. If there were one, I'd open it to see which results I could independently check against surviving output, particularly given the missing logs.
