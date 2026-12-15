Stop the installer initramfs from automatically running `/ks.cfg` and unsigned driver-update RPMs from attached `OEMDRV` volumes when `inst.ks=` and `inst.dd=` were not requested.

Without `inst.ks=` or interactive `inst.dd`, upstream Anaconda's `50-kickstart-genrules.sh` and `55-driver-updates-genrules.sh` mount any block device labeled `OEMDRV`, run `/ks.cfg` (`%pre` and `%post`) as `root`, and extract unsigned RPMs from `rhdd3` / `rpms/x86_64/*.rpm` into `/updates` (overlaid onto the installer root filesystem) and `/run/install/dd_packages`. Nothing in GRUB or the installer UI indicates that an `OEMDRV` volume was loaded, and `ignore_oemdrv_disks()` hides `OEMDRV` disks from the Installation Destination spoke. A USB drive previously attached to an untrusted qube (for example a backup disk left plugged in during a reinstall) or an unformatted partition left by another OS on the machine can run arbitrary commands as root during installation.

Qubes OS already provides a visible GRUB entry for unattended installs via `QUBES_OEM` (`QubesOS/qubes-lorax-templates#19`, passing `inst.ks=hd:LABEL=QUBES_OEM`) and refuses to mount pre-existing partitions outside rescue mode (patch `0019`). Patch `0048` drops the automatic `LABEL=OEMDRV` kickstart and driver-update rules in `dracut/` while keeping explicit `inst.ks=` and `inst.dd=` working. If maintainers want to keep automatic `OEMDRV` driver-update disks, the `driver-updates-genrules.sh` hunk can be dropped, though `driver-updates` mounts `OEMDRV` read-write and extracts unsigned `installer-enhancement` binaries and libraries into `/updates`.

Tested under KVM by booting Xen `4.19.5` and Linux `6.18.51-1.qubes.fc41.x86_64` from the official `Qubes-R4.3.2-x86_64.iso` (`sha256: 13bc750b...726776`, `anaconda-41.35-3.fc41`, `dracut-103-4.fc41`) with a 32 MiB VFAT USB stick carrying both `/ks.cfg` and an unsigned `rhdd3` driver-update RPM, plus `rpmbuild -bp` (`patch -p1 --fuzz=0`) of all 48 patches and the 23 upstream dracut kickstart unit tests in a Fedora 41 container. Not tested: a full multi-gigabyte disk installation with the patched initrd or physical bare-metal boot. Full logs: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e970615be0032ceb6324c143c15bdce27b775d09/proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/README.md).

| Run | Initrd | USB Label | Extra Kernel Args | Unsigned `rhdd3` RPM (`uid=0`) | `/ks.cfg` `%pre` (`uid=0`) | Result |
|---|---|---|---|---|---|---|
| Before (stock) | Stock ISO `initrd.img` | `OEMDRV` | *(none)* | **Executed** | **Executed** | Silent `automatedInstall` |
| Control | Stock ISO `initrd.img` | `NOTOEM` | *(none)* | Ignored | Ignored | Normal interactive startup |
| After (this PR) | Patched `initrd.img` | `OEMDRV` | *(none)* | **Ignored** | **Ignored** | Normal interactive startup |
| Regression | Patched `initrd.img` | `OEMDRV` | `inst.ks=hd:LABEL=OEMDRV:/ks.cfg inst.dd=hd:LABEL=OEMDRV` | **Executed** | **Executed** | Explicit `inst.ks` and `inst.dd` work |
| After (default GRUB GUI) | Patched `initrd.img` | `OEMDRV` | `quiet` (exact default GRUB entry) | **Ignored** | **Ignored** | Normal graphical Welcome screen |

![Graphical Qubes OS R4.3.2 Welcome screen with patched initrd and OEMDRV USB stick ignored](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e970615be0032ceb6324c143c15bdce27b775d09/proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/installer-welcome-gui.png)

Merges cleanly with #42 (`git merge-tree` clean). R4.3 is affected; backporting to `release4.3` needs a 2-line context adjustment in `anaconda.spec.in` because `release4.3` currently ends at `Patch0045`.

Fixes QubesOS/qubes-issues#<ISSUE_NUMBER>

<details><summary>Before: stock Qubes-R4.3.2-x86_64.iso default boot with OEMDRV USB stick</summary>

