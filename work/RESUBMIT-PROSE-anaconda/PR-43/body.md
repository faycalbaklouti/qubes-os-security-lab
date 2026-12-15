The installer runs a kickstart and applies driver-update packages from any attached volume labeled OEMDRV, although no boot option asks for that and the boot menu doesn't show it.

Security grounds: the attacker is a compromised qube that can write to a USB drive, such as sys-usb or an app qube the drive was attached to. It can make the installer run code as root by labeling the drive OEMDRV and putting a kickstart and a driver-update package on it. Both run before dom0 is installed if the drive is still attached when someone boots the installer with a default entry. Nothing has to be typed. Such a boot is rare, but the behaviour is on by default. I showed this with the released R4.3.2 installer in a KVM VM, where a `%pre` script from the kickstart and a command from the unsigned driver-update package both ran as uid 0.

Two rules in the dracut stage of upstream Anaconda act on that label. One loads `/ks.cfg` when no kickstart was requested. The other applies driver updates unless the driver disk menu was requested, so it also runs on the "OEM installation (with kickstart file)" entry. The driver-update tool doesn't check package signatures. Both rules go, as [agreed on the issue](https://github.com/QubesOS/qubes-issues/issues/11406#issuecomment-7657964567), since Qubes OS has that visible entry for unattended installs. Boots that name no driver disk also no longer wait up to 5 seconds for disks.

CI's own build scripts build the branch, and the two hook scripts in that build are byte-identical to the ones I booted ([test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/928310e1899ced504f4fa5a33775a864faf01f2a/proofs/QubesOS__qubes-anaconda__43/README.md)). With them appended to the initrd of the R4.3.2 ISO, the same boot ran neither the kickstart nor the driver update. The boot still ran both with the scripts built from `main`, which is also the change reverted. Other boots with the change show that a requested kickstart, a requested driver disk, the driver disk menu and the OEM entry still work. Each boot stopped once the result was on the console, so no install ran to the end.

On `release4.3`, which ends at Patch0045, the patch file applies as it is and only its spec line needs another number.

<details><summary>Before: R4.3.2 ISO as released, default entry's arguments, OEMDRV drive attached</summary>

```
$ qemu-system-x86_64 -name default-stock -no-user-config -nodefaults -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx -smp 4 -m 6144 -kernel /lab/boot/xen -append console=com1 com1=115200,8n1 smt=off -initrd /lab/boot/vmlinuz inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0,/lab/boot/initrd.img -device virtio-scsi-pci,id=scsi0 -drive file=/lab/iso/Qubes-R4.3.2-x86_64.iso,format=raw,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0 -net none -no-reboot -display none -vga std -serial file:/lab/runs43/default-stock/serial.log -pidfile /lab/runs43/default-stock/qemu.pid -device qemu-xhci,id=xhci -drive if=none,id=stick0,file=/lab/media/stick-oemdrv.img,format=raw,readonly=on -device usb-storage,bus=xhci.0,drive=stick0,removable=on

[serial console from line 1613 to the end of the run, terminal control sequences and empty lines removed; ended by: stop pattern seen, 45 s settle]
[   33.592357] systemd-journald[2017]: Received client request to flush runtime journal.
DD-MARKER: driver-update RPM from the OEMDRV volume ran as uid=0
[anaconda]1:main* 2:shell  3:log  4:storage-log  5:program-log  6:packaging-log 
[anaconda]1:main* 2:shell  3:log  4:storage-log  5:program-log  6:packaging-log [anaconda]1:main* 2:shell  3:log  4:storage-log >Switch tab: Alt+Tab | Help: F1 Starting installer, one moment...
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 * installation log files are stored in /tmp during the installation
 * shell is available on TTY2 and in second TMUX pane (ctrl+b, then press 2)
 * if the graphical installation interface fails to start, try again with the
   inst.text bootoption to start text installation
 * when reporting a bug add logs from /tmp as separate text/plain attachments
Starting installer, one moment...
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 * installation log files are stored in /tmp during the installation
 * shell is available on TTY2 and in second TMUX pane (ctrl+b, then press 2)
 * if the graphical installation interface fails to start, try again with the
   inst.text bootoption to start text installation
 * when reporting a bug add logs from /tmp as separate text/plain attachments
[anaconda]1:main* 2:shell  3:log  4:storage-log >Switch tab: Alt+Tab | Help: F1 16:28:45 Running pre-installation scripts
KS-MARKER: /ks.cfg from the OEMDRV volume ran as uid=0
16:28:47 Not asking for VNC because of an automated install
Failed to adjust memory pressure threshold, ignoring: Device or resource busy
Queued start job for default target default.target.
Failed to adjust memory pressure threshold, ignoring: Device or resource busy
Startup finished in 252ms.
================================================================================================================================================================Please provide a default LUKS passphrase for all devices you want to encrypt.
You will have to type it twice.Passphrase: 
```

