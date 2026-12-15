On a dom0 that boots `xen.efi` directly from the firmware, installing a new kernel no longer adds it to `xen.cfg`. The plugin exits 0, so dnf reports success, and the machine keeps booting the old kernel. This has been broken since R4.2, whose Fedora 37 dom0 ships efibootmgr 18.

efibootmgr 18 prints the file node of a boot entry as `HD(...)/\EFI\qubes\xen.efi` instead of `HD(...)/File(\EFI\qubes\xen.efi)`. The awk in `90-xen-efi.install` strips `File(` and `xen.efi)`, matches neither, and prints the whole `Boot000A* ...` line. `EFI_DIR` becomes `/boot/efiBoot000A* Qubes OS<TAB>HD(...)//EFI/qubes/xen.efi`, the `xen.cfg` check fails, and the script takes the "non-EFI system" exit. Removal is skipped the same way.

The fix matches the `\...\xen.efi` path itself, which covers both formats and anything efibootmgr appends after the path (load options are printed there as hex in 18 and as text in 16). If no path is found it prints nothing, so the existing fallback to `/boot/efi/EFI/qubes` applies instead of a garbage path.

Real `efibootmgr -v` lines for the same NVRAM entry:

```
efibootmgr 16 + efivar 37/38:  Boot000A* Qubes OS	HD(1,GPT,6d5d01db-...,0x800,0x1ff7df)/File(\EFI\qubes\xen.efi)
efibootmgr 18 + efivar 39:     Boot000A* Qubes OS	HD(1,GPT,6d5d01db-...,0x800,0x1ff7df)/\EFI\qubes\xen.efi
```

Tested in a UEFI VM (OVMF) that boots Qubes' `xen.efi` (4.19.6) directly from a FAT32 ESP via an `efibootmgr -c` entry. dom0 is Fedora 41 with `efibootmgr-18-7.fc41`, not a full Qubes install. The plugin is the file from `qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41`, and real `dnf` kernel installs and removals trigger it.

| Step | shipped 4.3.26 | with this change |
|---|---|---|
| `dnf install kernel` (6.17.10) | exit 0, `xen.cfg` unchanged, nothing copied to the ESP | added as `default=`, kernel and initramfs copied |
| reboot through the firmware into `xen.efi` | `default=` is still 6.11.4 (not rebooted) | Xen starts dom0 6.17.10 |
| removing the old kernel | section and files stay on the ESP | section and files removed, next boot fine |
| custom `\EFI\QubesOS\xen.efi` entry with load options | not updated | updated |
| old format (efibootmgr 16), GRUB boots | unchanged | unchanged |

Not tested: a full R4.3.2 install that boots `xen.efi` directly, and vendor firmware. Full record, logs and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/06e42d48699105fbe859b1ed9e23cfc1d252da57/proofs/QubesOS__qubes-core-admin-linux__xen-efi-install-efibootmgr18/README.md

Since R4.1, installers use GRUB on UEFI, and the R4.0 to R4.1 upgrade rewrites the boot entry to `grubx64.efi`. If direct `xen.efi` boot isn't meant to be supported any more, dropping this plugin may be preferable to fixing it.

<details><summary>Before: shipped 4.3.26 plugin, `dnf install kernel` on a dom0 booted via `xen.efi` (efibootmgr 18)</summary>

