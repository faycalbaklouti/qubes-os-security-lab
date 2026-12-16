# FINDINGS-EXP-U48-A2 fact sheet (checked against the raw logs, 16 Dec 2026)

Every line below was read in a raw log, a screenshot or an upstream file by this lane (Claude Opus 5.5). Paths are
relative to the new proof folders unless they start with `src/` (lane copy of R/EXP-U48 and R/EXP-U48-ver).

## Versions and setup
- Heads `linuxboot/heads` `ca3541e7732ad35e13051deec83ab9b9541d0553` (`Heads-v0.2.1-3340-gca3541e`), board `qemu-coreboot-fbwhiptail-tpm2`, CI container `tlaurion/heads-dev-env@sha256:96f8f91c...`. Stock ROM `a77e2cf9...` (same hash as the stock ROM in proofs/linuxboot__heads__2280/README.md line 7), key-injected ROM `a288cfef...` (logs/roms.sha256).
- QEMU 8.2.4 q35 KVM, swtpm 0.8.2 TPM 2.0, emulated canokey; installed Qubes OS 4.3.2 image, Xen 4.19.6, dom0 kernel 6.18.64-1 then 6.18.66-2. Outer KVM host KSM on (src/EXP-U48/SUMMARY.md, finder notes).
- Heads master on 16 Dec: `159aefd6c561` (git ls-remote). gui_functions.sh there still has "This is likely due to package triggers", no `--defaultno` on the Missing File dialog, and `investigate_integrity_discrepancies` with no follow-up check in the `i)` case (raw.githubusercontent.com).
- fwupd dom0 lab: nested Qubes OS 4.3.2, dom0 `fwupd-qubes-dom0-2.0.16-3.fc41`, `fwupd-2.0.16-1.fc41`, `libjcat-0.2.5-1.fc41`, `openssl-3.2.6-2.fc41`, `gcab-1.6-7.fc41`, `python3-3.13.9-1.fc41`, `xen-hypervisor-4.19.6-7.fc41`, kernel 6.18.66-2; UpdateVM `fwupd-qubes-vm-2.0.16-3.fc44`, `libjcat-0.2.6-1.fc44` (logs/matrix-run4.log lines 1-14). Upstream code: fwupd main `d6f859f12d`.
- fwupd test stubs (scripts/run_case.py lines 4-6, 33-58): fixed Heads/ThinkPad hwids text (lab boots SeaBIOS), throwaway UpdateVM, dom0 cache and `/boot/updates` redirected to a scratch folder, test CA in place of the LVFS CA in every case; one extra run with dom0's real `/etc/pki/fwupd` (matrix-run4.log line 284). HTTPS stand-in for fwupd.org in the UpdateVM.
- fwupd main on 16 Dec: `585094d5e474`; `_check_updatevm()` still returns before the process ends; `download_firmware_updates()` still has `--color-output=31` without `--filter-escape-chars` (only `download_metadata` has it); `_jcat_verification()` still treats `jcat-tool verify` exit 0 as success.
- AEM VM: SeaBIOS, swtpm 0.8.2 TPM 2.0, packages `anti-evil-maid-4.2.1-1.fc41` (signatures OK), `tboot-1.11.2-7.fc41`, `tpm2-tools-5.7-2.fc41` (aem-01-install.txt), no Intel TXT. qubes-doc HEAD 43dfee9c (unchanged), qubes-antievilmaid c085d776, qubes-fwupd 6029cc32.

## Heads observations (logs/heads-serial-no-trace.log, shots/)
- Owner flow: dom0 booted through Heads, disk unlocked with `/secret.key` (dom0-after-heads-boot.txt line 2 BOOT_ID e899cfc9..., dom0-cryptsetup-journal.txt), LightDM reached (shots/033, shots/057).
- Cases 1-6: Boot Hash Mismatch naming the file plus "This could indicate a compromise!" (line 8394 for grub.cfg; shots 034-040). Case 5b: line 13123 "failed the verification process AFTER package updates ran ... This is likely due to package triggers indracut ... You will need to update your checksums" with no compromise line (shot 039; compare shot 038).
- Case 7: PCR 6 extended with new LUKS header hash, then "WARNING: Encrypted disk keys have changed ..." and "ERROR: Failed to prepare TPM Disk Unlock Key for boot" (lines 15049-15055, shot 041).
- Case 8: "ERROR: Missing File! ... Otherwise this could indicate a compromise and you should select No" with Yes highlighted (line 16010, shot 043).
- Case 9: checksums pass (line 28478), then "ERROR: Invalid TPM counter state" (line 28481, shot 058).
- Kernel update: kernel-6.18.66-2 installed (dom0-kernel-update.txt), `smt=off` changed to `smt=on` in grub.cfg (same file lines 33-37); Heads listed 7 files (lines 21922-21928, shot 045); confirm screen shows only the kernel command line (shot 053); after re-sign dom0 runs 6.18.66-2 with `smt=on` in xen_commandline and the disk unlocked with /secret.key (dom0-after-kernel-update-resign.txt).
- Stale dialog: signing succeeded at 322.537 s and files moved (lines 22069-22083), then the same Boot Hash Mismatch with the 7 old files redrawn at 322.74 s (line 22092, shot 050).
- ISO check: UNSIGNED ISO WARNING (line 29525), user chose `d` (line 29533), initrd unpacked to /tmp/tmp.djhChF (line 29542); recovery shell screenshot 067 shows `/bin/lock_chip.sh` now a 91-byte marker script, `/tmp/tmp.djhChF` gone.
- fwupdtool hwids on the Heads-booted dom0: BiosVersion `Heads-v0.2.1-3340-gca3541e`, empty Family (dom0-heads-hwids.txt).