</details>

<details><summary>Before, same boot with the hook scripts built from main (also the reverted tree)</summary>

```
$ qemu-system-x86_64 -name default-main -no-user-config -nodefaults -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx -smp 4 -m 6144 -kernel /lab/boot/xen -append console=com1 com1=115200,8n1 smt=off -initrd /lab/boot/vmlinuz inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0,/lab/boot/initrd-main.img -device virtio-scsi-pci,id=scsi0 -drive file=/lab/iso/Qubes-R4.3.2-x86_64.iso,format=raw,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0 -net none -no-reboot -display none -vga std -serial file:/lab/runs43/default-main/serial.log -pidfile /lab/runs43/default-main/qemu.pid -device qemu-xhci,id=xhci -drive if=none,id=stick0,file=/lab/media/stick-oemdrv.img,format=raw,readonly=on -device usb-storage,bus=xhci.0,drive=stick0,removable=on

[serial console from line 1592 to the end of the run, terminal control sequences and empty lines removed; ended by: stop pattern seen, 45 s settle]
[   30.963731] systemd-journald[2005]: Received client request to flush runtime journal.
DD-MARKER: driver-update RPM from the OEMDRV volume ran as uid=0
[anaconda]1:main* 2:shell  3:log  4:storage-log  5:program-log  6:packaging-log 
[anaconda]1:main* 2:shell  3:log  4:storage-log  5:program-log  6:packaging-log [anaconda]1:main* 2:shell  3:log  4:storage-log >Switch tab: Alt+Tab | Help: F1 Starting installer, one moment...
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 * installation log files are stored in /tmp during the installation
 * shell is available on TTY2 and in second TMUX pane (ctrl+b, then press 2)
 * if the graphical installation interface fails to start, try again with the
   inst.text bootoption to start text installation
 * when reporting a bug add logs from /tmp as separate text/plain attachments
Starting installer, one moment...
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 * installation log files are stored in /tmp during the installation
 * shell is available on TTY2 and in second TMUX pane (ctrl+b, then press 2)
 * if the graphical installation interface fails to start, try again with the
   inst.text bootoption to start text installation
 * when reporting a bug add logs from /tmp as separate text/plain attachments
[anaconda]1:main* 2:shell  3:log  4:storage-log >Switch tab: Alt+Tab | Help: F1 16:30:18 Running pre-installation scripts
KS-MARKER: /ks.cfg from the OEMDRV volume ran as uid=0
16:30:20 Not asking for VNC because of an automated install
Failed to adjust memory pressure threshold, ignoring: Device or resource busy
Queued start job for default target default.target.
Failed to adjust memory pressure threshold, ignoring: Device or resource busy
Startup finished in 257ms.
================================================================================================================================================================Please provide a default LUKS passphrase for all devices you want to encrypt.
You will have to type it twice.Passphrase: 
```

</details>

<details><summary>After: same boot with the hook scripts built from the change</summary>

