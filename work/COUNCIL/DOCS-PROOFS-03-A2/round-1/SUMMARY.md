# Council DOCS-PROOFS-03-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 61 cuts applied, 0 not found | - | - | 132 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 71 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-03-A2/round-1/cut-docs.patch` (61 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Backup verification accepted two damaged backups on Qubes OS 4.3.2: one that lost the private volume of a qube, and one whose firewall archive is not a tar file." WITH "Qubes OS 4.3.2 accepted two damaged backups: one missing a qube's private volume and one with an invalid firewall tar archive."
- REPLACE "Both full restores gave a qube whose marker file has the sha256 of the original." WITH "Both full restores preserved the marker file's sha256."
- DELETE "This tests the changes of the PR on 4.3.36, not the exact `main` head."
- DELETE "The same holds the other way round."
- REPLACE "The run of 22 tests is OK, with 14 of them skipped because `scrypt` isn't installed in the container. The skipped tests are those for R4 backups." WITH "The 22-test run passed with 14 R4 backup tests skipped because the container lacks `scrypt`."
- REPLACE "Not sent upstream. The fix is correct, but nothing in the Qubes repositories uses the property, and the maintainers asked for fewer pull requests of higher value." WITH "The fix stays here because the maintainers asked for fewer, higher-value pull requests."
- REPLACE "The patched run also checks that `qvm-pool add`, `info`, `set` and `remove` behave as before: each exits 0, as on stock." WITH "`qvm-pool add`, `info`, `set` and `remove` each exit 0 on stock and with the patch."
- REPLACE "Listing the device assignments of one qube lists the assignments of every qube. `qvm-pci ls -s QUBE` should list those of QUBE only." WITH "`qvm-pci ls -s QUBE` lists every qube's assignments instead of just QUBE's."
- REPLACE "The frontend and backend rows ran with both `qvm-pci` and `qvm-block`, as `qvm-pci ls -s` and `qvm-block ls -s` with the name of the test qube, and with `dom0`." WITH "The frontend and backend rows used `qvm-pci ls -s` and `qvm-block ls -s`, each with the test qube's name and with `dom0`."
- REPLACE "The diff of the output of all 13 commands, stock against the fix, is exactly the three wrong lines" WITH "Only the three wrong lines differ across all 13 commands"
- REPLACE "The `main` branch (4.4.x) was tested by unit tests only, not installed, for the reason given above." WITH "`main` (4.4.x) was unit-tested only, not installed."
- REPLACE "The full suite has the same 12 failing tests, 11 failures and 1 error, on `main` `9bd168a` and on the tested commit. That is 892 tests on `main`, and 893 with the new test." WITH "The same 12 tests fail (11 failures, 1 error) on `main` `9bd168a` (892 tests) and the tested commit (893 with the new test)."
- DELETE "Asking for the broken pool by name still fails, as before."
- REPLACE "The broken pool is a real one: a ZFS pool that was exported while Qubes still has it configured." WITH "The ZFS pool was exported but remained configured in Qubes."
- REPLACE "The attacker is whoever produces a template package that the user installs with `qvm-template`, and controls only the content of that package." WITH "The attacker produces a package the user installs with `qvm-template` and controls only its contents."
- REPLACE "The third package is a normal one: a split `root.img` tar in 17 parts, `template.conf` and app menu lists." WITH "The normal package contains a 17-part `root.img` tar, `template.conf` and app menu lists."
- REPLACE "The original lead had two more parts, a negative `dlsize` and swapped numbers in an error message. Both are cosmetic." WITH "A negative `dlsize` and swapped numbers in an error message are cosmetic."
- DELETE "The announced size was 8388608 bytes."
- REPLACE "Removing two qubes in one command crashes with a traceback when the first removal works and the second qube is still in use. `qvm-remove A B` then ends in an `AssertionError`, where it should print where B is used, as it does when B is removed on its own. On Qubes OS 4.3.2, with the fix it does." WITH "When `qvm-remove A B` removes A but B is in use, it ends in an `AssertionError` traceback. With the fix on Qubes OS 4.3.2, it reports where B is used, just as when removing B alone."
- REPLACE "The feed is the output with `--just-print-progress`, which the updater GUI reads." WITH "The updater GUI reads the `--just-print-progress` output."
- REPLACE "In the logs template A is the one whose name ends in `-upd`, and template B the one ending in `-upd2`, after a lab prefix." WITH "After a lab prefix, the logs identify template A by `-upd` and B by `-upd2`."
- REPLACE "When the kernel command line has two options that hide PCI devices from dom0, dom0 hides only the devices of the last one. The option is `rd.qubes.hide_pci=`, and with two of them the device of the first stayed bound to its normal dom0 driver." WITH "With two `rd.qubes.hide_pci=` options on the kernel command line, dom0 hides only the last option's devices. The first device stayed bound to its normal dom0 driver."
- REPLACE "The grant pool of dom0 is limited to 1024 pages, the Linux default, so an allocation of 2,048 grant pages in dom0 failed." WITH "Allocating 2,048 grant pages in dom0 failed at the Linux default limit of 1024."
- REPLACE "Its reason for the change was that stalled calls from dom0 to the clock qube can fill this pool, and then new qubes fail to start." WITH "Stalled calls from dom0 to the clock qube can fill the pool and prevent new qubes from starting."
- DELETE "The test covered the running dom0 only."
- DELETE "The [Files](#files) section lists them all."
- REPLACE "The runs below include that draft as a separate arm, so the fix is shown against it too." WITH "The runs compare this commit with that draft too."
- DELETE "The first table holds the cases the fix is for."
- DELETE "Main's results come from its phase after this commit, as explained above."
- REPLACE "The held draft, installed again after this commit, gave the same results as in its first arm, except that S6 and the closing S1 didn't run there (see below)." WITH "Reinstalling the held draft reproduced its first results except for S6 and the closing S1, which didn't run."
- DELETE "The second table holds the packages that an update must still accept."
- REPLACE "How to read the arms: for the security property" WITH "For the security property"
- REPLACE "The tree of the reverted build has no difference from `v4.3.26`: `git diff v4.3.26` is empty." WITH "On the reverted build, `git diff v4.3.26` is empty."
- REPLACE "What this leaves out is Xen's EFI start from the unified image and Secure Boot verification." WITH "This excludes Xen's EFI start from the unified image and Secure Boot verification."
- REPLACE "A dom0 loop device that was detached stays in the block device list under its old file name. After `sudo losetup -d`, `qvm-block list` still shows it." WITH "After `sudo losetup -d`, `qvm-block list` still shows the detached dom0 loop device under its old file name."
- REPLACE "No pull request of the audit's own was opened, because #246 already fixes the bug." WITH "The audit opened no duplicate pull request."
- DELETE "What follows from this:"
- REPLACE "In a Debian-based template whose APT cache directory is missing, the Qubes updater recreated the download directory with the wrong owner and mode. With `/var/cache/apt/archives` missing, it created `/var/cache/apt/archives/partial` as `0755 root:root` instead of `0700 _apt:root`." WITH "In a Debian-based template without `/var/cache/apt/archives`, the Qubes updater created `/var/cache/apt/archives/partial` as `0755 root:root` instead of `0700 _apt:root`."
- DELETE "The archive directory is `/var/cache/apt/archives`."
- REPLACE "With the stock dom0 initramfs, a second disk could win the boot of dom0. Such a disk carries an unencrypted volume group named `qubes_dom0`." WITH "The stock dom0 initramfs could boot a second disk with an unencrypted volume group named `qubes_dom0`."
- REPLACE "A is the run before the change, B the run after it, and C the regression run with one disk." WITH "A is stock, B patched and C the one-disk regression check."
- REPLACE "The kernel command line had these options, next to options for the console and logging that the boot summaries below show in full:" WITH "The boot summaries also show the console and logging options omitted here:"
- REPLACE "dom0 stops an update transfer from the UpdateVM at 90% of the free space it sees when the transfer starts. `qfile-dom0-unpacker` sets that limit." WITH "`qfile-dom0-unpacker` limits each UpdateVM transfer to 90% of the free space in dom0 when it starts."
- REPLACE "Every qube that the updater updates leaves a temporary directory in dom0 until the next reboot. `qubes-vm-update` leaves `/tmp/tmpXXXXXXXX/` with an `agent.tar.gz` in it." WITH "`qubes-vm-update` leaves `/tmp/tmpXXXXXXXX/` containing `agent.tar.gz` in dom0 for each updated qube until reboot."
- DELETE "The other parts of the original lead are not new."
- REPLACE "On a machine whose firmware starts Xen directly, installing a new dom0 kernel doesn't add it to the Xen boot configuration. The firmware boots `xen.efi`, and the new kernel is missing from `xen.cfg`." WITH "When firmware boots `xen.efi` directly, installing a new dom0 kernel doesn't add it to `xen.cfg`."
- DELETE "In detail:"
- DELETE "The pull request was revised after this run."
- REPLACE "The backup and restore step inside `sadmin.sh` had failed on both packages because of the script, with wrong `qvm-backup-restore` options." WITH "`sadmin.sh` failed on both packages because it passed the wrong options to `qvm-backup-restore`."
- REPLACE "The second head fixes that too, and it is the one that was merged, on 12 December 2026." WITH "The second head fixed the hang and was merged on 12 December 2026."
- DELETE "The normal template is an ordinary disposable template."
- DELETE "The logs number the cases."
- DELETE "None was postponed."
- DELETE "The end-to-end record fits this."
- REPLACE "Each package ran in two arms, each with one 240 s window, so each cell has two values." WITH "Each cell shows two 240 s windows, one per arm for each package."
- REPLACE "In this test the raised maximum was still picked up 2.3 to 2.5 s late, while `main` took 0.3 to 0.4 s: inside the 5 s interval, but not immediately." WITH "Both measured delays fell within the 5 s interval, but the PR did not apply the raise immediately."
- REPLACE "The tar writer of a backup scans each volume for zero blocks before it writes it." WITH "The backup tar writer scans each volume for zero blocks before writing it."
- REPLACE "It is kept for completeness, and this run replaces it." WITH "This run supersedes it."
- DELETE "In this test dom0 had set the four protected tags, and the filter dropped all four."
- REPLACE "The management qube did not set `tag-created-vm-with` on itself, because that needs an extra `admin.vm.feature.Set` policy rule. dom0 set it instead." WITH "dom0 set `tag-created-vm-with` because the management qube would need an extra `admin.vm.feature.Set` policy rule to set it itself."
- DELETE "That is also why the PR was withdrawn, as explained above."

