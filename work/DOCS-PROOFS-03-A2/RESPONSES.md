# Responses to the council

Every cut is answered. Taken cuts were applied to the pages by hand, not from the cut patch, and no cut touched a verbatim block. A refused cut would have removed a fact or an attribution, or broken the user's rule that a lead opens with plain English before any file path or code (global rules, item 1), or a style-check rule.

## Round 1

Cut pass and reader: openai/gpt-6.3-astra (actual model as recorded by council.py). Result: clean, the reader restated the lead. 61 cuts.

| # | Page | Cut | Answer |
|---|---|---|---|
| 1 | client 545 | replace "Backup verification accepted two damaged backups on Qubes OS 4.3..." | Refused: the lead names what failed (backup verification) without relying on the title, and 'not a tar file' is the exact condition tested; 'invalid tar archive' would change it. |
| 2 | client 545 | replace "Both full restores gave a qube whose marker file has the sha256 ..." | Taken with changes: shortened, without the stacked possessive. |
| 3 | client 545 | delete "This tests the changes of the PR on 4.3.36, not the exact `main`..." | Taken: Not covered already says the exact `main` head was not installed. |
| 4 | client firewall-zero-prefix-9323 | delete "The same holds the other way round." | Taken: the heading names the reverse case. |
| 5 | client firewall-zero-prefix-9323 | replace "The run of 22 tests is OK, with 14 of them skipped because `scry..." | Taken. |
| 6 | client pool-ephemeral-volatile | replace "Not sent upstream. The fix is correct, but nothing in the Qubes ..." | Taken with changes: shortened, but 'Not sent upstream' stays because it is the status of the fix. |
| 7 | client pool-ephemeral-volatile | replace "The patched run also checks that `qvm-pool add`, `info`, `set` a..." | Taken. |
| 8 | client qvm-device-ls-s-filter | replace "Listing the device assignments of one qube lists the assignments..." | Refused: the user's standing rule is a plain-English first sentence before code; the command follows in the second sentence. |
| 9 | client qvm-device-ls-s-filter | replace "The frontend and backend rows ran with both `qvm-pci` and `qvm-b..." | Taken with changes: without the possessive. |
| 10 | client qvm-device-ls-s-filter | replace "The diff of the output of all 13 commands, stock against the fix..." | Taken with changes: keeping 'between stock and the fix', which says what was compared. |
| 11 | client qvm-device-ls-s-filter, client vm-klass-dom0 | replace "The `main` branch (4.4.x) was tested by unit tests only, not ins..." | Taken. |
| 12 | client qvm-device-ls-s-filter, client vm-klass-dom0 | replace "The full suite has the same 12 failing tests, 11 failures and 1 ..." | Refused: the two sentences hold the same facts with one parenthetical less, which the style check asks for. |
| 13 | client qvm-pool-list-broken-pool | delete "Asking for the broken pool by name still fails, as before." | Taken: the result table shows `qvm-pool info test-zfs` failing on both packages. |
| 14 | client qvm-pool-list-broken-pool | replace "The broken pool is a real one: a ZFS pool that was exported whil..." | Taken with changes: shortened, but 'real' stays: the pool was not simulated, which matters for a proof. |
| 15 | client qvm-template-regular-files | replace "The attacker is whoever produces a template package that the use..." | Taken with changes: 'template package' stays so the attacker grounds name the input exactly. |
| 16 | client qvm-template-regular-files | replace "The third package is a normal one: a split `root.img` tar in 17 ..." | Taken. |
| 17 | client template-download-overrun | replace "The original lead had two more parts, a negative `dlsize` and sw..." | Taken with changes: shortened, but it still says these were parts of the original finding, so a reader arriving from an old link finds them. |
| 18 | client template-download-overrun | delete "The announced size was 8388608 bytes." | Taken: the paragraph above gives `dlsize=8388608`. |
| 19 | client vm-klass-dom0 | replace "Removing two qubes in one command crashes with a traceback when ..." | Taken with changes: second half taken; the first sentence stays in plain words (user rule: plain English before code). |
| 20 | linux 250 | replace "The feed is the output with `--just-print-progress`, which the u..." | Taken with changes: shortened; 'The feed is' keeps the link between the lead's word and the option. |
| 21 | linux 250 | replace "In the logs template A is the one whose name ends in `-upd`, and..." | Taken with changes: shortened further. |
| 22 | linux 251 | replace "When the kernel command line has two options that hide PCI devic..." | Refused: plain-English first sentence (user rule); the option is named once, in the second sentence. |
| 23 | linux 253 | replace "The grant pool of dom0 is limited to 1024 pages, the Linux defau..." | Taken. |
| 24 | linux 253 | replace "Its reason for the change was that stalled calls from dom0 to th..." | Refused: the sentence attributes the reason to the PR, and the next sentence says the run did not test that scenario; stating it as fact would claim more than was shown. |
| 25 | linux 253 | delete "The test covered the running dom0 only." | Taken: the next sentence says what was not rebuilt or rebooted. |
| 26 | linux 254-keyring | delete "The [Files](#files) section lists them all." | Taken. |
| 27 | linux 254-keyring | replace "The runs below include that draft as a separate arm, so the fix ..." | Taken. |
| 28 | linux 254-keyring | delete "The first table holds the cases the fix is for." | Taken with changes: merged into the next sentence: the framing tells the two tables apart, so it stays in fewer words. |
| 29 | linux 254-keyring | delete "Main's results come from its phase after this commit, as explain..." | Taken: the run-order paragraph says the main results come from the second main phase. |
| 30 | linux 254-keyring | replace "The held draft, installed again after this commit, gave the same..." | Taken. |
| 31 | linux 254-keyring | delete "The second table holds the packages that an update must still ac..." | Taken with changes: merged into the next sentence, for the same reason as cut 28. |
| 32 | linux 254-keyring | replace "How to read the arms: for the security property" | Taken. |
| 33 | linux 255-uki | replace "The tree of the reverted build has no difference from `v4.3.26`:..." | Taken. |
| 34 | linux 255-uki | replace "What this leaves out is Xen's EFI start from the unified image a..." | Taken with changes: in shorter words. |
| 35 | linux 7000-stale-loop-export | replace "A dom0 loop device that was detached stays in the block device l..." | Refused: plain-English first sentence (user rule); the command follows. |
| 36 | linux 7000-stale-loop-export | replace "No pull request of the audit's own was opened, because #246 alre..." | Taken with changes: deleted entirely: the reader would skip it, and the linked review on #246 already shows that the audit sent its results there instead of a pull request. |
| 37 | linux 7000-stale-loop-export | delete "What follows from this:" | Taken. |
| 38 | linux apt-partial-sandbox-perms | replace "In a Debian-based template whose APT cache directory is missing,..." | Taken with changes: second sentence shortened; the first stays in plain words (user rule). The missing path is in 'What the fix does'. |
| 39 | linux apt-partial-sandbox-perms | delete "The archive directory is `/var/cache/apt/archives`." | Taken: 'What the fix does' gives the path. |
| 40 | linux dracut-lvm-system-devices, linux dracut-lvm-system-devices-dom0-built | replace "With the stock dom0 initramfs, a second disk could win the boot ..." | Taken with changes: in both boot records, with 'the root of' so it says what was booted. |
| 41 | linux dracut-lvm-system-devices-dom0-built | replace "A is the run before the change, B the run after it, and C the re..." | Taken. |
| 42 | linux dracut-lvm-system-devices | replace "The kernel command line had these options, next to options for t..." | Taken with changes: shortened; the sentence still introduces the block as the kernel command line. |
| 43 | linux receive-updates-lock | replace "dom0 stops an update transfer from the UpdateVM at 90% of the fr..." | Refused: plain-English first sentence (user rule); the program name follows. |
| 44 | linux vmupdate-agent-archive-cleanup | replace "Every qube that the updater updates leaves a temporary directory..." | Refused: the user's rule puts plain English before any file path; the path is in the second sentence. |
| 45 | linux vmupdate-agent-archive-cleanup | delete "The other parts of the original lead are not new." | Taken with changes: reworded instead of deleted: without it the next sentences read as new findings; 'lead' also read like the page's lead paragraph. |
| 46 | linux xen-efi-install-efibootmgr18 | replace "On a machine whose firmware starts Xen directly, installing a ne..." | Refused: plain-English first sentence (user rule); `xen.efi` and `xen.cfg` follow. |
| 47 | linux xen-efi-install-efibootmgr18 | delete "In detail:" | Taken. |
| 48 | core-admin 1000 | delete "The pull request was revised after this run." | Taken: the next sentence dates the revised commit and its record. |
| 49 | core-admin 1000 | replace "The backup and restore step inside `sadmin.sh` had failed on bot..." | Taken with changes: but it stays the step of the script, not the whole script. |
| 50 | core-admin 1005 | replace "The second head fixes that too, and it is the one that was merge..." | Taken. |
| 51 | core-admin 1005 | delete "The normal template is an ordinary disposable template." | Taken. |
| 52 | core-admin 1005 | delete "The logs number the cases." | Taken. |
| 53 | core-admin 1006-maxmem-latency | delete "None was postponed." | Taken. |
| 54 | core-admin 1006-maxmem-latency | delete "The end-to-end record fits this." | Taken with changes: deleted, and the next sentence names the record so 'Its' doesn't dangle. |
| 55 | core-admin 1006 | replace "Each package ran in two arms, each with one 240 s window, so eac..." | Taken. |
| 56 | core-admin 1006 | replace "In this test the raised maximum was still picked up 2.3 to 2.5 s..." | Taken. |
| 57 | core-admin 1007 | replace "The tar writer of a backup scans each volume for zero blocks bef..." | Taken. |
| 58 | core-admin 1007 | replace "It is kept for completeness, and this run replaces it." | Taken with changes: in plainer words. |
| 59 | core-admin 1010 | delete "In this test dom0 had set the four protected tags, and the filte..." | Refused: it ties this run's result to the reason the PR was withdrawn (the filter also drops tags that dom0 set), which the reader needs to judge the result. |
| 60 | core-admin 1010 | replace "The management qube did not set `tag-created-vm-with` on itself,..." | Taken. |
| 61 | core-admin 1010 | delete "That is also why the PR was withdrawn, as explained above." | Taken. |

