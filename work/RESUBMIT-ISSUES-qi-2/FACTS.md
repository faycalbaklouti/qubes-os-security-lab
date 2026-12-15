# Fact lists for the eight bodies (D1.1), with the source of each claim

Tracker = faycalbaklouti/qubes-os-security-lab. Snapshot = GITHUB-SNAPSHOT of 14 Dec 19:17 UTC. "PR fold 1" = the first `<details>` of the PR body in that snapshot. Every excerpt in a body was cut by script from the named file and line range; renamed strings are listed.

## #11350 (sec:high, unchanged)

- Key file on the template's disk: tracker c328f77 `proofs/QubesOS__qubes-issues__11350/run11350.log` line 21 (the `find` output, quoted in Actual). Steps 1 and 2 are the commands of lines 19-20; step 3 is the `umount` line of `arch-in-template.sh`.
- Same key as in the public RPM, copied from it on another machine: proof README (table row 2, "Attacker side").
- Pacman installed the package signed with the copied key (rc=0) and refused the one signed with another key (rc=1): run11350.log lines 49-82. After the workaround and a restart: empty `find` (line 133, no output follows), `key ... is unknown` (line 155) and `database 'tr2a' is not valid` (line 165), and the official package signature still verifies (line 178).
- Grounds sentence 1 links the project's own comment, qubes-builder-archlinux 02f6d3b `template_archlinux/arch-chroot-lite` lines 22-24 ("Anyone with access to the files in it can compromise the built TemplateVM and all VMs based on it"). It says "could": no attack from a mirror was run. Expected links lines 38-41 of the same file (README text: "this key must not be stored on the root volume").
- Attacker and scope follow the paragraph that judge JQ-SECKIND-11350 posted on 14 Dec after five council rounds (mirror attacker as in QSB-122; community template built since f077e5e, clone or standalone). f077e5e is dated 4 Jan 2021 and Antiz96 confirmed the regression in the thread.
- One key per build: PR #712 lists 8 published fingerprints; the body says "the same template build".
- Workaround: commands of the first comment (issuecomment-7547642774), which delete and rebuild `/etc/pacman.d/gnupg`; our comment 7580859863 says this drops manually added keys. Run without the final `pacman -Syu` (proof README).
- Only the R4.3 build was installed and booted on Qubes OS: proof README "Not covered". Other builds: QubesOS/qubes-core-agent-linux#712 body (8 published fingerprints); no result is claimed for them here.
- Fix PRs open: QubesOS/qubes-builder-archlinux#83, QubesOS/qubes-core-agent-linux#712 ("removes the leaked key and rotates the pacman keyring").
- Comments by people: besendorf, Antiz96, h01ger, marmarek ("this definitely want fixing"), kpcyrd. None quotes a body sentence.

## #11351 (sec:high, unchanged)

- Run: tracker d99ad3f `traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt` (Qubes OS 4.3.2 dom0 `:0`, xfwm4 4.18, default `guid-conf`, trace lines 3-11 and 21-26). 5/5 with the installed 4.3.18 (run 1, lines 31-48) and with the signed 4.3.20 binary from current-testing (run 3, lines 69-86), both with `qubes-guid` started by hand; 0/5 with `gui-override-redirect disabled`, where `qvm-start-daemon` started the installed 4.3.18 daemon (run 5, lines 107-135). Runs 2 and 4 are patched builds and are left out.
- Steps: the test program's commands in `reproducers/trace42-gui-p401/t42_dom0_measure.py` lines 335-390 (CREATE 400x300, MINIMIZE, UNMAP, S09, CONFIGURE 0 0 400 300, CONFIGURE 0 0 600 450); MINIMIZE sends a window-flags message; S09 is one write of MSG_MAP (override_redirect 0), MSG_UNMAP, MSG_MAP (override_redirect 1) (`t42_guest_icccm.c` lines 308-327). The reproducer README has the build in section 1 ("Compile") and the isolated test system, the offline throwaway qube, root in the qube and the run in section 2. Default GUI settings: trace lines 25-29 show the generated GUI daemon configuration with an empty `global` block. Workaround run: the feature is set (line 108), `qvm-start-daemon` starts the installed daemon and writes `override_redirect = "disabled"` (lines 111-121), 0 of 5 (line 135). The folder is identical at d99ad3f and at the tracker head.
- Screenshots: `traces/42-shots/run1-stock-v4318-t0-0-normal.png` and `...-C-600x450.png` at d99ad3f, full dom0 screen 1280x800, looked at on 14 Dec: normal red frame with the qube name; then the green window over the title text and three sides, thin red band on top. The 4.3.20 captures of run 3 show the same but also a pop-up with the name of another test qube, so they are not used.
- QSB-128 is fixed in qubes-gui-daemon 4.3.20 (qubes-secpack `QSBs/qsb-128-2026.txt`, Patching); run 3 used that version.
- Fix PR: QubesOS/qubes-gui-daemon#193 (open). Its body compares `main` with the branch, `qubes-guid` started by `qvm-start-daemon`; it lists the conditions that keep the window managed and does not explain the cause.
- No fake title bar was drawn, and no application behind the stock GUI agent was tested: reproducer README ("No attack from an unmodified application running behind the stock GUI agent is shown").
- Attribution: R/RESUBMIT-ATTRIB/attribution.json (generated after DEEP-ATTRIB, 15:40 UTC) has finding = Gemini 4 Carbon for this issue, inherited from QubesOS/qubes-gui-daemon#193 (internal ID H03-02); the entry is given as attribution-11351.json. The older work copy on aws2 (before DEEP-ATTRIB) had no finding.
- Dropped: the 1 ms race numbers (17-22 of 30 in the issue, 15-25 of 30 in the PR); the two SUMMARY lines from the visible text (they are in the fold).

