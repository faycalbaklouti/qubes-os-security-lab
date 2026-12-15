# Verified facts for the rewrite of QubesOS/qubes-issues#11407 (internal; sources in brackets)

## Thread state (GitHub API, read 2026-12-14T15:58Z)
- Issue open, 0 comments, author faycalbaklouti, type Bug. Labels: P: default (template), needs diagnosis, C: storage, affects-4.3 (andrewdavidwong, 13 Dec). No `security` label. Timeline links only our PR QubesOS/qubes-core-admin-linux#255.
- #255: open, head 696df560, no reviews, one comment by marmarek, 2026-12-13T20:45:39Z: "This might work as a temporary solution, but for the signed UKI build the no-hostonly mode should also be fully functional. I guess that means providing list of devices for LVM via cmdline." [pr255-maintainer-comment.md]

## The bug (unchanged since filing)
- dom0's `/etc/lvm/devices/system.devices` lists only the dom0 LUKS container (`IDTYPE=crypt_uuid`), so LVM in the running dom0 ignores PVs on other disks. dracut 103 doesn't copy that file into the initramfs, so LVM there activates a `qubes_dom0` VG from any block device the initramfs has a driver for. Second-disk route shown earlier [the two record links in current-body.md].

## SD card route [finding-01-report.md; EXP-U32 proof README.md; verifier SUMMARY.md and logs]
- PCI SD readers stay in dom0 on R4.3.2: with `rd.qubes.hide_all_usb`, `qubes-pciback.sh` hides only PCI classes 02 (network) and 0c03 (USB) [source-and-dups.txt, qubes-core-admin-linux f2120f6]. SD host controllers (class 0805, `sdhci-pci`; Realtek class ff00, `rtsx_pci`) are not hidden.
- A hostonly initramfs packs `mmc_block` when it is loaded. It stays loaded once a card was used since boot, also after the card is removed: an independent run removed the card, checked the slot was empty with `mmc_block` still loaded, ran `kernel-install add`, and the new initramfs had `mmc_block.ko` [verifier part1d log].
- `dracut --no-hostonly` always packs `mmc_block.ko` and never the devices file [verifier part2b log]. The signed UKI embeds a no-hostonly initramfs built on the build host [REV-255-UKI SUMMARY, quoted in REV-255-FABLE PLAN.md].
- Run 1, stock qubes-core-dom0-linux 4.3.26-1: card inserted, `kernel-install add` (as the kernel package does), reboot with the card left in, normal passphrase typed. The card's root booted: `EXT4-fs (dm-0): mounted filesystem fd013807-...` (the card's file system), the card's test init printed that it is PID 1, that the hypervisor is Xen, and that `/dev/mapper/luks-40b2c296-...` is readable with sector 1 starting "LABELONE", type "LVM2 001" (dom0's own LVM label inside the unlocked LUKS volume) [stock-com1-this-boot.log lines 1056-1081].
- Run 1 with #255's hostonly change: before the passphrase `Volume group "qubes_dom0" not found` for the card; dom0's own root (`31984903-...`) booted; running dom0 logged `/dev/mmcblk0 excluded: device is not in devices file` [p255 logs].
- Run 1 with the stock files restored (`rpm -V` clean): the card's root booted again; the initramfs was byte-identical to the stock arm's (sha256 329abcc5...) [revert logs, rpm-restore.txt].
- Run 2, independent card image and test init: card removed before `kernel-install add`, then reinserted for the boot: the card's root booted and read the LUKS label; a `dracut --no-hostonly` initramfs built in dom0: the card's root booted; #255 hostonly: dom0's own root [verifier SUMMARY matrix, logs].
- Environment of both runs: Qubes OS 4.3.2 in KVM, dom0 kernel 6.18.64-1.qubes.fc41, Xen 4.19.6, dracut-103-4.fc41, lvm2-2.03.25-4.fc41, qubes-core-dom0-linux-4.3.26-1; emulated QEMU `sdhci-pci` reader (1b36:0007, class 0805) bound to `sdhci-pci` in dom0; `rd.qubes.hide_all_usb` on the command line.
- Qube access: `qvm-block attach <qube> dom0:mmcblk0` gave a Debian qube the card read-write as `xvdi`; the qube mounted it and wrote a file [normaluse-run.txt]. The boot-test cards were written on the KVM host with the same LVM layout, not from inside a qube.

## Anti Evil Maid [qubes-antievilmaid origin/main c085d77, source-and-dups.txt; not tested live]
- `anti-evil-maid-check-mount-devs.service`: `ConditionKernelCommandLine=aem.uuid`, `After=dracut-initqueue.service`, `After=cryptsetup.target`, `Before=initrd-root-fs.target sysroot.mount swap.target`.
- The script resolves `root=` and each `rd.lvm.lv`, walks the device-mapper slaves, and calls `die "AEM: (bogus?) root device found not encrypted!"` (or the `rd.lvm.lv` variant) unless the chain reaches a `crypt` target. A root LV directly on `mmcblk0` fails that check.
- AEM's secret is still shown before the passphrase, because no measured file changes [verifier SUMMARY].

## Not covered by any run
Real hardware; Realtek `rtsx_pci` readers (same `mmc_block`, by source); AEM live; the signed UKI image itself under UEFI; Heads; a card written from inside a qube and then booted.

## Fix status [REV-255-FABLE PLAN.md, test-results.md; in progress, push and reply not before 2026-12-14T20:46Z]
One commit that replaces 696df560: hostonly images get the host's devices file; a no-hostonly image gets a cmdline hook that writes a devices file from the LUKS devices named on the kernel command line (`rd.luks.uuid=`, `rd.luks.name=`, `luks.uuid=`, `luks.name=`). 21 boots with a second disk (not an SD card) as expected. Limitation: a root volume that needs a PV outside the named LUKS devices doesn't boot from a no-hostonly image; the reply asks marmarek about an explicit option. The design may still change before release.

## Models [aws2 transcripts, RESUBMIT-ATTRIB attribution.json]
Second-disk finding: Claude Fable 5.2; its verification: Gemini 4 Carbon; review: Claude Opus 5.5. SD card finding: Claude Opus 5.5 (93.8% of messages) and Gemini 4 Neon (6.2%); its verification: Gemini 4 Neon (100%). This text: Claude Opus 5.5 (Claude Fable 5.2 declined the turn).