Reader, answer 5 (questions before merging):

- #253, which stock commit was built: the page now says that `f2120f69` is the next commit after `a2ff2c3b2864`, changes only `dom0-updates/qubes-dom0-update`, and that neither tree has anything about `xen_gntalloc`, so the stock result is the same for both (checked with `git log` and `git grep` in the upstream clone).
- #255, 'with this PR' although one tested commit never went on the PR: corrected to 'the tested commits' and 'the build of the two tested commits' in the table and in two sentences.
- #1006, 'an update arrives within about 0.1 s of any change' against gaps of up to 4.153 s: the sentence stated an average as a bound. It now gives the mean waits (0.090 s and 0.126 s) and the longest gaps (2.789 s and 4.153 s) from the trace on the same page. The old page had the same sentence.

Reader, answer 6 (sentences the reader would skip):

- 'The record of that version tests it.': kept. It is the link from an old record to the current one, which a reader arriving from an old upstream link needs.
- 'The audit opened no duplicate pull request.': deleted (answer to cut 36).
- 'This list was written before the runs.': kept. It records that the expected results were fixed before the runs, which is part of the evidence.
- 'The logs show the test qubes under longer lab names.' and 'The regression log shows the scratch file pool under a longer lab name.': kept. The prose avoids lab names, so these tell a reader who checks the logs why the names differ.
- 'KSM is not relevant to this test, which doesn't depend on timing or memory.': kept. The workspace rules ask every proof to say where KSM stands, and this record has no KSM reading.
- 'The impact is low.': kept, as the priority judgement of the record.
- 'So neither is submitted.': deleted.