```
$ qemu-system-x86_64 -name default-pr43 -no-user-config -nodefaults -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx -smp 4 -m 6144 -kernel /lab/boot/xen -append console=com1 com1=115200,8n1 smt=off -initrd /lab/boot/vmlinuz inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0,/lab/boot/initrd-pr43.img -device virtio-scsi-pci,id=scsi0 -drive file=/lab/iso/Qubes-R4.3.2-x86_64.iso,format=raw,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0 -net none -no-reboot -display none -vga std -serial file:/lab/runs43/default-pr43/serial.log -pidfile /lab/runs43/default-pr43/qemu.pid -device qemu-xhci,id=xhci -drive if=none,id=stick0,file=/lab/media/stick-oemdrv.img,format=raw,readonly=on -device usb-storage,bus=xhci.0,drive=stick0,removable=on

[serial console from line 1677 to the end of the run, terminal control sequences and empty lines removed; ended by: stop pattern seen, 45 s settle]
[anaconda]1:main* 2:shell  3:log  4:storage-log  5:program-log  6:packaging-log [anaconda]1:main* 2:shell  3:log  4:storage-log >Switch tab: Alt+Tab | Help: F1 Starting installer, one moment...
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 * installation log files are stored in /tmp during the installation
 * shell is available on TTY2 and in second TMUX pane (ctrl+b, then press 2)
 * if the graphical installation interface fails to start, try again with the
   inst.text bootoption to start text installation
 * when reporting a bug add logs from /tmp as separate text/plain attachments
Starting installer, one moment...
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 * installation log files are stored in /tmp during the installation
 * shell is available on TTY2 and in second TMUX pane (ctrl+b, then press 2)
 * if the graphical installation interface fails to start, try again with the
   inst.text bootoption to start text installation
 * when reporting a bug add logs from /tmp as separate text/plain attachments
[anaconda]1:main* 2:shell  3:log  4:storage-log >Switch tab: Alt+Tab | Help: F1 ================================================================================================================================================================Failed to adjust memory pressure threshold, ignoring: Device or resource busy
Text mode provides a limited set of installation options. It does not offer
custom partitioning for full control over the disk layout. Would you like to useVNC mode instead?1) Start VNC
2) Use text modePlease make a selection from the above ['c' to continue, 'q' to quit, 'r' to
refresh]: Queued start job for default target default.target.
Failed to adjust memory pressure threshold, ignoring: Device or resource busy
Startup finished in 227ms.
```

</details>

<details><summary>Regression: the other 12 boots (requested kickstart, requested driver disk, menu, OEM entry, no drive, media check)</summary>

```
run                    KS     DD    OEM   menu  started  hub   ended  arguments added to the default entry's
default-stock          1      1     0     0     2        0     stop   -
default-main           1      1     0     0     2        0     stop   -
default-pr43           0      0     0     0     2        1     stop   -
control-notoem-stock   0      0     0     0     2        1     stop   -
nostick-pr43           0      0     0     0     2        1     stop   -
ks-only-main           1      1     0     0     2        0     stop   inst.ks=hd:LABEL=OEMDRV:/ks.cfg
ks-only-pr43           1      0     0     0     2        0     stop   inst.ks=hd:LABEL=OEMDRV:/ks.cfg
dd-only-main           1      1     0     0     2        0     stop   inst.dd=hd:LABEL=OEMDRV
dd-only-pr43           0      1     0     0     2        1     stop   inst.dd=hd:LABEL=OEMDRV
dd-menu-main           0      0     0     1     0        0     stop   inst.dd
dd-menu-pr43           0      0     0     1     0        0     stop   inst.dd
qubes-oem-main         0      1     1     0     2        0     stop   inst.ks=hd:LABEL=QUBES_OEM
qubes-oem-pr43         0      0     1     0     2        0     stop   inst.ks=hd:LABEL=QUBES_OEM
menu-default-stock     1      1     0     0     2        0     stop   rd.live.check quiet
menu-default-pr43      0      0     0     0     2        1     stop   rd.live.check quiet

Columns: how often each marker and each console line occurs in the run's serial log.
KS = kickstart from the OEMDRV drive, DD = driver update from it, OEM = kickstart from the QUBES_OEM drive,
menu = driver disk menu, started = the installer's start line (printed twice per boot), hub = the installer's first question.

== control-notoem-stock (dom0 kernel arguments: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0)
 1681: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 1695: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 1745: Please make a selection from the above ['c' to continue, 'q' to quit, 'r' to

== nostick-pr43 (dom0 kernel arguments: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0)
 1606: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 1620: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 1674: Please make a selection from the above ['c' to continue, 'q' to quit, 'r' to

== ks-only-main (dom0 kernel arguments: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=OEMDRV:/ks.cfg)
 1607: DD-MARKER: driver-update RPM from the OEMDRV volume ran as uid=0
 1703: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 1717: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 1763: KS-MARKER: /ks.cfg from the OEMDRV volume ran as uid=0
 1764: 16:36:08 Not asking for VNC because of an automated install

== ks-only-pr43 (dom0 kernel arguments: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=OEMDRV:/ks.cfg)
 1695: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 1709: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 1755: KS-MARKER: /ks.cfg from the OEMDRV volume ran as uid=0
 1756: 16:37:30 Not asking for VNC because of an automated install

== dd-only-main (dom0 kernel arguments: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.dd=hd:LABEL=OEMDRV)
 1587: DD-MARKER: driver-update RPM from the OEMDRV volume ran as uid=0
 1683: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 1697: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 1743: KS-MARKER: /ks.cfg from the OEMDRV volume ran as uid=0
 1744: 16:39:06 Not asking for VNC because of an automated install

== dd-only-pr43 (dom0 kernel arguments: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.dd=hd:LABEL=OEMDRV)
 1586: DD-MARKER: driver-update RPM from the OEMDRV volume ran as uid=0
 1682: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 1696: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 1744: 2) Use text modePlease make a selection from the above ['c' to continue, 'q' to quit, 'r' to

== dd-menu-main (dom0 kernel arguments: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.dd)
 1409: (Page 1 of 1) Driver disk device selection

== dd-menu-pr43 (dom0 kernel arguments: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.dd)
 1408: (Page 1 of 1) Driver disk device selection

== qubes-oem-main (dom0 kernel arguments: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=QUBES_OEM)
 1649: DD-MARKER: driver-update RPM from the OEMDRV volume ran as uid=0
 1745: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 1759: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 1805: OEM-MARKER: /ks.cfg from the QUBES_OEM volume ran as uid=0
 1806: 16:46:56 Not asking for VNC because of an automated install

== qubes-oem-pr43 (dom0 kernel arguments: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=QUBES_OEM)
 1708: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 1722: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
 1768: OEM-MARKER: /ks.cfg from the QUBES_OEM volume ran as uid=0
 1769: 16:48:22 Not asking for VNC because of an automated install

== menu-default-stock (dom0 kernel arguments: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 rd.live.check quiet)
  172: The media check is complete, the result is: PASS.
  178: DD-MARKER: driver-update RPM from the OEMDRV volume ran as uid=0
  274: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
  288: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
  334: KS-MARKER: /ks.cfg from the OEMDRV volume ran as uid=0
  335: 16:57:16 Not asking for VNC because of an automated install

== menu-default-pr43 (dom0 kernel arguments: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 rd.live.check quiet)
  172: The media check is complete, the result is: PASS.
  272: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
  286: anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
  336: 2) Use text modePlease make a selection from the above ['c' to continue, 'q' to quit, 'r' to
```

