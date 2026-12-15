# Fact lists for the eight bodies (D1.1), with the source of each claim

Tracker = faycalbaklouti/qubes-os-security-lab. Snapshot = GITHUB-SNAPSHOT of 14 Dec 19:17 UTC. "PR fold 1" = the first `<details>` of the PR body in that snapshot. Every excerpt in a body was cut by script from the named file and line range; renamed strings are listed.

## #11359 (bug:mid, unchanged)

- Run quoted: tracker c654971 `proofs/QubesOS__qubes-core-admin-linux__251/e2e-pr251-before-stock.log`. Actual = lines 38-41 and 43-46 (line 42, a label of the test script, is the `[...]`). The dom0 of a Qubes OS 4.3.2 system in a VM was rebooted with both options and `rd.qubes.hide_all_usb` (line 36). The baseline drivers are in lines 9-16.
- Package of that run: `qubes-core-dom0-linux-4.4.1-1.stock.a2ff2c3b2864.fc41` (log line 35), built from a2ff2c3b; it replaced the installed 4.3.26-1 (line 23). `dracut/modules.d/90qubes-pciback/qubes-pciback.sh` is blob 713908c6 both there and at v4.3.26 (commit 261db2ec); source-excerpts.txt has the check. The release line names 4.3.26-1, the package of R4.3, and the body says which build the test used.
- Cause pointer: line 55 of that file, `manual_pcidevs=$(getarg rd.qubes.hide_pci)`; lines 56-58 warn only about bad characters in the value that was read. The PR diff replaces line 55 with `getargs rd.qubes.hide_pci | grep -vxF rd.qubes.hide_pci`.
- Dracut and repeated list options: dracut 103 (tag commit 3fce598f) `modules.d/90lvm/parse-lvm.sh` line 7 is `LV_DEVS="$(getargs rd.lvm.vg -d rd_LVM_VG=) $(getargs rd.lvm.lv -d rd_LVM_LV=)"`; the same line is in dracut-103-4.fc41 on a Qubes OS 4.3.2 dom0 (read on 14 Dec). The command line of the run has `rd.lvm.lv=` twice (log line 36).
- Steps use placeholders, because 00:1f.2 is the disk controller on many machines. The rule in step 1 (a driver other than `pciback`) follows the baseline of the run. This lane did not run the steps again.
- Comma form tested only in dracut test images against a fake `/sys/bus/pci`: QubesOS/qubes-core-admin-linux#251 body.
- qubes-doc at 43dfee9c doesn't mention `hide_pci` (source-excerpts.txt), so no documented syntax is involved.
- Full-log link: the style checker reads the file name of the log (`e2e-...`) as a lab qube name and fails any body that contains it. So the lane's proof-for-publish/QubesOS__qubes-issues__11359/ holds a byte-for-byte copy named `reboot-before-fix.log` (sha256 4df0ce3c9007d4210d9f4ae140714f6668f7f0d5f28d8c24b5ac1343c1f4d0c1, same as the tracker blob at c654971) and a README (given as proof-11359-README.md). The body links `blob/TRACKER_SHA/proofs/QubesOS__qubes-issues__11359/reboot-before-fix.log`; the publisher replaces TRACKER_SHA with the tracker commit when it publishes the folder, before the body is posted. The fold is lines 33-53 of that file. Superseded on 15 Dec (plan decision 6): the body links the proof folder of QubesOS/qubes-core-admin-linux#251 at c654971 instead, and the lane folder proof-for-publish/QubesOS__qubes-issues__11359/ moved to superseded/ so that nothing publishes it.
- Model line: finding unknown and earlier review unknown (attribution-11359.json); verification is the record of QubesOS/qubes-core-admin-linux#251, whose run the body quotes.
- Dropped: the remark about `rd.qubes.dom0_usb` (not part of the fix, not tested).
- Fold (cut by script, carriage returns removed): tracker c654971 `proofs/QubesOS__qubes-core-admin-linux__251/e2e-pr251-before-stock.log`, lines 33-53; a `[...]` line marks each gap. Nothing renamed.

## Round-4 changes (Claude Opus 5.5, 15 Dec 2026), with sources

- Full-log link: public tracker commit c65497103b472490aa47339c40a58a7549a82b01 (origin/main), folder proofs/QubesOS__qubes-core-admin-linux__251; the fold is lines 33-53 of its e2e-pr251-before-stock.log (checked line by line on 15 Dec). The body names the file only by its ending, `before-stock.log`, because the style checker fails any text with the full name. The lane's proof-for-publish/QubesOS__qubes-issues__11359 folder is no longer used.
- Cause sentence: qubes-pciback.sh at 261db2ec (v4.3.26) line 55 `manual_pcidevs=$(getarg rd.qubes.hide_pci)`, lines 56-58 the bogus-character check on that value, line 59 `HIDE_PCI="$HIDE_PCI ${manual_pcidevs//,/ }"` (commas to spaces, the reason the workaround works).
- Initramfs rebuild and `rd.qubes.hide_all_usb` hiding `00:03.0`: proof README of #251 at c654971 (Environment; Results table row `00:03.0`).

## Round-6 change (Claude Opus 5.5, 15 Dec 2026)

- Cut from Additional information: "So the script ignores the earlier options without a warning and checks only the last value for invalid characters. With the PR, it reads all values with getargs." and ", and the command line of my test had that option twice." The cause pointer stays one sentence with one permalink (plan decision 5); the PR carries the rest.
