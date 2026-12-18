# Council DOCS-PROOFS-03-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 28 cuts applied, 0 not found | - | - | 165 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 67 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-03-A2/round-2/cut-docs.patch` (28 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Every verify run that exits 0 ends with `Done.`, the two damaged backups on stock included." WITH "Every successful verification printed `Done.`, including both damaged backups on stock."
- REPLACE "The run was live, on bare metal, with a release4.3 port of the PR." WITH "The test used a release4.3 port of the PR."
- REPLACE "The destination of that rule is `::/0`, and the client drops a destination whose prefix length is 0 before it stores the rule, so the stored rule names no address family." WITH "The client drops `::/0` before saving the rule because its prefix length is 0, leaving no address family."
- REPLACE "All four patched packages went in together in one swap, from 16:30:41 to 16:32:55 UTC, and the stock packages were reinstalled afterwards." WITH "All four patched packages were installed together from 16:30:41 to 16:32:55 UTC, then replaced with the stock packages."
- REPLACE "Listing the device assignments of one qube lists the assignments of every qube. `qvm-pci ls -s QUBE` should list those of QUBE only." WITH "`qvm-pci ls -s QUBE` lists every qube's assignments instead of just QUBE's."
- DELETE "The broken pool is a real ZFS pool, exported while Qubes still has it configured."
- REPLACE "In the logs, package A, its qube and its scratch file have names ending in `-a`, and those of package B end in `-b`, after a lab prefix." WITH "After a lab prefix, the package, qube and scratch file names end in `-a` for A and `-b` for B."
- REPLACE "A template download keeps writing after the size that the UpdateVM announced, until the file system is full." WITH "A template download can exceed the size announced by the UpdateVM and fill the file system."
- REPLACE "Removing two qubes in one command crashes with a traceback when the first removal works and the second qube is still in use. `qvm-remove A B` then ends in an `AssertionError`." WITH "`qvm-remove A B` crashes with an `AssertionError` traceback when it removes A but B is still in use."
- REPLACE "When the kernel command line has two options that hide PCI devices from dom0, dom0 hides only the devices of the last one. The option is `rd.qubes.hide_pci=`, and with two of them the device of the first stayed bound to its normal dom0 driver." WITH "With two `rd.qubes.hide_pci=` options on the kernel command line, dom0 hid only the devices in the last one. The first device stayed bound to its normal dom0 driver."
- REPLACE "Its reason for the change was that stalled calls from dom0 to the clock qube can fill this pool, and then new qubes fail to start." WITH "Stalled calls from dom0 to the clock qube can fill this pool and prevent new qubes from starting."
- DELETE "In the 15 command lines of the container check above, the keyring held exactly the keys of the UpdateVM's repositories."
- DELETE "In the last arm, S6 and the closing S1 didn't run."
- REPLACE "Each boot below answers one question: with a second disk that carries an unencrypted volume group named `qubes_dom0`, with a `root` LV holding a test `/sbin/init` and a `swap` LV, which root does dom0 boot?" WITH "The second disk held an unencrypted `qubes_dom0` volume group with a `root` LV containing a test `/sbin/init` and a `swap` LV."
- REPLACE "A dom0 loop device that was detached stays in the block device list under its old file name. After `sudo losetup -d`, `qvm-block list` still shows it." WITH "After `sudo losetup -d`, `qvm-block list` still shows the detached dom0 loop device under its old file name."
- REPLACE "In a Debian-based template whose APT archive directory is missing, the Qubes updater recreated the download directory with the wrong owner and mode. It created `/var/cache/apt/archives/partial` as `0755 root:root` instead of `0700 _apt:root`." WITH "When a Debian-based template lacked the APT archive directory, the Qubes updater created `/var/cache/apt/archives/partial` as `0755 root:root` instead of `0700 _apt:root`."
- REPLACE "KSM is not relevant to this test, which doesn't depend on timing or memory." WITH "KSM doesn't affect this test of boot behaviour."
- REPLACE "In each run the passphrase prompt appeared, and the test runner typed the real passphrase, which unlocked `luks-40b2c296-...`." WITH "In every run the runner entered the real passphrase at the prompt and unlocked `luks-40b2c296-...`."
- REPLACE "During the parallel runs `/var/tmp` is a 64 MiB tmpfs, so the 90% limit is 57.6 MiB, and 4 x 16 MiB is more than one call is allowed." WITH "On the 64 MiB `/var/tmp` tmpfs, 4 x 16 MiB exceeded the 90% per-call limit of 57.6 MiB."
- REPLACE "Every qube that the updater updates leaves a temporary directory in dom0 until the next reboot. `qubes-vm-update` leaves `/tmp/tmpXXXXXXXX/` with an `agent.tar.gz` in it." WITH "For each qube it updates, `qubes-vm-update` leaves `/tmp/tmpXXXXXXXX/` containing `agent.tar.gz` in dom0 until the next reboot."
- REPLACE "On a machine whose firmware starts Xen directly, installing a new dom0 kernel doesn't add it to the Xen boot configuration. The firmware boots `xen.efi`, and the new kernel is missing from `xen.cfg`." WITH "When the firmware boots `xen.efi` directly, installing a new dom0 kernel doesn't add it to `xen.cfg`."
- REPLACE "Qubes OS 4.3.2 ran as a KVM guest, with KSM on in the host, which doesn't matter, because nothing in this functional test depends on timing or memory." WITH "Qubes OS 4.3.2 ran as a KVM guest with KSM on in the host. The test doesn't depend on timing or memory."
- REPLACE "An unnamed disposable whose start failed, for example for lack of memory, stayed on the system as a halted qube on Qubes OS 4.3.2. Such a qube is named `dispNNN`, and both heads of the pull request remove it." WITH "On Qubes OS 4.3.2, a failed start left an unnamed disposable (`dispNNN`) halted on the system. Both PR heads remove it."
- DELETE "The runs were live, on bare metal."
- REPLACE "The PR cuts this loop, which is its purpose, so far fewer updates remain: 0.8 to 3.2 per second in this record, and 0.1 to 1.1 per second in the end-to-end record. A raise then waits for the next `meminfo` update. In the end-to-end record, the PR windows had 1.1 and 0.1 `meminfo` updates per second." WITH "The PR deliberately breaks this loop. `meminfo` updates fell to 0.8 to 3.2 per second here and to 1.1 and 0.1 per second in the two end-to-end windows. A raise waits for the next update."
- REPLACE "The pull request made dom0's memory balancer rebalance far less often on bare-metal Qubes OS 4.3.2." WITH "With the PR, qmemman ran fewer balances on bare-metal Qubes OS 4.3.2."
- DELETE "The run was live, on bare metal."
- REPLACE "With the pull request it got only the normal tag of the five, and qubesd logged a warning for each of the four protected tags it skipped." WITH "With the PR it got only the normal tag, and qubesd warned for each of the four protected tags it skipped."