</details>

<details><summary>Build: CI's prepare and build scripts (host-fc41) on the tested tree</summary>

```
source: 6f2df2239040e6250bb6576ba08f758e73c4dbf4 tree 0b28108a4026929e8a37962504ad5c2707c42f8b Do not auto-load kickstart or driver updates from OEMDRV
qubes-builderv2: 12fc331 2026-12-01
qubes-continuous-integration: 47b178b 2026-11-26
+ ./qb -o executor:type=podman -o executor:options:base_url=unix:///work/qb/podman-pr43.sock -o executor:options:image=localhost/qubes-builder-fedora:latest -o +components+anaconda -c anaconda package fetch
+ ./qb -o executor:type=podman -o executor:options:base_url=unix:///work/qb/podman-pr43.sock -o executor:options:image=localhost/qubes-builder-fedora:latest -o +components+anaconda -c anaconda -d host-fc41 package build
[38;5;246m17:31:50 [96m[qb.source_rpm.anaconda.host-fc41.prep] [38;5;246mWrote: /builddir/build/SRPMS/anaconda-41.35-4.1001.fc41.src.rpm[0m
[38;5;246m17:32:06 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/SRPMS/anaconda-41.35-4.1001.fc41.src.rpm[0m
[38;5;246m17:33:21 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/SRPMS/anaconda-41.35-4.1001.fc41.src.rpm[0m
[38;5;246m17:34:11 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m17:34:11 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-live-41.35-4.1001.fc41.noarch.rpm[0m
[38;5;246m17:34:11 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-install-img-deps-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m17:34:11 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-widgets-devel-debuginfo-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m17:34:11 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-widgets-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m17:34:11 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-debuginfo-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m17:34:11 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-core-debuginfo-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m17:34:11 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-install-env-deps-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m17:34:11 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-debugsource-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m17:34:11 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-dracut-debuginfo-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m17:34:11 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-dracut-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m17:34:11 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-widgets-devel-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m17:34:11 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-widgets-debuginfo-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m17:34:11 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-tui-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m17:34:12 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-gui-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m17:34:15 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-core-41.35-4.1001.fc41.x86_64.rpm[0m
CI-BUILD-OK pr43
CI-BUILD-EXIT pr43 0

$ sha256sum of the two hook scripts, builder job's anaconda-dracut RPM against the build that was booted
== pr43
builder job: anaconda-core-41.35-4.1001.fc41.x86_64.rpm anaconda-dracut-41.35-4.1001.fc41.x86_64.rpm
rpmbuild:    anaconda-core-41.35-4.fc41.x86_64.rpm anaconda-dracut-41.35-4.fc41.x86_64.rpm
--- builder job
6d54f95f62d4720b2f5102bdf756501b60ad8548b07de643f189206e3904587f  etc/anaconda/profile.d/qubesos.conf
ac09b616271e91d9f64c435045828f2a7685f940ec6d66d327b6bf32f53b0c53  usr/share/anaconda/post-scripts/30-qubes-templates.ks
1774692167fc3078da92fff1c1e74f420597204e13a495a7bf7cc849a04b449a  usr/share/anaconda/post-scripts/40-set-hostname.ks
63c49bdb19bf50fc4c6bb6c67e4546c7092758765506ce72d1eaa34d21d504d5  usr/share/anaconda/post-scripts/50-qubes.ks
0511e0c91dd9e6fa8c6789155e5020fcd619763592b71e5deff4bc31ab3f5da8  usr/share/anaconda/post-scripts/60-systemd-preset.ks
253ac06252962524b2df7f041db3e4c139da51d727aff88339344c9efb43c0c1  usr/lib/dracut/modules.d/80anaconda/kickstart-genrules.sh
e97b36d220aca2c0147b098ad13ea693d1544a819dd36a6d99ac2217280b437b  usr/lib/dracut/modules.d/80anaconda/driver-updates-genrules.sh
--- rpmbuild
6d54f95f62d4720b2f5102bdf756501b60ad8548b07de643f189206e3904587f  etc/anaconda/profile.d/qubesos.conf
ac09b616271e91d9f64c435045828f2a7685f940ec6d66d327b6bf32f53b0c53  usr/share/anaconda/post-scripts/30-qubes-templates.ks
1774692167fc3078da92fff1c1e74f420597204e13a495a7bf7cc849a04b449a  usr/share/anaconda/post-scripts/40-set-hostname.ks
63c49bdb19bf50fc4c6bb6c67e4546c7092758765506ce72d1eaa34d21d504d5  usr/share/anaconda/post-scripts/50-qubes.ks
0511e0c91dd9e6fa8c6789155e5020fcd619763592b71e5deff4bc31ab3f5da8  usr/share/anaconda/post-scripts/60-systemd-preset.ks
253ac06252962524b2df7f041db3e4c139da51d727aff88339344c9efb43c0c1  usr/lib/dracut/modules.d/80anaconda/kickstart-genrules.sh
e97b36d220aca2c0147b098ad13ea693d1544a819dd36a6d99ac2217280b437b  usr/lib/dracut/modules.d/80anaconda/driver-updates-genrules.sh
--- whole payload, builder job against rpmbuild (file list and content)
Only in rpmbuild/core/usr/lib/.build-id: 18
Only in builder-job/core/usr/lib/.build-id: 55
Only in rpmbuild/core/usr/lib/.build-id: 84
Only in builder-job/core/usr/lib/.build-id: b2
Files builder-job/core/usr/lib64/python3.13/site-packages/pyanaconda/__pycache__/version.cpython-313.opt-1.pyc and rpmbuild/core/usr/lib64/python3.13/site-packages/pyanaconda/__pycache__/version.cpython-313.opt-1.pyc differ
Files builder-job/core/usr/lib64/python3.13/site-packages/pyanaconda/__pycache__/version.cpython-313.pyc and rpmbuild/core/usr/lib64/python3.13/site-packages/pyanaconda/__pycache__/version.cpython-313.pyc differ
Files builder-job/core/usr/lib64/python3.13/site-packages/pyanaconda/version.py and rpmbuild/core/usr/lib64/python3.13/site-packages/pyanaconda/version.py differ
Only in rpmbuild/dracut/usr/lib/.build-id: 18
Only in builder-job/dracut/usr/lib/.build-id: 55
Only in rpmbuild/dracut/usr/lib/.build-id: 84
Only in builder-job/dracut/usr/lib/.build-id: b2
Files builder-job/dracut/usr/libexec/anaconda/dd_extract and rpmbuild/dracut/usr/libexec/anaconda/dd_extract differ
Files builder-job/dracut/usr/libexec/anaconda/dd_list and rpmbuild/dracut/usr/libexec/anaconda/dd_list differ
```

</details>

Fixes QubesOS/qubes-issues#11406

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Carbon and Claude Fable 5.2, patch by Gemini 4 Carbon and Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