```
$ cat logs/log-10-before-add.txt

######## PHASE 1 BEFORE: shipped 90-xen-efi.install, dnf installs a newer dom0 kernel (booted via xen.efi)
# host=xefi-test boot_id=8b1171b0-6d58-4a11-a094-b9c9110547e6 hypervisor=xen uname -r=6.11.4-301.fc41.x86_64 date=2026-12-12T16:52:33Z
efibootmgr-18-7.fc41.x86_64
efivar-libs-39-6.fc41.x86_64
systemd-udev-256.7-1.fc41.x86_64
dracut-102-3.fc41.x86_64
kernel-core-6.11.4-301.fc41.x86_64
shipped rpm file sha256: 3b17913e80893e636808f8a55cc0e009c4abbf9a5bdc19be30fa7bc2b67b34fc
github main f2120f69f8 sha256: 3ed6fceef0319b2d5ee0e91c3dc75a4b18416b021872c05a6f0d252123ef6a5d
installed /usr/lib/kernel/install.d/90-xen-efi.install <- shipped-90-xen-efi.install sha256=3b17913e80893e636808f8a55cc0e009c4abbf9a5bdc19be30fa7bc2b67b34fc
BootCurrent: 000A
BootOrder: 000A,0009,0000,0004,0005,0006,0007,0008,0001,0002,0003
Boot0009* Fedora	HD(2,GPT,992db273-fa46-4b2b-aae3-41dfd3f3d021,0x1800,0x32000)/\EFI\fedora\shimx64.efi
Boot000A* Qubes OS	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)/\EFI\qubes\xen.efi
--- ls /boot/efi/EFI/qubes
initramfs-6.11.4-301.fc41.x86_64.img
vmlinuz-6.11.4-301.fc41.x86_64
xen.cfg
xen.efi
--- /boot/efi/EFI/qubes/xen.cfg
[global]
default=6.11.4-301.fc41.x86_64

[6.11.4-301.fc41.x86_64]
options=loglvl=all dom0_mem=min:1024M dom0_mem=max:2048M console=com1 com1=115200,8n1 noreboot=0
kernel=vmlinuz-6.11.4-301.fc41.x86_64 no_timer_check   systemd.firstboot=off root=UUID=815e66c2-6a8a-4984-a890-1a3c710bf933 rootflags=subvol=root console=hvc0
ramdisk=initramfs-6.11.4-301.fc41.x86_64.img
+ dnf -y install kernel (newer, from fedora-updates)
Updating and loading repositories:
Repositories loaded.
Package              Arch   Version          Repository      Size
Installing:
 kernel              x86_64 6.17.10-100.fc41 updates      0.0   B
 kernel-core         x86_64 6.17.10-100.fc41 updates     96.6 MiB
Installing dependencies:
 kernel-modules      x86_64 6.17.10-100.fc41 updates     95.2 MiB
 kernel-modules-core x86_64 6.17.10-100.fc41 updates     68.1 MiB
Transaction Summary:
 Installing:         4 packages
Total size of inbound packages is 186 MiB. Need to download 186 MiB.
After this operation, 260 MiB extra will be used (install 260 MiB, remove 0 B).
--------------------------------------------------------------------------------
Running transaction
[1/6] Verify package files              100% |   7.0   B/s |   4.0   B |  00m01s
[2/6] Prepare transaction               100% |  25.0   B/s |   4.0   B |  00m00s
warning: posix.fork(): .fork(), .exec(), .wait() and .redirect2null() are deprecated, use rpm.spawn() or rpm.execute() instead
warning: posix.wait(): .fork(), .exec(), .wait() and .redirect2null() are deprecated, use rpm.spawn() or rpm.execute() instead
warning: posix.exec(): .fork(), .exec(), .wait() and .redirect2null() are deprecated, use rpm.spawn() or rpm.execute() instead
[6/6] Installing kernel-0:6.17.10-100.f 100% |   2.0   B/s | 124.0   B |  00m59s
Complete!
dnf exit=0
newest kernel-core: 6.17.10-100.fc41.x86_64 ; /boot: 5 files
--- ls /boot/efi/EFI/qubes
initramfs-6.11.4-301.fc41.x86_64.img
vmlinuz-6.11.4-301.fc41.x86_64
xen.cfg
xen.efi
--- /boot/efi/EFI/qubes/xen.cfg
[global]
default=6.11.4-301.fc41.x86_64

[6.11.4-301.fc41.x86_64]
options=loglvl=all dom0_mem=min:1024M dom0_mem=max:2048M console=com1 com1=115200,8n1 noreboot=0
kernel=vmlinuz-6.11.4-301.fc41.x86_64 no_timer_check   systemd.firstboot=off root=UUID=815e66c2-6a8a-4984-a890-1a3c710bf933 rootflags=subvol=root console=hvc0
ramdisk=initramfs-6.11.4-301.fc41.x86_64.img
RESULT: xen.cfg does NOT have [6.17.10-100.fc41.x86_64] (default still default=6.11.4-301.fc41.x86_64)
+ trace of the plugin as kernel-install calls it:
+ set -e
+ COMMAND=add
+ KVER=6.17.10-100.fc41.x86_64
+ ESP_MOUNTPOINT=/boot/efi
++ efibootmgr -v
++ awk '
        /^BootCurrent:/ { current=$2; }
        /^Boot....\* .*xen\.efi/ { 
exit=0
RESULT: xen.cfg still does NOT have [6.17.10-100.fc41.x86_64]
1c1
< #!/usr/bin/sh
---
> #!/bin/sh
plugin-exit=0
+ EFI_DIR='Boot000A* Qubes OS	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)//EFI/qubes/xen.efi'
+ EFI_DIR='/boot/efiBoot000A* Qubes OS	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)//EFI/qubes/xen.efi'
+ exit 0
0
```

