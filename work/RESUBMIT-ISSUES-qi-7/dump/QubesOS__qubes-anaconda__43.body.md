dracut: do not autoload kickstart or drivers from OEMDRV [sec:mid]

Stop the installer from running `/ks.cfg` and unsigned driver-update RPMs from any attached `OEMDRV` volume when the boot entry didn't ask for it.

Without `inst.ks=` or `inst.dd`, upstream Anaconda's dracut hooks watch for a filesystem labelled `OEMDRV`. If one shows up, the installer runs its `/ks.cfg` as root (`%pre` in the installer, `%post` in the new dom0) and unpacks unsigned driver-update RPMs from it into the installer. Any qube can set that label on a block device attached to it, so a USB drive or second disk left connected during a (re)install can take it over. Nothing on screen shows that the volume was used.

Qubes doesn't need this: unattended installs use the GRUB "OEM installation" entry, which passes `inst.ks=hd:LABEL=QUBES_OEM` when a `QUBES_OEM` volume is present. Patch `0048` drops the two automatic `LABEL=OEMDRV` rules from `dracut/kickstart-genrules.sh` and `dracut/driver-updates-genrules.sh`. Explicit `inst.ks=hd:...` (the same code path the `QUBES_OEM` entry uses) and `inst.dd=` work as before. If you'd rather keep automatic driver-update disks, the `driver-updates-genrules.sh` hunk can be dropped on its own, but that half also installs unsigned code.

Tested by booting the official `Qubes-R4.3.2-x86_64.iso` kernel and Xen in KVM, with a 32 MiB FAT stick holding a `/ks.cfg` and an unsigned driver-update RPM. The "patched" runs use the ISO's `initrd.img` with the two hook scripts taken from an `anaconda-dracut` RPM built from this branch.

| Run (same stick, default boot arguments unless noted) | Driver-update RPM | `/ks.cfg` `%pre` | Installer |
|---|---|---|---|
| Stock initrd, stick labelled `OEMDRV` | runs as root | runs as root | automated install |
| Stock initrd, stick labelled `NOTOEM` (control) | ignored | ignored | interactive |
| Patched initrd, stick labelled `OEMDRV` | ignored | ignored | interactive |
| Patched initrd, `inst.ks=hd:LABEL=OEMDRV:/ks.cfg inst.dd=hd:LABEL=OEMDRV` | runs | runs | automated install |

With the exact default GRUB arguments (`quiet`), the patched initrd also reaches the graphical welcome screen ([screenshot](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e970615be0032ceb6324c143c15bdce27b775d09/proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/installer-welcome-gui.png)). In a Fedora 41 container, `rpmbuild -bp` applies all 48 patches with `--fuzz=0`, and the 23 upstream dracut kickstart unit tests pass. Not tested: a full disk install with the patched initrd, a rebuilt ISO, a `QUBES_OEM` install, or bare metal.

The branch merges cleanly with #42. R4.3 is affected too; on `release4.3`, which ends at `Patch0045`, the `anaconda.spec.in` hunk needs its context adjusted.

Full logs and the test RPM: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e970615be0032ceb6324c143c15bdce27b775d09/proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/README.md

Fixes QubesOS/qubes-issues#11406

<details><summary>Serial console: stock vs patched initrd with the same OEMDRV stick (excerpts, terminal escapes removed)</summary>

Stock `initrd.img` from the ISO:

```
[    0.667592] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
[   16.230233] usb-storage 2-1:1.0: USB Mass Storage device detected
[   17.331732] sd 7:0:0:0: [sda] Attached SCSI removable disk
EXP-U9-OEMDRV-DD: unsigned driver-update RPM from OEMDRV executed as uid=0 (root)
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
17:13:26 Running pre-installation scripts
EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=0 (root)
[anaconda]1:main* 2:shell  3:log  4:storage-log >Switch tab: Alt+Tab | Help: F1 17:13:28 Not asking for VNC because of an automated install
Startup finished in 210ms.
```

Patched initrd:

```
[    0.636093] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
[   16.335866] usb-storage 2-1:1.0: USB Mass Storage device detected
[   17.451565] sd 7:0:0:0: [sda] Attached SCSI removable disk
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
custom partitioning for full control over the disk layout. Would you like to useVNC mode instead?1) Start VNC
Startup finished in 214ms.
```

Stock initrd, same stick labelled `NOTOEM`:

```
[    0.653649] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
custom partitioning for full control over the disk layout. Would you like to useVNC mode instead?1) Start VNC
Startup finished in 203ms.
```

</details>

<details><summary>Regression: explicit inst.ks= and inst.dd= with the patched initrd, and build checks (excerpts)</summary>

```
[    0.631581] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=OEMDRV:/ks.cfg inst.dd=hd:LABEL=OEMDRV
EXP-U9-OEMDRV-DD: unsigned driver-update RPM from OEMDRV executed as uid=0 (root)
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
17:17:27 Running pre-installation scripts
EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=0 (root)
[anaconda]1:main* 2:shell  3:log  4:storage-log >Switch tab: Alt+Tab | Help: F1 17:17:29 Not asking for VNC because of an automated install
Startup finished in 234ms.
```

Fedora 41 container, `rpmbuild -bp` (last patches) and the upstream dracut tests:

```
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0047-pyanaconda-storage-platform-Raise-boot-to-2-GiB.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ /usr/lib/rpm/rpmuncompress /root/rpmbuild/SOURCES/0048-dracut-do-not-autoload-kickstart-or-drivers-from-OEM.patch
+ /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f
+ RPM_EC=0
++ jobs -p
+ exit 0

test_updates (test_parse_kickstart.ParseKickstartTestCase.test_updates) ... ok
test_url (test_parse_kickstart.ParseKickstartTestCase.test_url) ... ok

----------------------------------------------------------------------
Ran 23 tests in 2.940s

OK
```

</details>

Written with AI assistance.