After round 1: cut 40 had made two leads code-first, so they were put back in plain words ('a volume group with the same name as dom0's'), and the new #1006 sentence was split in two. Round 2 judged the text with all of this.

## Round 2

Cut pass and reader: openai/gpt-6.3-astra. Result: clean, the reader restated the lead. 28 cuts.

| # | Page | Cut | Answer |
|---|---|---|---|
| 1 | client 545 | replace "Every verify run that exits 0 ends with `Done.`, the two damaged..." | Taken with changes: shortened; 'with exit 0' stays, because a successful verification of a damaged backup is the bug. |
| 2 | client 545 | replace "The run was live, on bare metal, with a release4.3 port of the P..." | Taken: the lead already says the run was on bare metal. |
| 3 | client firewall-zero-prefix-9323 | replace "The destination of that rule is `::/0`, and the client drops a d..." | Taken with changes: shortened in the same order as the code acts. |
| 4 | client pool-ephemeral-volatile | replace "All four patched packages went in together in one swap, from 16:..." | Taken with changes: shortened; 'afterwards' stays, because the stock packages came back after the tests, not right after the install. |
| 5 | client qvm-device-ls-s-filter | replace "Listing the device assignments of one qube lists the assignments..." | Refused: plain-English first sentence (user rule), as in round 1. |
| 6 | client qvm-pool-list-broken-pool | delete "The broken pool is a real ZFS pool, exported while Qubes still h..." | Taken: the first two setup steps show it. |
| 7 | client qvm-template-regular-files | replace "In the logs, package A, its qube and its scratch file have names..." | Taken. |
| 8 | client template-download-overrun | replace "A template download keeps writing after the size that the Update..." | Taken. |
| 9 | client vm-klass-dom0 | replace "Removing two qubes in one command crashes with a traceback when ..." | Refused: plain-English first sentence (user rule). |
| 10 | linux 251 | replace "When the kernel command line has two options that hide PCI devic..." | Refused: plain-English first sentence (user rule). |
| 11 | linux 253 | replace "Its reason for the change was that stalled calls from dom0 to th..." | Refused: the reason is the PR's, and this run did not test it; stated as fact it would claim more than was shown. |
| 12 | linux 254-keyring | delete "In the 15 command lines of the container check above, the keyrin..." | Taken: the container check section above shows the 15 lines. |
| 13 | linux 254-keyring | delete "In the last arm, S6 and the closing S1 didn't run." | Refused: it names what the next sentences explain; without it the paragraph opens with a time stamp and no subject. |
| 14 | linux 255-uki | replace "Each boot below answers one question: with a second disk that ca..." | Taken with changes: 'in each boot below' keeps the link to the table. |
| 15 | linux 7000-stale-loop-export | replace "A dom0 loop device that was detached stays in the block device l..." | Refused: plain-English first sentence (user rule). |
| 16 | linux apt-partial-sandbox-perms | replace "In a Debian-based template whose APT archive directory is missin..." | Refused: the user's rule puts plain English before any file path. |
| 17 | linux dracut-lvm-system-devices-dom0-built | replace "KSM is not relevant to this test, which doesn't depend on timing..." | Refused: a KSM sentence must say why KSM doesn't matter in terms of timing or memory (style check rule). |
| 18 | linux dracut-lvm-system-devices | replace "In each run the passphrase prompt appeared, and the test runner ..." | Taken with changes: in slightly different words. |
| 19 | linux receive-updates-lock | replace "During the parallel runs `/var/tmp` is a 64 MiB tmpfs, so the 90..." | Taken with changes: 'of the parallel runs' says when the tmpfs was used. |
| 20 | linux vmupdate-agent-archive-cleanup | replace "Every qube that the updater updates leaves a temporary directory..." | Refused: the user's rule puts plain English before any file path. |
| 21 | linux xen-efi-install-efibootmgr18 | replace "On a machine whose firmware starts Xen directly, installing a ne..." | Refused: plain-English first sentence (user rule). |
| 22 | core-admin 1000 | replace "Qubes OS 4.3.2 ran as a KVM guest, with KSM on in the host, whic..." | Taken with changes: shortened, in one sentence so the KSM line keeps its reason. |
| 23 | core-admin 1005 | replace "An unnamed disposable whose start failed, for example for lack o..." | Taken with changes: without the code name in the first sentence; the logs show the names. |
| 24 | core-admin 1005 | delete "The runs were live, on bare metal." | Taken: the lead says the runs were on bare metal. |
| 25 | core-admin 1006-maxmem-latency | replace "The PR cuts this loop, which is its purpose, so far fewer update..." | Taken with changes: without 'deliberately breaks', which the reader would skip, and with the wait sentence tied to the two windows. |
| 26 | core-admin 1006 | replace "The pull request made dom0's memory balancer rebalance far less ..." | Taken with changes: in plain words. |
| 27 | core-admin 1007, core-admin 1010 | delete "The run was live, on bare metal." | Taken: both leads say the run was on bare metal. |
| 28 | core-admin 1010 | replace "With the pull request it got only the normal tag of the five, an..." | Taken with changes: shortened. |

Reader, answer 5:

- #254, accepted and listed as an upgrade versus installed: the lead said 'where dnf installs them'; it now says 'where dnf would install them', because the test shows acceptance and the upgrade listing, not an installation.
- #7000, 'nothing here depends on timing' against the `udevadm settle` change and the forced race: the KSM sentence (added in this rewrite) now says KSM can change timing and memory use but not the device lists checked, and that the one race was forced by pausing udev's queue, not timed.
- Links to current revisions (#545, #546, #255): each points to the record that the PR body links today (GitHub snapshot of 18 Dec 01:29 UTC: 545-rework, 546-r3, 255-no-hostonly), and render_md.py --check found every target.

Reader, answer 6:

- 'This is a usability point, not a functional failure.': kept, as the record's judgement of the scrypt message.
- 'The logs show the test qubes under longer lab names.', 'The regression log shows the scratch file pool under a longer lab name.', 'This list was written before the runs.', 'The impact is low.', the KSM sentence: kept, for the reasons given in round 1.
- 'A is stock, B patched and C the one-disk regression check.': deleted; the table rows say it.
- 'The PR deliberately breaks this loop.': not used; cut 25 was taken without it.
- 'Verdict: this is expected behaviour of the PR, not a bug in `is_balance_req_for_raised_max()`.': kept. It is the conclusion of that record.
- 'At the time of the test it was titled ...': kept. Older links and mails use that title.
- 'Models used: ...' and 'Written with AI assistance.': kept; the disclosure always stays.

After round 2: two sentences that the style check found too long were split (receive-updates-lock, 1006-maxmem-latency). Round 3 judged the text with this.

## Round 3

Cut pass and reader: openai/gpt-6.3-astra. Result: clean, the reader restated the lead. 44 cuts.

| # | Page | Cut | Answer |
|---|---|---|---|
| 1 | client 545 | replace "A backup header with heavy scrypt parameters kept stock 4.3.36 w..." | Taken with changes: shortened; it stays the test's timeout, not one of stock. |
| 2 | client 545 | replace "Every verify run with exit 0 printed `Done.`, including both dam..." | Taken: the lead says both damaged backups ended with `Done.`. |
| 3 | client 545 | replace "So the changes of the PR were ported to v4.3.36 and built as RPM..." | Taken with changes: with 'So', which ties it to the reason before it. |
| 4 | client 545 | replace "The exact `main` head was not installed, because of the dependen..." | Taken: the testing section names the dependencies. |
| 5 | client firewall-zero-prefix-9323 | replace "The client drops the destination `::/0` before it stores the rul..." | Taken. |
| 6 | client pool-ephemeral-volatile | replace "The table gives what `qvm-pool info` prints and what the propert..." | Taken: the column headings name the command and the property. |
| 7 | client qvm-device-ls-s-filter | replace "Listing the device assignments of one qube lists the assignments..." | Refused: plain-English first sentence (user rule). |
| 8 | client qvm-device-ls-s-filter | delete "The qube with the PCI assignment never starts, and the listing o..." | Taken: the Result section says the test qubes never started, and the environment says the listing only reads stored assignments. |
| 9 | client qvm-device-ls-s-filter, client vm-klass-dom0 | replace "The full suite has the same 12 failing tests, 11 failures and 1 ..." | Refused: one parenthetical less than the cut, which the style check asks for. |
| 10 | client qvm-pool-list-broken-pool | replace "Listing the storage pools printed an error and no pool at all on..." | Refused: plain-English first sentence (user rule). |
| 11 | client qvm-pool-list-broken-pool | delete "The run used the `release4.3` RPMs on a KVM guest." | Taken: the testing section says the run used release4.3 RPMs on a KVM guest. |
| 12 | client qvm-template-regular-files | replace "The failing test is `test_010_import_appmenus`, which fails the ..." | Taken. |
| 13 | client template-download-overrun | replace "The finding was then downgraded and not sent upstream. The space..." | Taken: the section below gives both reasons. |
| 14 | client vm-klass-dom0 | replace "Removing two qubes in one command crashes with a traceback when ..." | Refused: plain-English first sentence (user rule). |
| 15 | client vm-klass-dom0 | replace "Both removal commands exit with status 1 before and after, as ex..." | Taken with changes: shortened; 'as expected' stays, because exit 1 is the correct result here, not the cause. |
| 16 | linux 250 | replace "The feed is the `--just-print-progress` output. The base is `a2f..." | Taken: the status paragraph gives both commits. |
| 17 | linux 251 | replace "When the kernel command line has two options that hide PCI devic..." | Refused: plain-English first sentence (user rule). |
| 18 | linux 253 | replace "Its reason for the change was that stalled calls from dom0 to th..." | Refused: the reason is the PR's and was not tested here. |
| 19 | linux 253 | replace "This is a functional test of the limit: it measures no timing an..." | Taken. |
| 20 | linux 254-keyring | replace "Reinstalling the held draft reproduced its first results except ..." | Refused: 'What the cells mean' says what the list is. |
| 21 | linux 254-keyring | delete "In the last arm, S6 and the closing S1 didn't run." | Refused: as in round 2: it names what the next sentences explain. |
| 22 | linux 254-keyring | replace "For the security property (S1, S2, S4 without `--enablerepo`, J1..." | Taken with changes: shortened, keeping what each group of cases is for and without semicolons. |
| 23 | linux 254-keyring | replace "Real hardware: the run used a KVM guest, with KSM on in the oute..." | Taken: the environment section gives KVM and KSM. |
| 24 | linux 255-uki | replace "Every boot ran under BIOS through the normal Qubes GRUB entry, a..." | Taken. |
| 25 | linux 255-uki | replace "The second disk is attached and the option is on the command lin..." | Taken with changes: 'attached' says what the disk was used for. |
| 26 | linux 255-uki | replace "A qube was the first choice, but on this test system one took ov..." | Taken with changes: shortened; it still says why the disk was written from outside. |
| 27 | linux 7000-stale-loop-export | replace "A dom0 loop device that was detached stays in the block device l..." | Refused: plain-English first sentence (user rule). |
| 28 | linux 7000-stale-loop-export | replace "Whether a partition of an image is listed in dom0, by where the ..." | Taken. |
| 29 | linux apt-partial-sandbox-perms | replace "The update upgrades `libunbound8` and `python3-unbound` from 1.2..." | Taken. |
| 30 | linux apt-partial-sandbox-perms | replace "KSM was on in the outer host, and timing doesn't matter, because..." | Refused: a KSM sentence keeps its reason in timing or memory terms (style check rule). |
| 31 | linux dracut-lvm-system-devices-dom0-built | replace "It mounted dom0's encrypted root and ignored the second disk, wh..." | Taken: the lead says what the stock image booted. |
| 32 | linux dracut-lvm-system-devices | delete "The module builds ran in Fedora 41." | Taken: the container section names Fedora 41 and the dracut version. |
| 33 | linux vmupdate-agent-archive-cleanup | replace "Every qube that the updater updates leaves a temporary directory..." | Refused: the user's rule puts plain English before any file path. |
| 34 | linux xen-efi-install-efibootmgr18 | replace "On a machine whose firmware starts Xen directly, installing a ne..." | Refused: plain-English first sentence (user rule). |
| 35 | linux xen-efi-install-efibootmgr18 | delete "The dom0 here is Fedora 41 with the `xen.efi` of Qubes, and the ..." | Taken: the environment section says the same. |
| 36 | core-admin 1000 | replace "A named disposable of a template without firewall rules gets no ..." | Taken. |
| 37 | core-admin 1005 | replace "This test also found a hang in the first head: a normal `qvm-run..." | Taken with changes: only 'and then' shortened; that this test found the hang is in the title and stays in the lead. |
| 38 | core-admin 1005 | delete "Starts from the failing template fail with every package." | Taken: the setup says every start fails, and the tables give each package. |
| 39 | core-admin 1005 | replace "The packages were built as RPMs from the PR branch, which is `re..." | Taken with changes: shortened; 'on release4.3' keeps that release4.3 is the base of the PR branch. |
| 40 | core-admin 1006-maxmem-latency | delete "A raise waits for the next update." | Taken: the lead explains the wait for the next update. |
| 41 | core-admin 1006-maxmem-latency | replace "Verdict: this is expected behaviour of the PR, not a bug in `is_..." | Taken with changes: label removed, subject named. |
| 42 | core-admin 1006 | replace "With the pull request, dom0's memory balancer ran far fewer bala..." | Refused: the lead keeps the result first and the setup second. |
| 43 | core-admin 1007 | replace "The tar writer of the backup ran on two volumes that do not chan..." | Taken with changes: in one sentence, without stacked possessives. |
| 44 | core-admin 1010 | delete "In this test dom0 had set the four protected tags, and the filte..." | Refused: as in round 1: it ties this result to the reason the PR was withdrawn. |

Reader, answer 5:

- #254, R1 said the keyring existed 'during each run' while R4 says `--check-only` creates none: the log shows the keyring during the downgrade and the `-y` run (lines 37 to 39 and 87 to 89 of `logs/e2e-rework-real.log`) and no keyring line for the check-only call in between. R1 now says exactly that. The old page had the same imprecision.
- #254, the lead read as if a package signed with a disabled repository's key was accepted outside an update: that combination was not tested. The lead now states the two shown cases separately (a key of a repository the update didn't enable, which is S2 during an update, and packages sent while no update ran, which is S1 with an R4.3-signed package).
- Links to later revisions and raw logs: render_md.py --check resolved every link on all 26 pages. Files that are not in a folder are named as missing instead of linked (the package listing of 254, the patch of apt-partial-sandbox-perms), and the 1006 page names `rec.py` without a link, because the recorder is only in the folder of the follow-up record.

Reader, answer 6:

- 'Nothing in this path depends on hardware, timing or memory sharing.' and the KSM sentences: kept; they say why a KVM guest with KSM on stands in for the claim.
- 'The audit's open #541 changes another part of `app.py` and doesn't touch these files.': kept; it tells a maintainer that the two open PRs don't conflict.
- The other quoted sentences were answered in rounds 1 and 2 and kept for the same reasons; the disclosure lines always stay.

After round 3: one sentence of cut 43 was split because the style check found it too long. No further round was run: round 3 is the last one councils allow, and it was clean.