</details>

<details><summary>After: patched plugin, `dnf reinstall kernel-core`, then reboot through the firmware into the new kernel</summary>

```
$ cat logs/log-20-after-add.txt

######## PHASE 2 AFTER: patched 90-xen-efi.install, dnf reinstall kernel-core-6.17.10-100.fc41.x86_64 (same kernel-install add path)
# host=xefi-test boot_id=8b1171b0-6d58-4a11-a094-b9c9110547e6 hypervisor=xen uname -r=6.11.4-301.fc41.x86_64 date=2026-12-12T16:54:18Z
diff shipped -> patched:
--- /root/t/shipped-90-xen-efi.install	2026-12-12 16:52:32.619581021 +0000
+++ /root/t/fixed-90-xen-efi.install	2026-12-12 16:54:18.097541836 +0000
@@ -10,11 +10,12 @@
 EFI_DIR=$(efibootmgr -v 2>/dev/null | awk '
         /^BootCurrent:/ { current=$2; }
         /^Boot....\* .*xen\.efi/ { 
-            if ("Boot" current "*" == $1) {
-                sub(".*File\\(", "");
-                sub("\\\\xen.efi\\).*", "");
-                gsub("\\\\", "/");
-                print;
+            # efibootmgr < 18 prints File(\EFI\qubes\xen.efi),
+            # efibootmgr >= 18 prints .../\EFI\qubes\xen.efi
+            if ("Boot" current "*" == $1 && match($0, /\\[^()\t]*\\xen\.efi/)) {
+                path = substr($0, RSTART, RLENGTH - length("\\xen.efi"));
+                gsub("\\\\", "/", path);
+                print path;
             }
         }')
 
installed /usr/lib/kernel/install.d/90-xen-efi.install <- fixed-90-xen-efi.install sha256=e59bc7336b6ab56e000588b905229aa39671e7d335e19cb939302f872024abe0
BootCurrent: 000A
BootOrder: 000A,0009,0000,0004,0005,0006,0007,0008,0001,0002,0003
Boot0009* Fedora	HD(2,GPT,992db273-fa46-4b2b-aae3-41dfd3f3d021,0x1800,0x32000)/\EFI\fedora\shimx64.efi
Boot000A* Qubes OS	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)/\EFI\qubes\xen.efi
+ dnf -y reinstall kernel-core-6.17.10-100.fc41.x86_64
Reinstalling:
 Reinstalling:       1 package
[3/4] Reinstalling kernel-core-0:6.17.1 100% |  10.6 MiB/s |  28.4 MiB |  00m03s
Complete!
dnf exit=0
--- ls /boot/efi/EFI/qubes
initramfs-6.11.4-301.fc41.x86_64.img
initramfs-6.17.10-100.fc41.x86_64.img
vmlinuz-6.11.4-301.fc41.x86_64
vmlinuz-6.17.10-100.fc41.x86_64
xen.cfg
xen.efi
--- /boot/efi/EFI/qubes/xen.cfg
[global]
default=6.17.10-100.fc41.x86_64

[6.11.4-301.fc41.x86_64]
options=loglvl=all dom0_mem=min:1024M dom0_mem=max:2048M console=com1 com1=115200,8n1 noreboot=0
kernel=vmlinuz-6.11.4-301.fc41.x86_64 no_timer_check   systemd.firstboot=off root=UUID=815e66c2-6a8a-4984-a890-1a3c710bf933 rootflags=subvol=root console=hvc0
ramdisk=initramfs-6.11.4-301.fc41.x86_64.img
[6.17.10-100.fc41.x86_64]
options=loglvl=all dom0_mem=min:1024M dom0_mem=max:2048M console=com1 com1=115200,8n1 noreboot=0
kernel=vmlinuz-6.17.10-100.fc41.x86_64 no_timer_check   systemd.firstboot=off root=UUID=815e66c2-6a8a-4984-a890-1a3c710bf933 rootflags=subvol=root console=hvc0
ramdisk=initramfs-6.17.10-100.fc41.x86_64.img
RESULT: xen.cfg HAS [6.17.10-100.fc41.x86_64], default=6.17.10-100.fc41.x86_64
+ EFI_DIR=/EFI/qubes
+ EFI_DIR=/boot/efi/EFI/qubes
ESP vmlinuz-6.17.10-100.fc41.x86_64 identical to /boot copy
ESP initramfs-6.17.10-100.fc41.x86_64.img identical to /boot copy
$ cat logs/log-30-serial-reboot1.txt
xefi-test login: [  254.788640] SGI XFS with ACLs, security attributes, realtime, scrub, quota, no debug enabled

BdsDxe: starting Boot000A "Qubes OS" from HD(1,GPT,6D5D01DB-BA1F-406D-B16E-DA425E3D657D,0x800,0x1FF7DF)/\EFI\qubes\xen.efi
(XEN) Xen version 4.19.6 (mockbuild@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Tue Nov 17 20:35:56 UTC 2026
[    0.000000] Linux version 6.17.10-100.fc41.x86_64 (mockbuild@d7d05b1ce0294d7c8f0b222606a15f08) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 SMP PREEMPT_DYNAMIC Mon Dec  1 16:10:21 UTC 2025

xefi-test login:
$ cat logs/log-30-after-reboot.txt

######## PHASE 3: after reboot, which dom0 kernel did xen.efi start?
# host=xefi-test boot_id=374c427f-d7c8-4ae0-8d1e-1fe9f2803091 hypervisor=xen uname -r=6.17.10-100.fc41.x86_64 date=2026-12-12T16:57:06Z
BootCurrent: 000A
BootOrder: 000A,0009,0000,0004,0005,0006,0007,0008,0001,0002,0003
Boot0009* Fedora	HD(2,GPT,992db273-fa46-4b2b-aae3-41dfd3f3d021,0x1800,0x32000)/\EFI\fedora\shimx64.efi
Boot000A* Qubes OS	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)/\EFI\qubes\xen.efi
uname -r: 6.17.10-100.fc41.x86_64  expected: 6.17.10-100.fc41.x86_64
xen 4.19.6
Dec 12 16:55:32 localhost kernel: Linux version 6.17.10-100.fc41.x86_64 (mockbuild@d7d05b1ce0294d7c8f0b222606a15f08) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 SMP PREEMPT_DYNAMIC Mon Dec  1 16:10:21 UTC 2025
Dec 12 16:55:32 localhost kernel: Command line: vmlinuz-6.17.10-100.fc41.x86_64 no_timer_check   systemd.firstboot=off root=UUID=815e66c2-6a8a-4984-a890-1a3c710bf933 rootflags=subvol=root console=hvc0
Dec 12 16:55:32 localhost kernel: Xen version: 4.19.6 (preserve-AD)
```