```text
[    0.000000] Linux version 6.18.51-1.qubes.fc41.x86_64 (mockbuild@e2e76aaef52f4bc9be1fb6cb4f9a9659) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 SMP PREEMPT_DYNAMIC Sat Sep 12 20:19:12 UTC 2026
[    0.667592] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
[   16.230233] usb-storage 2-1:1.0: USB Mass Storage device detected
[   17.331732] sd 7:0:0:0: [sda] Attached SCSI removable disk
EXP-U9-OEMDRV-DD: unsigned driver-update RPM from OEMDRV executed as uid=0 (root)
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
17:13:26 Running pre-installation scripts
EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=0 (root)
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.[K
17:13:26 Running pre-installation scripts[K
[anaconda]1:main* 2:shell  3:log  4:storage-log >Switch tab: Alt+Tab | Help: F1 [m(B[?25h[9;1H17:13:28 Not asking for VNC because of an automated install
Startup finished in 210ms.
```

</details>

<details><summary>After: patched initrd default boot with same OEMDRV USB stick</summary>

```text
[    0.000000] Linux version 6.18.51-1.qubes.fc41.x86_64 (mockbuild@e2e76aaef52f4bc9be1fb6cb4f9a9659) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 SMP PREEMPT_DYNAMIC Sat Sep 12 20:19:12 UTC 2026
[    0.636093] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
[   16.335866] usb-storage 2-1:1.0: USB Mass Storage device detected
[   17.451565] sd 7:0:0:0: [sda] Attached SCSI removable disk
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.[K
custom partitioning for full control over the disk layout. Would you like to use[12;1HVNC mode instead?[14;1H1) Start VNC
Startup finished in 214ms.
```

</details>

<details><summary>Regression: patched initrd with explicit inst.ks= and inst.dd=</summary>

```text
[    0.000000] Linux version 6.18.51-1.qubes.fc41.x86_64 (mockbuild@e2e76aaef52f4bc9be1fb6cb4f9a9659) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 SMP PREEMPT_DYNAMIC Sat Sep 12 20:19:12 UTC 2026
[    0.631581] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=OEMDRV:/ks.cfg inst.dd=hd:LABEL=OEMDRV
[   15.974950] usb-storage 2-1:1.0: USB Mass Storage device detected
[   17.086531] sd 7:0:0:0: [sda] Attached SCSI removable disk
EXP-U9-OEMDRV-DD: unsigned driver-update RPM from OEMDRV executed as uid=0 (root)
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
17:17:27 Running pre-installation scripts
EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=0 (root)
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.[K
17:17:27 Running pre-installation scripts[K
[anaconda]1:main* 2:shell  3:log  4:storage-log >Switch tab: Alt+Tab | Help: F1 [m(B[?25h[9;1H17:17:29 Not asking for VNC because of an automated install
Startup finished in 234ms.
```

</details>

<details><summary>Fedora 41 rpmbuild -bp (--fuzz=0) and upstream dracut unit tests</summary>

