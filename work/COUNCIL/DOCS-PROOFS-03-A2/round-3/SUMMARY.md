# Council DOCS-PROOFS-03-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 44 cuts applied, 0 not found | - | - | 101 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 64 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-03-A2/round-3/cut-docs.patch` (44 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A backup header with heavy scrypt parameters kept stock 4.3.36 working until the 60-second timeout of the test killed it." WITH "Stock 4.3.36 timed out after 60 seconds on a backup header with heavy scrypt parameters."
- REPLACE "Every verify run with exit 0 printed `Done.`, including both damaged backups on stock." WITH "Every verify run with exit 0 printed `Done.`"
- REPLACE "So the changes of the PR were ported to v4.3.36 and built as RPMs" WITH "The PR was backported to v4.3.36 and built as RPMs"
- REPLACE "The exact `main` head was not installed, because of the dependencies named above." WITH "The exact `main` head was not installed."
- REPLACE "The client drops the destination `::/0` before it stores the rule, because its prefix length is 0, so the stored rule names no address family." WITH "The client drops `::/0` because its prefix length is 0, leaving the stored rule without an address family."
- REPLACE "The table gives what `qvm-pool info` prints and what the property returns, with stock `python3-qubesadmin-4.3.36-1` and patched." WITH "The comparison uses stock `python3-qubesadmin-4.3.36-1` and the patched package."
- REPLACE "Listing the device assignments of one qube lists the assignments of every qube. `qvm-pci ls -s QUBE` should list those of QUBE only." WITH "`qvm-pci ls -s QUBE` lists every qube's assignments instead of QUBE's alone."
- DELETE "The qube with the PCI assignment never starts, and the listing only reads the stored assignments."
- REPLACE "The full suite has the same 12 failing tests, 11 failures and 1 error, on `main` `9bd168a` and on the tested commit. That is 892 tests on `main`, and 893 with the new test." WITH "The same 12 tests fail (11 failures, 1 error) on `main` `9bd168a` (892 tests) and the tested commit (893 with the new test)."
- REPLACE "Listing the storage pools printed an error and no pool at all on Qubes OS 4.3.2 when one configured pool could not report its info. `qvm-pool ls` failed that way, and the legacy `qvm-pool -l` ended in a traceback." WITH "On Qubes OS 4.3.2, one configured pool unable to report its info made `qvm-pool ls` print an error and no pools. The legacy `qvm-pool -l` ended in a traceback."
- DELETE "The run used the `release4.3` RPMs on a KVM guest."
- REPLACE "The failing test is `test_010_import_appmenus`, which fails the same way on `main` (143 tests) in this container." WITH "`test_010_import_appmenus` also fails the same way on `main` (143 tests) in this container."
- REPLACE "The finding was then downgraded and not sent upstream. The space is released as soon as the download fails, and `main` already refuses a download whose announced size exceeds the free space." WITH "The finding was downgraded and not sent upstream."
- REPLACE "Removing two qubes in one command crashes with a traceback when the first removal works and the second qube is still in use. `qvm-remove A B` then ends in an `AssertionError`." WITH "`qvm-remove A B` ends in an `AssertionError` traceback when it removes A but B is still in use."
- REPLACE "Both removal commands exit with status 1 before and after, as expected when a qube can't be removed." WITH "Both removal commands exit 1 before and after because a qube can't be removed."
- REPLACE "The feed is the `--just-print-progress` output. The base is `a2ff2c3` and the PR head `c8d37420`." WITH "The feed is the `--just-print-progress` output."
- REPLACE "When the kernel command line has two options that hide PCI devices from dom0, dom0 hides only the devices of the last one. The option is `rd.qubes.hide_pci=`, and with two of them the device of the first stayed bound to its normal dom0 driver." WITH "With two `rd.qubes.hide_pci=` options on the kernel command line, dom0 hid only the devices in the last one. The first device stayed bound to its normal dom0 driver."
- REPLACE "Its reason for the change was that stalled calls from dom0 to the clock qube can fill this pool, and then new qubes fail to start." WITH "Stalled calls from dom0 to the clock qube can fill this pool and prevent new qubes from starting."
- REPLACE "This is a functional test of the limit: it measures no timing and no memory use." WITH "The test measured neither timing nor memory use."
- REPLACE "Reinstalling the held draft reproduced its first results except for S6 and the closing S1, which didn't run. What the cells mean, from the logs:" WITH "Reinstalling the held draft reproduced its first results except for S6 and the closing S1, which didn't run. From the logs:"
- DELETE "In the last arm, S6 and the closing S1 didn't run."
- REPLACE "For the security property (S1, S2, S4 without `--enablerepo`, J1b) the baseline accepts, this commit refuses, and main installed again accepts again. For the defects of the held draft (J1 to J4, U) the draft refuses, this commit accepts, and the draft installed again refuses again." WITH "For S1, S2, S4 without `--enablerepo` and J1b, the baseline and reinstalled main accept; this commit refuses. For J1 to J4 and U, both runs of the held draft refuse; this commit accepts."
- REPLACE "Real hardware: the run used a KVM guest, with KSM on in the outer host. Nothing in the change depends on timing." WITH "Real hardware. Nothing in the change depends on timing."
- REPLACE "Every boot ran under BIOS through the normal Qubes GRUB entry, and [Why not under UEFI]" WITH "Every boot used the normal Qubes GRUB entry under BIOS. [Why not under UEFI]"
- REPLACE "The second disk is attached and the option is on the command line in every boot, except H2, where the option was removed." WITH "Every boot used the second disk. Only H2 omitted the command-line option."
- REPLACE "A qube was the first choice, but on this test system one took over 600 s to start." WITH "Starting a qube on this system took over 600 s."
- REPLACE "A dom0 loop device that was detached stays in the block device list under its old file name. After `sudo losetup -d`, `qvm-block list` still shows it." WITH "After `sudo losetup -d`, `qvm-block list` still shows the detached dom0 loop device under its old file name."
- REPLACE "Whether a partition of an image is listed in dom0, by where the image is:" WITH "Partitions listed in dom0 by image location:"
- REPLACE "The update upgrades `libunbound8` and `python3-unbound` from 1.26.2 to 1.26.3" WITH "The run upgrades `libunbound8` and `python3-unbound` from 1.26.2 to 1.26.3"
- REPLACE "KSM was on in the outer host, and timing doesn't matter, because the test checks file permissions and the APT sandbox." WITH "KSM was on in the outer host. The permission and APT sandbox checks don't depend on timing."
- REPLACE "It mounted dom0's encrypted root and ignored the second disk, which the stock image had booted." WITH "It mounted dom0's encrypted root and ignored the second disk."
- DELETE "The module builds ran in Fedora 41."
- REPLACE "Every qube that the updater updates leaves a temporary directory in dom0 until the next reboot. `qubes-vm-update` leaves `/tmp/tmpXXXXXXXX/` with an `agent.tar.gz` in it." WITH "`qubes-vm-update` leaves `/tmp/tmpXXXXXXXX/` containing `agent.tar.gz` in dom0 for each updated qube until the next reboot."
- REPLACE "On a machine whose firmware starts Xen directly, installing a new dom0 kernel doesn't add it to the Xen boot configuration. The firmware boots `xen.efi`, and the new kernel is missing from `xen.cfg`." WITH "When firmware boots `xen.efi` directly, installing a new dom0 kernel doesn't add it to `xen.cfg`."
- DELETE "The dom0 here is Fedora 41 with the `xen.efi` of Qubes, and the plugin and its tools are the same packages."
- REPLACE "A named disposable of a template without firewall rules gets no `firewall.xml` with either package. All 3 of its echo requests left the firewall qube with either package." WITH "With either package, a named disposable from a template without firewall rules gets no `firewall.xml`, and all 3 echo requests left the firewall qube."
- REPLACE "This test also found a hang in the first head: a normal `qvm-run --dispvm` ran its command and then never returned." WITH "On the first head, a normal `qvm-run --dispvm` ran its command but never returned."
- DELETE "Starts from the failing template fail with every package."
- REPLACE "The packages were built as RPMs from the PR branch, which is `release4.3`, that is 4.3.53 plus pylint adjustments." WITH "The RPMs were built from the PR's `release4.3` branch (4.3.53 plus pylint adjustments)."
- DELETE "A raise waits for the next update."
- REPLACE "Verdict: this is expected behaviour of the PR, not a bug in `is_balance_req_for_raised_max()`." WITH "This is expected PR behaviour, not a bug in `is_balance_req_for_raised_max()`."
- REPLACE "With the pull request, dom0's memory balancer ran far fewer balances on bare-metal Qubes OS 4.3.2. With three qubes that change their memory use by 85 MiB once a second, qmemman on `main` rebalanced about 1900 times per 240 s, and the pull request cut that to 85 and 22." WITH "On bare-metal Qubes OS 4.3.2, three qubes changed their memory use by 85 MiB each second. qmemman ran about 1900 balances per 240 s on `main`, versus 85 and 22 with the PR."
- REPLACE "The tar writer of the backup ran on two volumes that do not change between the runs. One is the private volume of a test qube, which stays halted. The other is a saved revision of the 20 GiB root of a clone of fedora-44-xfce." WITH "The tar writer ran on two unchanged volumes: a halted test qube's private volume and a saved revision of a fedora-44-xfce clone's 20 GiB root."
- DELETE "In this test dom0 had set the four protected tags, and the filter dropped all four."