</details>

<details><summary>Kernel removal: shipped (direct plugin call) vs patched (`dnf remove`), then reboot</summary>

```
$ cat logs/log-40-remove.txt

######## PHASE 4 remove: booted via xen.efi (000A), remove old kernel 6.11.4-301.fc41.x86_64
# host=xefi-test boot_id=691be20d-b5b5-4b9d-83db-1dc97aad56e3 hypervisor=xen uname -r=6.17.10-100.fc41.x86_64 date=2026-12-12T17:04:26Z
BootCurrent: 000A
BootOrder: 000A,0009,0000,0004,0005,0006,0007,0008,0001,0002,0003
Boot0009* Fedora	HD(2,GPT,992db273-fa46-4b2b-aae3-41dfd3f3d021,0x1800,0x32000)/\EFI\fedora\shimx64.efi
Boot000A* Qubes OS	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)/\EFI\qubes\xen.efi
== BEFORE (shipped plugin, called the way kernel-install calls it on removal)
installed /usr/lib/kernel/install.d/90-xen-efi.install <- shipped-90-xen-efi.install sha256=3b17913e80893e636808f8a55cc0e009c4abbf9a5bdc19be30fa7bc2b67b34fc
exit=0
+ EFI_DIR='Boot000A* Qubes OS	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)//EFI/qubes/xen.efi'
RESULT: [6.11.4-301.fc41.x86_64] section still in xen.cfg
RESULT: vmlinuz-6.11.4-301.fc41.x86_64 + initramfs still on the ESP
== AFTER (patched plugin, real dnf remove)
installed /usr/lib/kernel/install.d/90-xen-efi.install <- fixed-90-xen-efi.install sha256=e59bc7336b6ab56e000588b905229aa39671e7d335e19cb939302f872024abe0
Removing:
Removing dependent packages:
 Removing:           2 packages
Complete!
dnf exit=0
kernel-core-6.17.10-100.fc41.x86_64
--- ls /boot/efi/EFI/qubes
initramfs-6.17.10-100.fc41.x86_64.img
vmlinuz-6.17.10-100.fc41.x86_64
xen.cfg
xen.efi
--- /boot/efi/EFI/qubes/xen.cfg
[global]
default=6.17.10-100.fc41.x86_64

[6.17.10-100.fc41.x86_64]
options=loglvl=all dom0_mem=min:1024M dom0_mem=max:2048M console=com1 com1=115200,8n1 noreboot=0
kernel=vmlinuz-6.17.10-100.fc41.x86_64 no_timer_check   systemd.firstboot=off root=UUID=815e66c2-6a8a-4984-a890-1a3c710bf933 rootflags=subvol=root console=hvc0
ramdisk=initramfs-6.17.10-100.fc41.x86_64.img
RESULT: [6.11.4-301.fc41.x86_64] section removed
RESULT: vmlinuz-6.11.4-301.fc41.x86_64 and initramfs-6.11.4-301.fc41.x86_64.img removed from the ESP
$ cat logs/log-45-serial-reboot5.txt
BdsDxe: starting Boot000A "Qubes OS" from HD(1,GPT,6D5D01DB-BA1F-406D-B16E-DA425E3D657D,0x800,0x1FF7DF)/\EFI\qubes\xen.efi
(XEN) Xen version 4.19.6 (mockbuild@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Tue Nov 17 20:35:56 UTC 2026
[    0.000000] Linux version 6.17.10-100.fc41.x86_64 (mockbuild@d7d05b1ce0294d7c8f0b222606a15f08) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 SMP PREEMPT_DYNAMIC Mon Dec  1 16:10:21 UTC 2025

xefi-test login: [   28.284400] hrtimer: interrupt took 4992950 ns
$ cat logs/log-45-after-remove-reboot.txt

######## PHASE 3: after reboot, which dom0 kernel did xen.efi start?
# host=xefi-test boot_id=4697b5dc-b1d6-463a-ae06-c8e4907ffc9c hypervisor=xen uname -r=6.17.10-100.fc41.x86_64 date=2026-12-12T17:13:30Z
BootCurrent: 000A
BootOrder: 000A,0009,0000,0004,0005,0006,0007,0008,0001,0002,0003
Boot0009* Fedora	HD(2,GPT,992db273-fa46-4b2b-aae3-41dfd3f3d021,0x1800,0x32000)/\EFI\fedora\shimx64.efi
Boot000A* Qubes OS	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)/\EFI\qubes\xen.efi
uname -r: 6.17.10-100.fc41.x86_64  expected: 6.17.10-100.fc41.x86_64
xen 4.19.6
Dec 12 17:12:05 localhost kernel: Linux version 6.17.10-100.fc41.x86_64 (mockbuild@d7d05b1ce0294d7c8f0b222606a15f08) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 SMP PREEMPT_DYNAMIC Mon Dec  1 16:10:21 UTC 2025
Dec 12 17:12:05 localhost kernel: Command line: vmlinuz-6.17.10-100.fc41.x86_64 no_timer_check   systemd.firstboot=off root=UUID=815e66c2-6a8a-4984-a890-1a3c710bf933 rootflags=subvol=root console=hvc0
Dec 12 17:12:05 localhost kernel: Xen version: 4.19.6 (preserve-AD)
```