### Reader

1. This rewrites 26 proof READMEs for Qubes OS administration tools and services. It explains what each test showed, which version it tested, and what happened to the proposed fix afterwards.

2. Maintainers and users following an older proof can mistake it for evidence about the current fix. For example, the backup restore tests cover limits that are no longer in #545, and the boot tests for #255 cover a design that never reached the PR.

3. The pages lead with the observed behavior, compare results in tables, link the logs and later tests, and identify withdrawn or superseded fixes. They also flag claims that the published logs don't support.

4. A reader can assess the result without reconstructing the test from raw logs. Keeping the earlier records separate preserves the evidence for each revision.

5. I'd check that the links to newer records resolve and that the tables match the cited logs. Three points need clarification:
   - For #253, which stock commit was actually built? The RPM name and the log disagree.
   - For #255, why do the result tables say “with this PR” when one of the two tested commits never went on the PR?
   - For #1006, how can the text say an update arrives within about 0.1 seconds of any change when the baseline traces show gaps of up to 4.153 seconds?

6. I would have skipped these sentences:

   - “The record of that version tests it.”
   - “The audit opened no duplicate pull request.”
   - “This list was written before the runs.”
   - “The logs show the test qubes under longer lab names.”
   - “The regression log shows the scratch file pool under a longer lab name.”
   - “KSM is not relevant to this test, which doesn't depend on timing or memory.”
   - “The impact is low.”
   - “So neither is submitted.”

7. No. There is no “Testing and verification” fold in the supplied text. These pages are themselves the verification records. I'd open the individual trace folds where a result needs checking.