### Reader

1. This rewrites 26 proof pages for Qubes OS bugs and proposed fixes. It explains what the tests showed, which version was tested, and what happened to the proposal afterwards.

2. Maintainers and users reading an old proof can mistake it for evidence about the current fix. For example, the original backup verification tests cover limits that are no longer in qubes-core-admin-client#545. Several other pages describe proposals that were withdrawn.

3. The pages now lead with the observed result, compare stock and patched behavior in tables, link to the logs and later tests, and identify gaps in the evidence. They also explain why some fixes were withdrawn or never submitted.

4. Keeping the original results alongside links to later versions lets readers check an earlier claim without attributing it to code that changed afterwards.

5. I'd check three things before merging:
   - In qubes-core-admin-linux#254, R1 says the keyring existed during each run, including `--check-only`. R4 says `--check-only` creates no keyring. Which does the log show?
   - In the same record, the opening suggests a package signed by a disabled repository's key was accepted outside an update. S1 used an R4.3-signed package, and S2 used the devel-signed package during an update. Was the combination tested?
   - Do the links to later revisions and raw logs resolve, particularly where the original patch or supporting log is missing from the folder?

6. I would have skipped these sentences, including their repetitions across pages:

   > The record of that version tests it.

   > The logs show the test qubes under longer lab names.

   > Nothing in this path depends on hardware, timing or memory sharing.

   > KSM is not relevant to this test, which doesn't depend on timing or memory.

   > This list was written before the runs.

   > At the time of the test it was titled "perf(qmemman): do not re-balance surplus on every meminfo update".

   > The audit's open #541 changes another part of `app.py` and doesn't touch these files.

   > Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

   > Written with AI assistance.

7. There is no collapsed section titled “Testing and verification” in the supplied text. These pages are themselves the verification records. I'd open the individual trace folds where the result needs checking, particularly the package acceptance cases in #254.