</details>

<details><summary>Output formats: efibootmgr 16 + efivar 37/38 vs efibootmgr 18, same NVRAM</summary>

```
$ cat logs/log-50-format-matrix.txt

######## PHASE 5: same real NVRAM, three real efibootmgr/libefivar builds x shipped/patched plugin (add, from a pristine ESP state)
# host=xefi-test boot_id=374c427f-d7c8-4ae0-8d1e-1fe9f2803091 hypervisor=xen uname -r=6.17.10-100.fc41.x86_64 date=2026-12-12T16:57:48Z

=== efibootmgr-16-11.fc35+efivar-libs-37-17.fc35
BootCurrent: 000A
Boot000A* Qubes OS	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)/File(\EFI\qubes\xen.efi)
shipped  exit=0 + EFI_DIR=/EFI/qubes -> xen.cfg UPDATED (default=6.17.10-100.fc41.x86_64)
fixed    exit=0 + EFI_DIR=/EFI/qubes -> xen.cfg UPDATED (default=6.17.10-100.fc41.x86_64)

=== efibootmgr-16-12.fc36+efivar-libs-38-2.fc36
BootCurrent: 000A
Boot000A* Qubes OS	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)/File(\EFI\qubes\xen.efi)
shipped  exit=0 + EFI_DIR=/EFI/qubes -> xen.cfg UPDATED (default=6.17.10-100.fc41.x86_64)
fixed    exit=0 + EFI_DIR=/EFI/qubes -> xen.cfg UPDATED (default=6.17.10-100.fc41.x86_64)

=== efibootmgr-18-7.fc41.x86_64+efivar-libs-39-6.fc41.x86_64
BootCurrent: 000A
Boot000A* Qubes OS	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)/\EFI\qubes\xen.efi
shipped  exit=0 + EFI_DIR='Boot000A* Qubes OS	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)//EFI/qubes/xen.efi' -> xen.cfg NOT updated (default=6.11.4-301.fc41.x86_64)
fixed    exit=0 + EFI_DIR=/EFI/qubes -> xen.cfg UPDATED (default=6.17.10-100.fc41.x86_64)

restored full xen.cfg: 3 sections, default=6.17.10-100.fc41.x86_64
initramfs-6.11.4-301.fc41.x86_64.img
initramfs-6.17.10-100.fc41.x86_64.img
vmlinuz-6.11.4-301.fc41.x86_64
vmlinuz-6.17.10-100.fc41.x86_64
xen.cfg
xen.efi
```