## #11354 (bug:mid, unchanged)

- Run: tracker dea665b `proofs/QubesOS__qubes-issues__11354/logs/before-shipped-4.19.6-7-exhaust.log` (Actual = lines 605-608). Shipped `xen-hypervisor-4.19.6-7.fc41` in QEMU, test program `probe/domctl-probe.c`: it creates and destroys domains until a creation fails, then a child makes one more `XEN_DOMCTL_createdomain` call and the parent waits 20 s.
- Steps: proof README "How it was run" and `probe/nested-run.sh` (usage: xen binary, mode, log; it expects `probe/nested/vmlinuz` and `probe/nested/initramfs.cpio.gz`, which are not in the folder); `probe/init` loads `/xen-privcmd.ko` and runs `/domctl-probe`.
- Expected (`-ENOMEM` again): `logs/built-pr226-exhaust.log` line quoted in the proof README ("locked XEN_DOMCTL_createdomain -> -12").
- Explicit domain ID: `logs/before-shipped-4.19.6-7-explicit.log` lines 598-600.
- IDs never reused: Qubes patch 1011 on release4.3 (`rover++`, no wrap). Every domain creation takes one.
- `main`: patch 1011 there changes `domid_alloc()` only (qubes-vmm-xen main); Xen RELEASE-4.22.0 `xen/common/domctl.c` leaves the `createdomain` case with `break` when `domid_alloc()` fails, so `domctl_lock_release()` runs. Read, not run: said in the body.
- What the PR tested (QubesOS/qubes-vmm-xen#226 body): explicit domain ID on a nested Qubes OS 4.3.2 dom0 with rebuilt RPMs (before and after, plus a qube lifecycle after); exhaustion in QEMU with a minimal PV dom0 (shipped binary, rebuild, rebuild plus the PR). Its third fold shows part of the same exhaustion log, so the fold here overlaps it; it stays because the issue claims this live result (D3.7).
- "I expect every later start or shutdown of a qube to hang": inference from the lock (creation and destruction take it); not run through libxl or qubesd (proof README "Not covered").

## #11355 (bug:low, unchanged)

- Run quoted: tracker f2c4e6f `proofs/QubesOS__qubes-notification-proxy__24/raw/run-n24.log` (bare-metal Qubes OS 4.3.2, agent 1.1.2-1.fc44, dom0 daemon 1.1.2-1.fc41). Actual = the error line of the command (log line 8), then four consecutive journal lines (16-19), without the indentation of the test script.
- Step 1 is the `gdbus` command of the run with `test` and `'test 1'` in place of its application name and summary. Step 2 is the journal command.
- Steps run as printed by this lane on 14 Dec 21:43 UTC (steps-rerun.log): new qube based on `fedora-44-xfce` on a Qubes OS 4.3.2 system in a VM, stock packages (agent 1.1.2-1.fc44, dom0 daemon 1.1.2-1.fc41, qubes-core-dom0 4.3.53-1). Same `NoReply: Remote peer disconnected` error, same panic line (`notification-proxy-client.rs:356:63`, `not yet implemented`), restart counter 1. That system is slow: its second notification came after the restart and went through, so it says nothing about the moment right after the exit. The body quotes only the published run.
- Second notification of the published run (log lines 10-12, labelled "plain notification right after", one second later by the timestamps) fails with `NameHasNoOwner`; the one at 11:26:30 goes through (lines 23-25). The body gives no interval: "right after" and "a few seconds later", as one observation ("In my test").
- Why dom0 rejects the category is left out; the PR explains it.
- Model line: finding unknown and earlier review unknown (attribution-11355.json); verification is the record of QubesOS/qubes-notification-proxy#24, whose run the body quotes.

## #11356 (bug:low, unchanged)

- Run: tracker 1629f91 `proofs/QubesOS__qubes-issues__11356/run11356.log` lines 11-38 (fold; `e2e-tr2a-gui` shown as `test-qube` 4 times, `/var/tmp/e2e-tr2a/out/` as `/var/tmp/out/` twice). Actual = lines 32-38. Real dom0 screen, shipped 4.3.20; other qubes' GUI daemons paused.
- xfwm4 4.18 did not produce the state: current body and QubesOS/qubes-gui-daemon#196.
- Screenshots dropped from the body; they are on the linked record.

## #11358 ([bug:mid] to [sec:low])

- Kind: SEC-KIND-XFAM final manifest (confirmed sec:low; held until QubesOS/qubes-core-admin-client#543 can be retitled with it). The grounds follow its paragraph, in new words.
- Restore copies the backup's tags except four prefixes: qubes-core-admin-client v4.3.36 `qubesadmin/backup/restore.py` lines 2150-2164 (shared by normal and paranoid restore; in a normal restore dom0 adds the tags itself, which was not run). `finalize_tags()` removes only `backup-restore-in-progress`; `clear_old_tags()` removes the tag at the start of the next paranoid restore: `dispvm.py` lines 162-167 and 244-258.
- Rights of the tag: qubes-core-admin v4.3.53 `qubes-rpc-policy/85-admin-backup-restore.policy` lines 4-12 (create AppVM, StandaloneVM, TemplateVM on dom0; `admin.vm.List` on dom0 and on any qube; two property reads). The header line 4 says the policy is for the DisposableVM that performs the restore.
- Run quoted: tracker fd4738b `proofs/QubesOS__qubes-core-admin-client__543/raw/run-c543c.log` (bare-metal Qubes OS 4.3.2, stock 4.3.36 client). Actual = log lines 29-32 with `e2e-l1-bk3` shown as `test-appvm` (3 occurrences). The log cuts the `admin.vm.List` reply after dom0 and the start of a template entry, so the body does not say "all qubes" for the observed reply.
- Steps: 4 and 5 are the commands of the proof README "What was run". Steps 1 to 3 are standard commands for what the README says in words (tagged in dom0 before `qvm-backup -d`; the log restores the qube under its own name, so it was removed before). Option names checked in `qvm_backup.py`, `qvm_backup_restore.py`, `qvm_tags.py` and `qvm_run.py` of v4.3.36.
- Proof link: the body says PROOF_URL. The proof README at fd4738b still has the sentence "A backup whose qubes.xml carries the tag ... was not tried", which contradicts the run. The corrected folder (one sentence changed, as the SEC-KIND-XFAM manifests ask) is in this lane's proof-for-publish/QubesOS__qubes-core-admin-client__543/, and the queue item asks the judge to publish it, to apply the held items for #543, and to apply this body and title in the same step.
- QubesOS/qubes-core-admin#1026 (open, ours) is linked in the timeline because it mentions this issue. It fixes QubesOS/qubes-issues#8481, not this issue, so the body doesn't list it.
- Finding in the model line: attribution.json gives Claude Opus 5.5 and Gemini 4 Neon through lane EXP-U23 (12-14 Dec), inherited from QubesOS/qubes-core-admin#1032. The issue was opened on 10 Dec, before that lane, so the line adds "unknown (original)".
- Not tested: creating a qube from the restored qube; a normal restore of the same backup; a restore with a modified restore disposable.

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

## #11362 (bug:low, unchanged)

- Run quoted: tracker 7a5375e `proofs/QubesOS__qubes-core-agent-windows__19/runs/pr19-before-stock-c.txt`. Actual = lines 13, 16, 17 and 20 (the two lines between each pair are the `[...]`), with the name of the standard user replaced as in the fold. Windows 11 qube, stock QWT 4.3.0-1, bare-metal Qubes OS 4.3.2: QubesOS/qubes-core-agent-windows#19 body.
- Steps: `l7b-pr19.ps1` lines 6-8, 38 and 41 with placeholders and the variables written out (`$p = Start-Process ... -PassThru` as in line 41). The wait in step 2 is the script's `Wait-Marker` (up to 25 s). Step 3 is the second pass of the script's loop, which also wrote one file per request. This lane did not run the steps again.
- `(null)` selects SYSTEM: QubesOS/qubes-core-agent-windows#19 body ("`(null)` means `SYSTEM`") and output lines 13-16.
- Accounts: the administrator `user` was logged on (output line 6). The standard user was started with `-Credential` from the administrator's session ("not logged on" in the output).
- Third request (lines 21-24): the standard user named its own account; the client exited with 0 and no result file appeared within 25 s. The script checks for the file, not for a process, so the body says only that.
- `qubes.NotifyTools` to dom0 is allowed for every qube by default: qubes-core-admin v4.3.53 (16d5a733) `qubes-rpc-policy/90-default.policy` line 28 (source-excerpts.txt). The steps were not run with that call: "I didn't test with that service."
- Not a security issue in Qubes terms: in-VM only (D4.2); the current body already says so.
- Model line: finding unknown, verification Claude Opus 5.5 (the issue's record and the record of QubesOS/qubes-core-agent-windows#19 agree), earlier review unknown (attribution-11362.json); then the critics of this council that returned a review (Gemini 4 Carbon joined in round 2, when Claude Opus 5.5 returned nothing).
- Dropped: the Wine run of 10 Dec and its "no live Windows HVM" note, overtaken by the run above.