```text
=== Running rpmbuild -bp --nodeps (verifying all 48 Qubes patches apply cleanly) ===
warning: Macro expanded in comment on line 191: %{nmver}

setting SOURCE_DATE_EPOCH=1797033600
Executing(%mkbuilddir): /bin/sh -e /var/tmp/rpm-tmp.ZCd67g
Executing(%prep): /bin/sh -e /var/tmp/rpm-tmp.qEaEgS
+ umask 022
+ cd /root/rpmbuild/BUILD/anaconda-41.35-build
+ cd /root/rpmbuild/BUILD/anaconda-41.35-build
+ rm -rf anaconda-41.35
+ /usr/lib/rpm/rpmuncompress -x /root/rpmbuild/SOURCES/anaconda-41.35.tar.bz2
+ STATUS=0
+ '[' 0 -ne 0 ']'
+ cd anaconda-41.35
+ /usr/bin/chmod -Rf a+rX,u+w,g-w,o-w .
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0001-profile-add-Qubes-OS.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0002-Allow-to-specify-default-thin-pool-name-and-size.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0003-Allow-to-provide-default_partitionning-based-on-sche.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0004-Support-for-adding-bootloader-options-in-configurati.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0005-Support-for-setting-encryption-from-configuration-fi.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0006-Support-for-setting-hostname-from-configuration-file.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0007-Use-grub-name-spaced-for-its-options.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0008-Ignore-empty-values-when-parsing-additional_default_.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0009-Fix-grub-config-setup-by-removing-non-xen-options.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0010-Add-skip_grub-parameter-and-allow-boot-encryption-an.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0011-Abort-installation-on-X-startup-fail.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0012-Mark-qubes-user-name-as-reserved.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0013-Check-add-user-to-wheel-and-qubes-groups.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0014-Make-sure-that-a-user-is-created-at-installation-tim.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0015-Drop-useless-on-Qubes-dependencies-on-network-filesy.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0016-Use-installer-kernel-parameters-as-default-for-insta.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0017-Generate-proper-extlinux.conf.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0018-root_password-remove-ssh-options.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0019-Do-not-mount-pre-existing-partitions-and-do-not-dete.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0020-Setup-grubx64.efi-directly-as-a-bootloader.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0021-enable-discard-option-for-dom0-filesystems-by-defaul.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0022-lvm-ensure-qubes-prefix-in-lvgroup-name.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0023-Resolve-filename-into-associated-loop-device.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0024-utils-avoid-adding-duplicated-kernel-entries.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0025-Use-kernel-install-instead-of-grubby-to-regenerate.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0026-Compute-template-RPMs-needed-spaces.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0027-dnfpayload-make-available-repos-for-post-scripts.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0028-Allow-to-skip-enabling-network-in-configuration-file.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0029-Drop-NTP-configuration-spoke.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0030-Simplify-USER-configuration-spoke.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0031-Setting-root-is-not-mandatory.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0032-Set-default-encryption-for-custom-partitioning-too.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0033-Apply-hidden_spokes-setting-to-standalone-spokes-too.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0034-Do-not-add-resume-to-the-kernel-cmdline.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0035-Add-support-for-fstype-in-default-partitioning-confi.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0036-Set-512-LUKS-sector-size-under-LVM.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0037-Restore-support-for-detection-of-unsupported-hardwar.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0038-check-for-Qubes-OS-hardware-required-features.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0039-Install-kernel-latest-package-via-requirements-inste.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0040-Verify-clock-against-ISO-creation.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0041-Retry-X-server-startup-and-recover-the-console-on-fa.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0042-Do-not-leak-installer-only-boot-options-into-the-ins.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0043-Fix-hidden_spokes-filtering-of-post-hub-standalone-s.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0044-Deduplicate-kernel-versions-not-kernel-paths.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0045-Fix-dead-GRUB-terminal-fallback-and-a-template-size-.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0046-inform-user-installer-is-completely-offline.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0047-pyanaconda-storage-platform-Raise-boot-to-2-GiB.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0048-dracut-do-not-autoload-kickstart-or-drivers-from-OEM.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ RPM_EC=0
++ jobs -p
+ exit 0

RPM build warnings:
    Macro expanded in comment on line 191: %{nmver}

=== Running upstream dracut kickstart unit tests ===
test_bootloader (test_parse_kickstart.ParseKickstartTestCase.test_bootloader) ... ok
test_cdrom (test_parse_kickstart.ParseKickstartTestCase.test_cdrom) ... ok
test_displaymode (test_parse_kickstart.ParseKickstartTestCase.test_displaymode) ... ok
test_displaymode_2 (test_parse_kickstart.ParseKickstartTestCase.test_displaymode_2) ... ok
test_displaymode_3 (test_parse_kickstart.ParseKickstartTestCase.test_displaymode_3) ... ok
test_driverdisk (test_parse_kickstart.ParseKickstartTestCase.test_driverdisk) ... ok
test_driverdisk_2 (test_parse_kickstart.ParseKickstartTestCase.test_driverdisk_2) ... ok
test_harddrive (test_parse_kickstart.ParseKickstartTestCase.test_harddrive) ... ok
test_mediacheck (test_parse_kickstart.ParseKickstartTestCase.test_mediacheck) ... ok
test_network (test_parse_kickstart.ParseKickstartTestCase.test_network) ... ok
test_network_2 (test_parse_kickstart.ParseKickstartTestCase.test_network_2) ... ok
test_network_bond (test_parse_kickstart.ParseKickstartTestCase.test_network_bond) ... ok
test_network_bond_2 (test_parse_kickstart.ParseKickstartTestCase.test_network_bond_2) ... ok
test_network_bond_3 (test_parse_kickstart.ParseKickstartTestCase.test_network_bond_3) ... ok
test_network_bridge (test_parse_kickstart.ParseKickstartTestCase.test_network_bridge) ... ok
test_network_ipv6_only (test_parse_kickstart.ParseKickstartTestCase.test_network_ipv6_only) ... ok
test_network_static (test_parse_kickstart.ParseKickstartTestCase.test_network_static) ... ok
test_network_team (test_parse_kickstart.ParseKickstartTestCase.test_network_team) ... parse-kickstart ERROR: Network team configuration from kickstart in initramfs is not supported.
ok
test_network_vlan (test_parse_kickstart.ParseKickstartTestCase.test_network_vlan) ... parse-kickstart ERROR: Network vlan configuration from kickstart in initramfs is not supported.
ok
test_nfs (test_parse_kickstart.ParseKickstartTestCase.test_nfs) ... ok
test_nfs_2 (test_parse_kickstart.ParseKickstartTestCase.test_nfs_2) ... ok
test_updates (test_parse_kickstart.ParseKickstartTestCase.test_updates) ... ok
test_url (test_parse_kickstart.ParseKickstartTestCase.test_url) ... ok

----------------------------------------------------------------------
Ran 23 tests in 2.940s

OK
['ip=ens3:dhcp: bootdev=ens3']
=== Installing patched dracut hooks & building test driver-update RPM ===
warning: %source_date_epoch_from_changelog is set, but %changelog has no entries to take a date from
Executing(%mkbuilddir): /bin/sh -e /var/tmp/rpm-tmp.x3SgAm
Executing(%install): /bin/sh -e /var/tmp/rpm-tmp.N4BCgm
+ umask 022
+ cd /root/rpmbuild/BUILD/oemdrv-dd-marker-1.0-build
+ '[' /root/rpmbuild/BUILD/oemdrv-dd-marker-1.0-build/BUILDROOT '!=' / ']'
+ rm -rf /root/rpmbuild/BUILD/oemdrv-dd-marker-1.0-build/BUILDROOT
++ dirname /root/rpmbuild/BUILD/oemdrv-dd-marker-1.0-build/BUILDROOT
+ mkdir -p /root/rpmbuild/BUILD/oemdrv-dd-marker-1.0-build
+ mkdir /root/rpmbuild/BUILD/oemdrv-dd-marker-1.0-build/BUILDROOT
+ CFLAGS='-O2 -flto=auto -ffat-lto-objects -fexceptions -g -grecord-gcc-switches -pipe -Wall -Werror=format-security -Wp,-U_FORTIFY_SOURCE,-D_FORTIFY_SOURCE=3 -Wp,-D_GLIBCXX_ASSERTIONS -specs=/usr/lib/rpm/redhat/redhat-hardened-cc1 -fstack-protector-strong -specs=/usr/lib/rpm/redhat/redhat-annobin-cc1  -m64 -march=x86-64 -mtune=generic -fasynchronous-unwind-tables -fstack-clash-protection -fcf-protection -mtls-dialect=gnu2 -fno-omit-frame-pointer -mno-omit-leaf-frame-pointer '
+ export CFLAGS
+ CXXFLAGS='-O2 -flto=auto -ffat-lto-objects -fexceptions -g -grecord-gcc-switches -pipe -Wall -Werror=format-security -Wp,-U_FORTIFY_SOURCE,-D_FORTIFY_SOURCE=3 -Wp,-D_GLIBCXX_ASSERTIONS -specs=/usr/lib/rpm/redhat/redhat-hardened-cc1 -fstack-protector-strong -specs=/usr/lib/rpm/redhat/redhat-annobin-cc1  -m64 -march=x86-64 -mtune=generic -fasynchronous-unwind-tables -fstack-clash-protection -fcf-protection -mtls-dialect=gnu2 -fno-omit-frame-pointer -mno-omit-leaf-frame-pointer '
+ export CXXFLAGS
+ FFLAGS='-O2 -flto=auto -ffat-lto-objects -fexceptions -g -grecord-gcc-switches -pipe -Wall -Wp,-U_FORTIFY_SOURCE,-D_FORTIFY_SOURCE=3 -Wp,-D_GLIBCXX_ASSERTIONS -specs=/usr/lib/rpm/redhat/redhat-hardened-cc1 -fstack-protector-strong -specs=/usr/lib/rpm/redhat/redhat-annobin-cc1  -m64 -march=x86-64 -mtune=generic -fasynchronous-unwind-tables -fstack-clash-protection -fcf-protection -mtls-dialect=gnu2 -fno-omit-frame-pointer -mno-omit-leaf-frame-pointer -I/usr/lib64/gfortran/modules '
+ export FFLAGS
+ FCFLAGS='-O2 -flto=auto -ffat-lto-objects -fexceptions -g -grecord-gcc-switches -pipe -Wall -Wp,-U_FORTIFY_SOURCE,-D_FORTIFY_SOURCE=3 -Wp,-D_GLIBCXX_ASSERTIONS -specs=/usr/lib/rpm/redhat/redhat-hardened-cc1 -fstack-protector-strong -specs=/usr/lib/rpm/redhat/redhat-annobin-cc1  -m64 -march=x86-64 -mtune=generic -fasynchronous-unwind-tables -fstack-clash-protection -fcf-protection -mtls-dialect=gnu2 -fno-omit-frame-pointer -mno-omit-leaf-frame-pointer -I/usr/lib64/gfortran/modules '
+ export FCFLAGS
+ VALAFLAGS=-g
+ export VALAFLAGS
+ RUSTFLAGS='-Copt-level=3 -Cdebuginfo=2 -Ccodegen-units=1 -Cstrip=none -Cforce-frame-pointers=yes -Clink-arg=-specs=/usr/lib/rpm/redhat/redhat-package-notes --cap-lints=warn'
+ export RUSTFLAGS
+ LDFLAGS='-Wl,-z,relro -Wl,--as-needed  -Wl,-z,pack-relative-relocs -Wl,-z,now -specs=/usr/lib/rpm/redhat/redhat-hardened-ld -specs=/usr/lib/rpm/redhat/redhat-annobin-cc1  -Wl,--build-id=sha1 -specs=/usr/lib/rpm/redhat/redhat-package-notes '
+ export LDFLAGS
+ LT_SYS_LIBRARY_PATH=/usr/lib64:
+ export LT_SYS_LIBRARY_PATH
+ CC=gcc
+ export CC
+ CXX=g++
+ export CXX
+ mkdir -p /root/rpmbuild/BUILD/oemdrv-dd-marker-1.0-build/BUILDROOT/usr/lib/systemd/system/anaconda.service.d
+ cat
+ /usr/lib/rpm/check-buildroot
+ /usr/lib/rpm/redhat/brp-ldconfig
+ /usr/lib/rpm/brp-compress
+ /usr/lib/rpm/brp-strip /usr/bin/strip
+ /usr/lib/rpm/brp-strip-comment-note /usr/bin/strip /usr/bin/objdump
+ /usr/lib/rpm/redhat/brp-strip-lto /usr/bin/strip
+ /usr/lib/rpm/brp-strip-static-archive /usr/bin/strip
+ /usr/lib/rpm/check-rpaths
+ /usr/lib/rpm/redhat/brp-mangle-shebangs
+ /usr/lib/rpm/brp-remove-la-files
+ env /usr/lib/rpm/redhat/brp-python-bytecompile '' 1 0 -j32
+ /usr/lib/rpm/redhat/brp-python-hardlink
+ /usr/bin/add-determinism --brp -j32 /root/rpmbuild/BUILD/oemdrv-dd-marker-1.0-build/BUILDROOT
Scanned 6 directories and 1 files,
               processed 0 inodes,
               0 modified (0 replaced + 0 rewritten),
               0 unsupported format, 0 errors
Processing files: oemdrv-dd-marker-1.0-1.x86_64
Provides: installer-enhancement = 19.0 oemdrv-dd-marker = 1.0-1 oemdrv-dd-marker(x86-64) = 1.0-1
Requires(rpmlib): rpmlib(CompressedFileNames) <= 3.0.4-1 rpmlib(FileDigests) <= 4.6.0-1 rpmlib(PayloadFilesHavePrefix) <= 4.0-1
Checking for unpackaged file(s): /usr/lib/rpm/check-files /root/rpmbuild/BUILD/oemdrv-dd-marker-1.0-build/BUILDROOT
Wrote: /root/rpmbuild/RPMS/x86_64/oemdrv-dd-marker-1.0-1.x86_64.rpm
Executing(rmbuild): /bin/sh -e /var/tmp/rpm-tmp.Z9PzPd
+ umask 022
+ cd /root/rpmbuild/BUILD/oemdrv-dd-marker-1.0-build
+ test -d /root/rpmbuild/BUILD/oemdrv-dd-marker-1.0-build
+ /usr/bin/chmod -Rf a+rX,u+w,g-w,o-w /root/rpmbuild/BUILD/oemdrv-dd-marker-1.0-build
+ rm -rf /root/rpmbuild/BUILD/oemdrv-dd-marker-1.0-build
+ RPM_EC=0
++ jobs -p
+ exit 0

RPM build warnings:
    %source_date_epoch_from_changelog is set, but %changelog has no entries to take a date from
```

</details>

Written with AI assistance.