</details>

<details><summary>Custom ESP directory with load options (`\EFI\QubesOS\xen.efi`, booted)</summary>

```
$ cat logs/log-61-serial-reboot2.txt
xefi-test login:          Stopping [0;1;39msession-13.scope[0m - Session 13 of User root...


BdsDxe: starting Boot000B "Qubes custom dir" from HD(1,GPT,6D5D01DB-BA1F-406D-B16E-DA425E3D657D,0x800,0x1FF7DF)/\EFI\QubesOS\xen.efi
(XEN) Xen version 4.19.6 (mockbuild@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Tue Nov 17 20:35:56 UTC 2026
(XEN) Command line: loglvl=all dom0_mem=min:1024M dom0_mem=max:2048M console=com1 com1=115200,8n1 noreboot=0
[    0.000000] Linux version 6.17.10-100.fc41.x86_64 (mockbuild@d7d05b1ce0294d7c8f0b222606a15f08) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 SMP PREEMPT_DYNAMIC Mon Dec  1 16:10:21 UTC 2025

xefi-test login:
$ cat logs/log-61-custom-test.txt

######## PHASE 6 test: booted from the custom-dir entry; plugin add of the other installed kernel
# host=xefi-test boot_id=f1588254-3cab-477e-80d8-c645a7b02eb9 hypervisor=xen uname -r=6.17.10-100.fc41.x86_64 date=2026-12-12T17:00:21Z
BootCurrent: 000B
Timeout: 0 seconds
BootOrder: 000A,0009,0000,0004,0005,0006,0007,0008,0001,0002,0003
--
Boot000B* Qubes custom dir	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)/\EFI\QubesOS\xen.efi70006c0061006300650068006f006c0064006500720020002f006d00610070006200730020002f006e006f00650078006900740062006f006f007400
      dp: 04 01 2a 00 01 00 00 00 00 08 00 00 00 00 00 00 df f7 1f 00 00 00 00 00 db 01 5d 6d 1f ba 6d 40 b1 6e da 42 5e 3d 65 7d 02 02 / 04 04 2e 00 5c 00 45 00 46 00 49 00 5c 00 51 00 75 00 62 00 65 00 73 00 4f 00 53 00 5c 00 78 00 65 00 6e 00 2e 00 65 00 66 00 69 00 00 00 / 7f ff 04 00
    data: 70 00 6c 00 61 00 63 00 65 00 68 00 6f 00 6c 00 64 00 65 00 72 00 20 00 2f 00 6d 00 61 00 70 00 62 00 73 00 20 00 2f 00 6e 00 6f 00 65 00 78 00 69 00 74 00 62 00 6f 00 6f 00 74 00
efibootmgr-16+efivar-37: Boot000B* Qubes custom dir	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)/File(\EFI\QubesOS\xen.efi)p.l.a.c.e.h.o.l.d.e.r. ./.m.a.p.b.s. ./.n.o.e.x.i.t.b.o.o.t.
shipped  exit=0 + EFI_DIR='Boot000B* Qubes custom dir	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)//EFI/QubesOS/xen.efi70006c0061006300650068006f006c0064006500720020002f006d00610070006200730020002f006e006f00650078006900740062006f006f007400' -> EFI/QubesOS/xen.cfg NOT updated (default=6.17.10-100.fc41.x86_64); EFI/qubes/xen.cfg untouched
fixed    exit=0 + EFI_DIR=/EFI/QubesOS -> EFI/QubesOS/xen.cfg UPDATED (default=6.11.4-301.fc41.x86_64); EFI/qubes/xen.cfg untouched
--- ls /boot/efi/EFI/QubesOS
initramfs-6.11.4-301.fc41.x86_64.img
initramfs-6.17.10-100.fc41.x86_64.img
vmlinuz-6.11.4-301.fc41.x86_64
vmlinuz-6.17.10-100.fc41.x86_64
xen.cfg
xen.efi
--- /boot/efi/EFI/QubesOS/xen.cfg
[global]
default=6.11.4-301.fc41.x86_64

[6.17.10-100.fc41.x86_64]
options=loglvl=all dom0_mem=min:1024M dom0_mem=max:2048M console=com1 com1=115200,8n1 noreboot=0
kernel=vmlinuz-6.17.10-100.fc41.x86_64 no_timer_check   systemd.firstboot=off root=UUID=815e66c2-6a8a-4984-a890-1a3c710bf933 rootflags=subvol=root console=hvc0
ramdisk=initramfs-6.17.10-100.fc41.x86_64.img
[6.11.4-301.fc41.x86_64]
options=loglvl=all dom0_mem=min:1024M dom0_mem=max:2048M console=com1 com1=115200,8n1 noreboot=0
kernel=vmlinuz-6.11.4-301.fc41.x86_64 no_timer_check   systemd.firstboot=off root=UUID=815e66c2-6a8a-4984-a890-1a3c710bf933 rootflags=subvol=root console=hvc0
ramdisk=initramfs-6.11.4-301.fc41.x86_64.img
BootNext: 0009
BootOrder: 000A,0009,0000,0004,0005,0006,0007,0008,0001,0002,0003
$ cat logs/log-62-custom-old-efibootmgr.txt

######## PHASE 6b: same custom-dir boot (BootCurrent 000B), old efibootmgr-16 + efivar-37 output
# host=xefi-test boot_id=f1588254-3cab-477e-80d8-c645a7b02eb9 hypervisor=xen uname -r=6.17.10-100.fc41.x86_64 date=2026-12-12T17:00:45Z
shipped  exit=0 + EFI_DIR=/EFI/QubesOS -> EFI/QubesOS/xen.cfg UPDATED
fixed    exit=0 + EFI_DIR=/EFI/QubesOS -> EFI/QubesOS/xen.cfg UPDATED
```