### Reader

1. This rewrites 26 Qubes OS test records covering administration tools, updates, boot, storage and disposable qubes. It explains what each test demonstrated, which version it tested and what happened to the proposed fix.

2. Readers following an older proof link can mistake a successful test of an earlier patch for evidence that the current PR works. For example, the original backup verification patch included limits that the current PR no longer contains. Several other tested patches were withdrawn.

3. The change replaces generic test reports with descriptions of the affected behavior, before-and-after results, regression checks, test environments and coverage gaps. It links earlier tests to later revisions and explains why some fixes were withdrawn or never submitted.

4. Keeping the original evidence alongside the revision history lets readers check what actually ran without attributing those results to different code. The result tables make the main findings easier to compare without reading entire logs.

5. I would check three points before merging:

   - For `qubes-core-admin-linux#254`, distinguish a package being accepted and listed as an upgrade from its actual installation. The opening says dnf installs the packages, but the cited test shows an upgrade listing.
   - For `qubes-issues#7000`, reconcile the assertion that nothing depends on timing with the documented need for `udevadm settle` and the remaining race when loop numbers are reused.
   - Check that each link to a current revision leads to evidence for that revision, especially for `qubes-core-admin-client#545`, `#546` and `qubes-core-admin-linux#255`.

6. I would have skipped these sentences, including repeated occurrences:

   - “This is a usability point, not a functional failure.”
   - “The logs show the test qubes under longer lab names.”
   - “The regression log shows the scratch file pool under a longer lab name.”
   - “This list was written before the runs.”
   - “The impact is low.”
   - “A is stock, B patched and C the one-disk regression check.”
   - “The PR deliberately breaks this loop.”
   - “Verdict: this is expected behaviour of the PR, not a bug in `is_balance_req_for_raised_max()`.”
   - “At the time of the test it was titled "perf(qmemman): do not re-balance surplus on every meminfo update".”
   - “KSM is not relevant to this test, which is functional only and doesn't depend on timing or memory.”
   - “Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no fold titled “Testing and verification” in the supplied text. I would open the individual evidence folds for the claims that determine whether a fix works, particularly the firewall packet counts, update signature checks and disposable cleanup results. The visible tables are enough for an initial review.