## fwupd observations (logs/, verification/)
- Run 4 (dom0 side under a pty): shipped G accepted and genuine ROM written (lines 39-40); shipped F1 refused "Copying metadata signature failed!!" (56); F2 refused CMS verify failure (80); F3 refused self-signed certificate in chain (104); upstream F1 without the wait fix refused "update-vm is not running!!" (120); upstream+fix G accepted (165-166); upstream+fix F1 "PASSED sha256: OK", "Heads Update == 0.2.9 available at .../boot-updates/0.2.9", "An update requires a reboot to complete. Do you want to restart now?", WRITTEN EVIL-ROM-ATTACKER-CONTROLLED (180-195); F2 and F3 refused "jcat-tool: Verification failed" (217, 255); upstream+fix F1 with /etc/pki/fwupd accepted and written (284-306).
- Run 2 (no pty): shipped G refused "unsuitable certificate purpose" (line 30); upstream+fix F1 failed with "qvm-run: error: --color-output must be used with --filter-escape-chars" then "Firmware download failed." (195-199).
- Cases (standin-evidence/cases.txt): G pkcs7+sha256; F1 sha256 only; F2 and F3 pkcs7+sha256 over the forged file; F2 reuses G's signature, F3 is signed by a second self-made CA.
- `_check_updatevm` three arms with a fake `xl` that sleeps 0.3 s: False, True, False (logs/check-updatevm-three-arms.txt); verifier's arms on 735f9a6: False, True, False (verification/01).
- Release tags (verification/01): 575b0f082 (jcat check) in 2.1.1-2.1.10 and HEAD; 3b632568a (removed the wait) only in HEAD; every tag lacks --filter-escape-chars on the download.
- qvm-run arms: pipe + shipped flags rc=2 "--color-output must be used with --filter-escape-chars"; pipe + fix gets past the check; terminal + shipped flags gets past (logs/qvm-run-color-arms.txt; second lab same, verification/02).
- Second lab (verification/02): R4.3.2 files unmodified (rpm -V clean); upstream 735f9a6 `_jcat_verification` with real /etc/pki/fwupd accepted a SHA-256-only jcat; shipped check refused a bogus .p7b.
- Path check (verification/01): LooseVersion raises TypeError on `../x` and `/x`; `99/../../x` passes the compare but `os.mkdir` of the joined path needs a missing `99` (verifier's note).

## AEM observations (QubesOS__qubes-antievilmaid__tpm2-walkthrough/logs)
- `cat /sys/class/tpm/tpm0/pcrs`: No such file or directory (aem-02-setup.txt line 2); `anti-evil-maid-tpm-setup -z` rc=0 (line 26); `anti-evil-maid-install /dev/sda2` rc=0 and tboot GRUB entries (lines 280-309).
- tboot: "ERR: CPU does not support SMX", "SINIT ACM not provided" (aem-serial.log 3962-3993). Unseal extends PCR 13 (aem-03 line 25), freshness token unsealing failed, expected on first boot (30-33).
- Seal at boot: journal shows only the service exiting with status 1 (aem-03 lines 37-46); by hand: "PCR sanity check failed! Bad PCRs: 17, 18, 19" all 0xFF..FF, rc=1 (aem-04-seal.txt). `message` goes to plymouth when plymouth runs (anti-evil-maid-lib lines 16-25).
- qubes-doc anti-evil-maid.rst line 16 and qubes-antievilmaid README line 19 say TPM 1.2 only; README step 2b is `cat /sys/class/tpm/tpm0/pcrs`.

## Dispositions and upstream state (16 Dec)
- linuxboot/heads#2280: ours, open, 0 comments, last edit 12 Dec (GitHub snapshot 13:45Z). Advisory 59 and proofs/linuxboot__heads__2280/ cover it.
- linuxboot/heads#1600: open, opened by a Heads maintainer on 2024-02-01, 1 comment, last update 2024-02-01 (API).
- QubesOS/qubes-doc#1774: open PR by another contributor, 0 comments, updated 2026-11-09 (API).
- fwupd unsigned jcat: no upstream issue; the issue form requires a human checkbox, so the item is held (JUDGE-QUEUE/held/EXP-U3-ver-fwupd-jcat-issue.md); earlier proof proofs/fwupd__fwupd__contrib-qubes-jcat-unsigned/.
- Non-security findings: tracker only (user decision of 14 Dec).