</details>

<details><summary>Regression: booted through GRUB, `xen.efi` entry not current</summary>

```
$ cat logs/log-70-serial-reboot3.txt
xefi-test login: [  101.837874] hrtimer: interrupt took 5241994 ns

BdsDxe: starting Boot0009 "Fedora" from HD(2,GPT,992DB273-FA46-4B2B-AAE3-41DFD3F3D021,0x1800,0x32000)/\EFI\fedora\shimx64.efi

[    0.000000] Linux version 6.17.10-100.fc41.x86_64 (mockbuild@d7d05b1ce0294d7c8f0b222606a15f08) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 SMP PREEMPT_DYNAMIC Mon Dec  1 16:10:21 UTC 2025
xefi-test login:
$ cat logs/log-70-grub-regression.txt

######## PHASE 7 regression: booted through GRUB (shim), no xen.efi as BootCurrent
# host=xefi-test boot_id=065d1381-28c1-40b3-b1e1-0d3b49dde987 hypervisor=none uname -r=6.17.10-100.fc41.x86_64 date=2026-12-12T17:02:17Z
BootCurrent: 0009
BootOrder: 000A,0009,0000,0004,0005,0006,0007,0008,0001,0002,0003
Boot0009* Fedora	HD(2,GPT,992db273-fa46-4b2b-aae3-41dfd3f3d021,0x1800,0x32000)/\EFI\fedora\shimx64.efi
Boot000A* Qubes OS	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)/\EFI\qubes\xen.efi
(a) ESP sdb1 at /boot/efi still has EFI/qubes/xen.cfg (existing fallback to /boot/efi/EFI/qubes applies to both versions)
shipped  exit=0 EFI_DIR(awk)=+ EFI_DIR= result xen.cfg sha256=a3b76e106c923bc4 files=initramfs-6.11.4-301.fc41.x86_64.img initramfs-6.17.10-100.fc41.x86_64.img vmlinuz-6.11.4-301.fc41.x86_64 vmlinuz-6.17.10-100.fc41.x86_64 xen.cfg xen.efi 
fixed    exit=0 EFI_DIR(awk)=+ EFI_DIR= result xen.cfg sha256=a3b76e106c923bc4 files=initramfs-6.11.4-301.fc41.x86_64.img initramfs-6.17.10-100.fc41.x86_64.img vmlinuz-6.11.4-301.fc41.x86_64 vmlinuz-6.17.10-100.fc41.x86_64 xen.cfg xen.efi 
(b) original Fedora ESP (sda2, no EFI/qubes) at /boot/efi: plugin must do nothing
/dev/sda2
shipped  add    exit=0 ESP tree hash a77b6cc6346191fa -> a77b6cc6346191fa
shipped  remove exit=0 ESP tree hash a77b6cc6346191fa -> a77b6cc6346191fa
fixed    add    exit=0 ESP tree hash a77b6cc6346191fa -> a77b6cc6346191fa
fixed    remove exit=0 ESP tree hash a77b6cc6346191fa -> a77b6cc6346191fa
/dev/sdb1
```

</details>

<details><summary>Parser edge cases (awk only)</summary>

```
$ cat logs/log-80-awk-edge-cases.txt

######## PHASE 8: awk edge cases (patched vs shipped parser, gawk 5.3.0), synthetic efibootmgr lines
# host=xefi-test boot_id=691be20d-b5b5-4b9d-83db-1dc97aad56e3 hypervisor=xen uname -r=6.17.10-100.fc41.x86_64 date=2026-12-12T17:05:24Z
efibootmgr18 plain                 shipped  -> [Boot000A* Qubes OS	HD(1,GPT,6d5d01db,0x800,0x1ff7df)//EFI/qubes/xen.efi]
efibootmgr18 plain                 fixed    -> [/EFI/qubes]
efibootmgr18 + load options        shipped  -> [Boot000A* Qubes OS	HD(1,GPT,6d5d01db,0x800,0x1ff7df)//EFI/qubes/xen.efi70006c00]
efibootmgr18 + load options        fixed    -> [/EFI/qubes]
efibootmgr16 + load options        shipped  -> [/EFI/qubes]
efibootmgr16 + load options        fixed    -> [/EFI/qubes]
custom dir                         shipped  -> [Boot000A* Qubes OS	HD(1,GPT,6d5d01db,0x800,0x1ff7df)//EFI/QubesOS/xen.efi]
custom dir                         fixed    -> [/EFI/QubesOS]
nested dir                         shipped  -> [Boot000A* Qubes OS	HD(1,GPT,6d5d01db,0x800,0x1ff7df)//EFI/vendor/qubes/xen.efi]
nested dir                         fixed    -> [/EFI/vendor/qubes]
backslash in label                 shipped  -> [Boot000A* Q/ubes	HD(1,GPT,6d5d01db,0x800,0x1ff7df)//EFI/qubes/xen.efi]
backslash in label                 fixed    -> [/EFI/qubes]
upper-case XEN.EFI (gate unchanged) shipped  -> []
upper-case XEN.EFI (gate unchanged) fixed    -> []
current is another entry           shipped  -> []
current is another entry           fixed    -> []
```

</details>

Written with AI assistance.
