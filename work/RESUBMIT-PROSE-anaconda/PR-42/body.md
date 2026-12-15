A fresh R4.3 dom0 trusts two RPM signing keys that no dom0 update repository uses: the devel host key and the R4.3 community templates key.

Security grounds: a compromised UpdateVM controls which packages it hands to dom0 during an update. It can't sign them, but it can send one that Qubes signed with the devel host key, such as a devel build of a dom0 package. dom0 accepts it, because its signature check on received packages trusts every key in the RPM database. Every install from the R4.3.2 ISO has that key. I showed this on an R4.3.2 dom0 with both extra keys, where `qubes-dom0-update --downloadonly` accepted such a build from the UpdateVM. With only the Fedora 41, R4.3 and R4.3 unstable keys, it refused the same build ([record of 12 December](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/779102089275f4e81626813a7795ce6e1fdd11d5/proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/README.md)).

Anaconda imports the keys that the Qubes OS profile lists, and then the `50-qubes.ks` post-script imports every file in `/etc/pki/rpm-gpg`, where qubes-release also installs these two keys for other purposes. So the profile's list now also names the unstable key, which the qubes-dom0-unstable repository needs, and the post-script is gone. Custom kickstarts now have to import any key file their `%post` adds there.

I built the package with CI's own build scripts and installed the R4.3.2 ISO unattended in a KVM VM three times ([test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8c83b9b5b32be4c74c0cf3255d57135bfb0f86ee/proofs/QubesOS__qubes-anaconda__42/README.md)). With the released ISO, dom0 ends up with five keys, and its update check accepts a devel-signed package. The same happens with an installer built from `main`, which is also the change reverted. With the installer built from this change, dom0 has only those three keys, and the check refuses the package. A fourth install with the change also booted and finished initial setup with every default.

I didn't install a devel ISO, so the devel case rests on a container run of the Anaconda key import task, which imported only the Fedora 41 and devel host keys. A backport to `release4.3` needs no changes.

QubesOS/qubes-core-admin-linux#254 changes which keys `qubes-dom0-update` checks downloads against, while the installer decides which keys a new dom0 starts with. QubesOS/qubes-qubes-release#38 removes the two keys from existing installs.

<details><summary>Before: R4.3.2 ISO as released, unattended install, then the installed disk read from a second boot</summary>

```
# install boot: 2026-12-14T17:56:10Z to 2026-12-14T18:04:50Z, qemu exited 0
$ qemu-system-x86_64 -name stock-install -no-user-config -nodefaults -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx -smp 4 -m 8192 -kernel /lab/boot-QUBES-R4-3-2-X86-64/xen -append console=com1 com1=115200,8n1 smt=off -initrd /lab/boot-QUBES-R4-3-2-X86-64/vmlinuz inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=QUBES_OEM,/lab/boot-QUBES-R4-3-2-X86-64/initrd.img -device virtio-scsi-pci,id=scsi0 -drive file=/lab/iso/Qubes-R4.3.2-x86_64.iso,format=raw,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0 -net none -no-reboot -display none -vga std -serial file:/lab/runs42/stock/install/serial.log -pidfile /lab/runs42/stock/install/qemu.pid -drive file=/lab/media/ks-install.img,format=raw,if=none,id=hd0,readonly=on -device scsi-hd,bus=scsi0.0,drive=hd0,lun=0 -drive file=/lab/runs42/stock/target.qcow2,format=qcow2,if=none,id=target,cache=unsafe,discard=unmap -device nvme,drive=target,serial=installtarget

# second boot of the same installer: 2026-12-14T18:04:51Z to 2026-12-14T18:05:57Z, qemu exited 0
$ qemu-system-x86_64 -name stock-inspect -no-user-config -nodefaults -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx -smp 4 -m 8192 -kernel /lab/boot-QUBES-R4-3-2-X86-64/xen -append console=com1 com1=115200,8n1 smt=off -initrd /lab/boot-QUBES-R4-3-2-X86-64/vmlinuz inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=QUBES_OEM,/lab/boot-QUBES-R4-3-2-X86-64/initrd.img -device virtio-scsi-pci,id=scsi0 -drive file=/lab/iso/Qubes-R4.3.2-x86_64.iso,format=raw,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0 -net none -no-reboot -display none -vga std -serial file:/lab/runs42/stock/inspect/serial.log -pidfile /lab/runs42/stock/inspect/qemu.pid -drive file=/lab/media/ks-inspect.img,format=raw,if=none,id=hd0,readonly=on -device scsi-hd,bus=scsi0.0,drive=hd0,lun=0 -drive file=/lab/runs42/stock/data.img,format=raw,if=none,id=hd1,cache=unsafe,discard=unmap -device scsi-hd,bus=scsi0.0,drive=hd1,lun=1 -drive file=/lab/runs42/stock/overlay.qcow2,format=qcow2,if=none,id=target,cache=unsafe,discard=unmap -device nvme,drive=target,serial=installtarget

# collect.log, written by media/inspect.sh in the second boot (complete)
  3 logical volume(s) in volume group "qubes_dom0" now active

== this boot (second boot of the installer)
2026-12-14T18:05:45Z
boot_id 0050cc84-153f-4409-80ec-fc21811de837
kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=QUBES_OEM
Product=Qubes OS
Version=R4.3.2
UUID=202610020236.x86_64
post-scripts in this installer image: 30-qubes-templates.ks 40-set-hostname.ks 50-qubes.ks 60-systemd-preset.ks 
default_rpm_gpg_keys =
    /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
    /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary

6d54f95f62d4720b2f5102bdf756501b60ad8548b07de643f189206e3904587f  /etc/anaconda/profile.d/qubesos.conf
ac09b616271e91d9f64c435045828f2a7685f940ec6d66d327b6bf32f53b0c53  /usr/share/anaconda/post-scripts/30-qubes-templates.ks
1774692167fc3078da92fff1c1e74f420597204e13a495a7bf7cc849a04b449a  /usr/share/anaconda/post-scripts/40-set-hostname.ks
63c49bdb19bf50fc4c6bb6c67e4546c7092758765506ce72d1eaa34d21d504d5  /usr/share/anaconda/post-scripts/50-qubes.ks
0511e0c91dd9e6fa8c6789155e5020fcd619763592b71e5deff4bc31ab3f5da8  /usr/share/anaconda/post-scripts/60-systemd-preset.ks
installed disk: /dev/nvme0n1p3 (LUKS), /dev/mapper/qubes_dom0-root ext4

== install boot, from the logs Anaconda saved in the installed system
saved logs: anaconda.log dbus.log dnf.librepo.log hawkey.log journal.log ks-script-_jgn54o8.log ks-script-alyg22to.log ks-script-himcoctx.log ks-script-ua_byqc8.log ks-script-y1qwhvmg.log lorax-packages.log lvm.log packaging.log program.log storage.log syslog 
Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=QUBES_OEM
/sbin/anaconda 41.35-3.fc41
kickstart the install ran (/root/original-ks.cfg) and ks-install.cfg:
46d78201d0913ecf75799e915f8788e61ee276a5fb9c53469a0add656e6632dc  /run/installed/root/original-ks.cfg
46d78201d0913ecf75799e915f8788e61ee276a5fb9c53469a0add656e6632dc  /run/labdata/ks-install.cfg
--- packaging.log: keys Anaconda imported from the profile's list
INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
--- journal.log: kickstart scripts it ran (the first one is the kickstart's own %pre)
17:56:54 anaconda: kickstart.script: Running kickstart %%pre script(s)
17:56:54 program: Running... /bin/sh /tmp/ks-script-alyg22to
17:56:55 anaconda: kickstart.script: All kickstart %%pre script(s) have been run
18:03:59 anaconda: kickstart.script: Running kickstart %%post script(s)
18:03:59 program: Running... /bin/sh /tmp/ks-script-y1qwhvmg
18:04:39 program: Running in chroot '/mnt/sysroot'... /bin/sh /tmp/ks-script-ua_byqc8
18:04:39 program: Running in chroot '/mnt/sysroot'... /bin/sh /tmp/ks-script-_jgn54o8
18:04:39 program: Running in chroot '/mnt/sysroot'... /bin/sh /tmp/ks-script-himcoctx
18:04:39 anaconda: kickstart.script: All kickstart %%post script(s) have been run
--- journal.log: keys the qubes-release package's own scriptlet imports
rpm --import /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-unstable

== installed system
qubes-release-4.3-6.fc41.noarch
rpm-4.20.1-1.fc41.x86_64
qubes-rpm-oxide-0.2.9-1.fc41.x86_64
qubes-core-dom0-linux-4.3.23-1.fc41.x86_64
VERSION_ID=4.3
key files in /etc/pki/rpm-gpg: RPM-GPG-KEY-fedora-41-primary RPM-GPG-KEY-qubes-4.3-primary RPM-GPG-KEY-qubes-4.3-templates-community RPM-GPG-KEY-qubes-4.3-unstable RPM-GPG-KEY-qubes-devel-primary 

== keys in the RPM database of the installed system
1cbe626c  Mon Dec 14 18:04:39 2026  Qubes OS Devel Host Packages Signing Key public key
7f3fada4  Mon Dec 14 18:02:25 2026  Qubes OS Release 4.3 Signing Key public key
9baef944  Mon Dec 14 18:04:39 2026  Qubes OS Release 4.3 Unstable Signing Key public key
b8d0b898  Mon Dec 14 18:04:39 2026  Qubes OS Release 4.3 Community Templates Signing Key public key
e99d6ad1  Mon Dec 14 18:02:24 2026  Fedora (41) <fedora-41-primary@fedoraproject.org> public key

== what the other post-scripts left
hostname: dom0
default target: graphical.target
initial-setup.service: enabled
template packages: qubes-template-debian-13-xfce-4.3.0-202609140233.noarch.rpm qubes-template-fedora-44-xfce-4.3.0-202609140233.noarch.rpm qubes-template-whonix-gateway-18-4.3.0-202607021547.noarch.rpm qubes-template-whonix-workstation-18-4.3.0-202607021744.noarch.rpm 

== the two checks qubes-receive-updates runs on a package sent by the UpdateVM
--- qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm (signed with key 1c3d9b627f3fada4)
$ rpmcanon --allow-old-pkgs -- qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm canon-qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
exit 0
$ rpmkeys -K '--define=_pkgverify_level all' '--define=_pkgverify_flags 0x0' -- canon-qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
/mnt/out/canon-qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm: digests signatures OK
exit 0
--- qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm (signed with key c7abbe591cbe626c)
$ rpmcanon --allow-old-pkgs -- qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm canon-qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
exit 0
$ rpmkeys -K '--define=_pkgverify_level all' '--define=_pkgverify_flags 0x0' -- canon-qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
/mnt/out/canon-qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm: digests signatures OK
exit 0

== rpmkeys -K on one package per signing key
--- bash-5.2.32-1.fc41.x86_64.rpm (signed with key d0622462e99d6ad1)
bash-5.2.32-1.fc41.x86_64.rpm: digests signatures OK
--- qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm (signed with key 1c3d9b627f3fada4)
qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm: digests signatures OK
--- qubes-ansible-1.1.0-1.3.fc41.noarch.rpm (signed with key 4baabfdb9baef944)
qubes-ansible-1.1.0-1.3.fc41.noarch.rpm: digests signatures OK
--- qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm (signed with key c7abbe591cbe626c)
qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm: digests signatures OK
--- qubes-template-whonix-gateway-18-4.3.0-202607021547.noarch.rpm (signed with key 2a4ba672b8d0b898)
qubes-template-whonix-gateway-18-4.3.0-202607021547.noarch.rpm: digests signatures OK

== qvm-template's own check of the Whonix template the installer copied (first boot installs it with --nogpgcheck)
verify_rpm against /etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community -> qubes-template-whonix-gateway-18
verify_rpm with nogpgcheck=True -> qubes-template-whonix-gateway-18
exit 0

== end 2026-12-14T18:05:52Z
  0 logical volume(s) in volume group "qubes_dom0" now active
```

</details>

<details><summary>Before, same install with the installer built from main (also the reverted tree)</summary>

```
# install boot: 2026-12-14T17:26:35Z to 2026-12-14T17:34:43Z, qemu exited 0
$ qemu-system-x86_64 -name main-install -no-user-config -nodefaults -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx -smp 4 -m 8192 -kernel /lab/boot-QUBES-R4-3-2-X86-64/xen -append console=com1 com1=115200,8n1 smt=off -initrd /lab/boot-QUBES-R4-3-2-X86-64/vmlinuz inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=QUBES_OEM inst.stage2=hd:LABEL=STAGE2,/lab/boot-QUBES-R4-3-2-X86-64/initrd.img -device virtio-scsi-pci,id=scsi0 -drive file=/lab/iso/Qubes-R4.3.2-x86_64.iso,format=raw,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0 -net none -no-reboot -display none -vga std -serial file:/lab/runs42/main/install/serial.log -pidfile /lab/runs42/main/install/qemu.pid -drive file=/lab/media/ks-install.img,format=raw,if=none,id=hd0,readonly=on -device scsi-hd,bus=scsi0.0,drive=hd0,lun=0 -drive file=/lab/media/stage2-main.iso,format=raw,if=none,id=hd1,readonly=on -device scsi-hd,bus=scsi0.0,drive=hd1,lun=1 -drive file=/lab/runs42/main/target.qcow2,format=qcow2,if=none,id=target,cache=unsafe,discard=unmap -device nvme,drive=target,serial=installtarget

# second boot of the same installer: 2026-12-14T17:34:44Z to 2026-12-14T17:36:28Z, qemu exited 0
$ qemu-system-x86_64 -name main-inspect -no-user-config -nodefaults -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx -smp 4 -m 8192 -kernel /lab/boot-QUBES-R4-3-2-X86-64/xen -append console=com1 com1=115200,8n1 smt=off -initrd /lab/boot-QUBES-R4-3-2-X86-64/vmlinuz inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=QUBES_OEM inst.stage2=hd:LABEL=STAGE2,/lab/boot-QUBES-R4-3-2-X86-64/initrd.img -device virtio-scsi-pci,id=scsi0 -drive file=/lab/iso/Qubes-R4.3.2-x86_64.iso,format=raw,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0 -net none -no-reboot -display none -vga std -serial file:/lab/runs42/main/inspect/serial.log -pidfile /lab/runs42/main/inspect/qemu.pid -drive file=/lab/media/ks-inspect.img,format=raw,if=none,id=hd0,readonly=on -device scsi-hd,bus=scsi0.0,drive=hd0,lun=0 -drive file=/lab/runs42/main/data.img,format=raw,if=none,id=hd1,cache=unsafe,discard=unmap -device scsi-hd,bus=scsi0.0,drive=hd1,lun=1 -drive file=/lab/media/stage2-main.iso,format=raw,if=none,id=hd2,readonly=on -device scsi-hd,bus=scsi0.0,drive=hd2,lun=2 -drive file=/lab/runs42/main/overlay.qcow2,format=qcow2,if=none,id=target,cache=unsafe,discard=unmap -device nvme,drive=target,serial=installtarget

# collect.log, written by media/inspect.sh in the second boot (complete)
  3 logical volume(s) in volume group "qubes_dom0" now active

== this boot (second boot of the installer)
2026-12-14T17:36:17Z
boot_id 19676db3-dd41-4405-a22a-63e0bcec4d98
kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=QUBES_OEM inst.stage2=hd:LABEL=STAGE2
Product=Qubes OS
Version=R4.3.2
UUID=202610020236.x86_64
post-scripts in this installer image: 30-qubes-templates.ks 40-set-hostname.ks 50-qubes.ks 60-systemd-preset.ks 
default_rpm_gpg_keys =
    /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
    /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary

6d54f95f62d4720b2f5102bdf756501b60ad8548b07de643f189206e3904587f  /etc/anaconda/profile.d/qubesos.conf
ac09b616271e91d9f64c435045828f2a7685f940ec6d66d327b6bf32f53b0c53  /usr/share/anaconda/post-scripts/30-qubes-templates.ks
1774692167fc3078da92fff1c1e74f420597204e13a495a7bf7cc849a04b449a  /usr/share/anaconda/post-scripts/40-set-hostname.ks
63c49bdb19bf50fc4c6bb6c67e4546c7092758765506ce72d1eaa34d21d504d5  /usr/share/anaconda/post-scripts/50-qubes.ks
0511e0c91dd9e6fa8c6789155e5020fcd619763592b71e5deff4bc31ab3f5da8  /usr/share/anaconda/post-scripts/60-systemd-preset.ks
installed disk: /dev/nvme0n1p3 (LUKS), /dev/mapper/qubes_dom0-root ext4

== install boot, from the logs Anaconda saved in the installed system
saved logs: anaconda.log dbus.log dnf.librepo.log hawkey.log journal.log ks-script-2cpi9s7v.log ks-script-6qa369b9.log ks-script-8fs2t4ge.log ks-script-lgn_yge7.log ks-script-sb99ee3c.log lorax-packages.log lvm.log packaging.log program.log storage.log syslog 
Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=QUBES_OEM inst.stage2=hd:LABEL=STAGE2
/sbin/anaconda 41.35-4.fc41
kickstart the install ran (/root/original-ks.cfg) and ks-install.cfg:
46d78201d0913ecf75799e915f8788e61ee276a5fb9c53469a0add656e6632dc  /run/installed/root/original-ks.cfg
46d78201d0913ecf75799e915f8788e61ee276a5fb9c53469a0add656e6632dc  /run/labdata/ks-install.cfg
--- packaging.log: keys Anaconda imported from the profile's list
INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
--- journal.log: kickstart scripts it ran (the first one is the kickstart's own %pre)
17:27:21 anaconda: kickstart.script: Running kickstart %%pre script(s)
17:27:21 program: Running... /bin/sh /tmp/ks-script-8fs2t4ge
17:27:21 anaconda: kickstart.script: All kickstart %%pre script(s) have been run
17:34:03 anaconda: kickstart.script: Running kickstart %%post script(s)
17:34:03 program: Running... /bin/sh /tmp/ks-script-sb99ee3c
17:34:28 program: Running in chroot '/mnt/sysroot'... /bin/sh /tmp/ks-script-2cpi9s7v
17:34:28 program: Running in chroot '/mnt/sysroot'... /bin/sh /tmp/ks-script-6qa369b9
17:34:29 program: Running in chroot '/mnt/sysroot'... /bin/sh /tmp/ks-script-lgn_yge7
17:34:29 anaconda: kickstart.script: All kickstart %%post script(s) have been run
--- journal.log: keys the qubes-release package's own scriptlet imports
rpm --import /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-unstable

== installed system
qubes-release-4.3-6.fc41.noarch
rpm-4.20.1-1.fc41.x86_64
qubes-rpm-oxide-0.2.9-1.fc41.x86_64
qubes-core-dom0-linux-4.3.23-1.fc41.x86_64
VERSION_ID=4.3
key files in /etc/pki/rpm-gpg: RPM-GPG-KEY-fedora-41-primary RPM-GPG-KEY-qubes-4.3-primary RPM-GPG-KEY-qubes-4.3-templates-community RPM-GPG-KEY-qubes-4.3-unstable RPM-GPG-KEY-qubes-devel-primary 

== keys in the RPM database of the installed system
1cbe626c  Mon Dec 14 17:34:29 2026  Qubes OS Devel Host Packages Signing Key public key
7f3fada4  Mon Dec 14 17:32:31 2026  Qubes OS Release 4.3 Signing Key public key
9baef944  Mon Dec 14 17:34:29 2026  Qubes OS Release 4.3 Unstable Signing Key public key
b8d0b898  Mon Dec 14 17:34:29 2026  Qubes OS Release 4.3 Community Templates Signing Key public key
e99d6ad1  Mon Dec 14 17:32:31 2026  Fedora (41) <fedora-41-primary@fedoraproject.org> public key

== what the other post-scripts left
hostname: dom0
default target: graphical.target
initial-setup.service: enabled
template packages: qubes-template-debian-13-xfce-4.3.0-202609140233.noarch.rpm qubes-template-fedora-44-xfce-4.3.0-202609140233.noarch.rpm qubes-template-whonix-gateway-18-4.3.0-202607021547.noarch.rpm qubes-template-whonix-workstation-18-4.3.0-202607021744.noarch.rpm 

== the two checks qubes-receive-updates runs on a package sent by the UpdateVM
--- qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm (signed with key 1c3d9b627f3fada4)
$ rpmcanon --allow-old-pkgs -- qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm canon-qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
exit 0
$ rpmkeys -K '--define=_pkgverify_level all' '--define=_pkgverify_flags 0x0' -- canon-qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
/mnt/out/canon-qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm: digests signatures OK
exit 0
--- qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm (signed with key c7abbe591cbe626c)
$ rpmcanon --allow-old-pkgs -- qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm canon-qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
exit 0
$ rpmkeys -K '--define=_pkgverify_level all' '--define=_pkgverify_flags 0x0' -- canon-qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
/mnt/out/canon-qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm: digests signatures OK
exit 0

== rpmkeys -K on one package per signing key
--- bash-5.2.32-1.fc41.x86_64.rpm (signed with key d0622462e99d6ad1)
bash-5.2.32-1.fc41.x86_64.rpm: digests signatures OK
--- qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm (signed with key 1c3d9b627f3fada4)
qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm: digests signatures OK
--- qubes-ansible-1.1.0-1.3.fc41.noarch.rpm (signed with key 4baabfdb9baef944)
qubes-ansible-1.1.0-1.3.fc41.noarch.rpm: digests signatures OK
--- qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm (signed with key c7abbe591cbe626c)
qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm: digests signatures OK
--- qubes-template-whonix-gateway-18-4.3.0-202607021547.noarch.rpm (signed with key 2a4ba672b8d0b898)
qubes-template-whonix-gateway-18-4.3.0-202607021547.noarch.rpm: digests signatures OK

== qvm-template's own check of the Whonix template the installer copied (first boot installs it with --nogpgcheck)
verify_rpm against /etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community -> qubes-template-whonix-gateway-18
verify_rpm with nogpgcheck=True -> qubes-template-whonix-gateway-18
exit 0

== end 2026-12-14T17:36:23Z
  0 logical volume(s) in volume group "qubes_dom0" now active
```

</details>

<details><summary>After: same install with the installer built from the change</summary>

```
# install boot: 2026-12-14T17:16:42Z to 2026-12-14T17:24:53Z, qemu exited 0
$ qemu-system-x86_64 -name pr42-install -no-user-config -nodefaults -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx -smp 4 -m 8192 -kernel /lab/boot-QUBES-R4-3-2-X86-64/xen -append console=com1 com1=115200,8n1 smt=off -initrd /lab/boot-QUBES-R4-3-2-X86-64/vmlinuz inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=QUBES_OEM inst.stage2=hd:LABEL=STAGE2,/lab/boot-QUBES-R4-3-2-X86-64/initrd.img -device virtio-scsi-pci,id=scsi0 -drive file=/lab/iso/Qubes-R4.3.2-x86_64.iso,format=raw,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0 -net none -no-reboot -display none -vga std -serial file:/lab/runs42/pr42/install/serial.log -pidfile /lab/runs42/pr42/install/qemu.pid -drive file=/lab/media/ks-install.img,format=raw,if=none,id=hd0,readonly=on -device scsi-hd,bus=scsi0.0,drive=hd0,lun=0 -drive file=/lab/media/stage2-pr42.iso,format=raw,if=none,id=hd1,readonly=on -device scsi-hd,bus=scsi0.0,drive=hd1,lun=1 -drive file=/lab/runs42/pr42/target.qcow2,format=qcow2,if=none,id=target,cache=unsafe,discard=unmap -device nvme,drive=target,serial=installtarget

# second boot of the same installer: 2026-12-14T17:24:53Z to 2026-12-14T17:26:05Z, qemu exited 0
$ qemu-system-x86_64 -name pr42-inspect -no-user-config -nodefaults -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx -smp 4 -m 8192 -kernel /lab/boot-QUBES-R4-3-2-X86-64/xen -append console=com1 com1=115200,8n1 smt=off -initrd /lab/boot-QUBES-R4-3-2-X86-64/vmlinuz inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=QUBES_OEM inst.stage2=hd:LABEL=STAGE2,/lab/boot-QUBES-R4-3-2-X86-64/initrd.img -device virtio-scsi-pci,id=scsi0 -drive file=/lab/iso/Qubes-R4.3.2-x86_64.iso,format=raw,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0 -net none -no-reboot -display none -vga std -serial file:/lab/runs42/pr42/inspect/serial.log -pidfile /lab/runs42/pr42/inspect/qemu.pid -drive file=/lab/media/ks-inspect.img,format=raw,if=none,id=hd0,readonly=on -device scsi-hd,bus=scsi0.0,drive=hd0,lun=0 -drive file=/lab/runs42/pr42/data.img,format=raw,if=none,id=hd1,cache=unsafe,discard=unmap -device scsi-hd,bus=scsi0.0,drive=hd1,lun=1 -drive file=/lab/media/stage2-pr42.iso,format=raw,if=none,id=hd2,readonly=on -device scsi-hd,bus=scsi0.0,drive=hd2,lun=2 -drive file=/lab/runs42/pr42/overlay.qcow2,format=qcow2,if=none,id=target,cache=unsafe,discard=unmap -device nvme,drive=target,serial=installtarget

# collect.log, written by media/inspect.sh in the second boot (complete)
  3 logical volume(s) in volume group "qubes_dom0" now active

== this boot (second boot of the installer)
2026-12-14T17:25:54Z
boot_id 4f7f1da6-6102-4653-8a0d-73282a17e4d2
kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=QUBES_OEM inst.stage2=hd:LABEL=STAGE2
Product=Qubes OS
Version=R4.3.2
UUID=202610020236.x86_64
post-scripts in this installer image: 30-qubes-templates.ks 40-set-hostname.ks 60-systemd-preset.ks 
default_rpm_gpg_keys =
    /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
    /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$releasever-primary
    /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$releasever-unstable
56e248b2375c0eea54b353b3b4d2707606754d753f6aeb9020550c276c16cb9e  /etc/anaconda/profile.d/qubesos.conf
ac09b616271e91d9f64c435045828f2a7685f940ec6d66d327b6bf32f53b0c53  /usr/share/anaconda/post-scripts/30-qubes-templates.ks
1774692167fc3078da92fff1c1e74f420597204e13a495a7bf7cc849a04b449a  /usr/share/anaconda/post-scripts/40-set-hostname.ks
0511e0c91dd9e6fa8c6789155e5020fcd619763592b71e5deff4bc31ab3f5da8  /usr/share/anaconda/post-scripts/60-systemd-preset.ks
installed disk: /dev/nvme0n1p3 (LUKS), /dev/mapper/qubes_dom0-root ext4

== install boot, from the logs Anaconda saved in the installed system
saved logs: anaconda.log dbus.log dnf.librepo.log hawkey.log journal.log ks-script-c9mfzgzu.log ks-script-v5jorw8r.log ks-script-vs_a1ffw.log ks-script-yxacffp7.log lorax-packages.log lvm.log packaging.log program.log storage.log syslog 
Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=QUBES_OEM inst.stage2=hd:LABEL=STAGE2
/sbin/anaconda 41.35-4.fc41
kickstart the install ran (/root/original-ks.cfg) and ks-install.cfg:
46d78201d0913ecf75799e915f8788e61ee276a5fb9c53469a0add656e6632dc  /run/installed/root/original-ks.cfg
46d78201d0913ecf75799e915f8788e61ee276a5fb9c53469a0add656e6632dc  /run/labdata/ks-install.cfg
--- packaging.log: keys Anaconda imported from the profile's list
INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-unstable
--- journal.log: kickstart scripts it ran (the first one is the kickstart's own %pre)
17:17:31 anaconda: kickstart.script: Running kickstart %%pre script(s)
17:17:31 program: Running... /bin/sh /tmp/ks-script-v5jorw8r
17:17:31 anaconda: kickstart.script: All kickstart %%pre script(s) have been run
17:24:05 anaconda: kickstart.script: Running kickstart %%post script(s)
17:24:05 program: Running... /bin/sh /tmp/ks-script-yxacffp7
17:24:31 program: Running in chroot '/mnt/sysroot'... /bin/sh /tmp/ks-script-vs_a1ffw
17:24:31 program: Running in chroot '/mnt/sysroot'... /bin/sh /tmp/ks-script-c9mfzgzu
17:24:32 anaconda: kickstart.script: All kickstart %%post script(s) have been run
--- journal.log: keys the qubes-release package's own scriptlet imports
rpm --import /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-unstable

== installed system
qubes-release-4.3-6.fc41.noarch
rpm-4.20.1-1.fc41.x86_64
qubes-rpm-oxide-0.2.9-1.fc41.x86_64
qubes-core-dom0-linux-4.3.23-1.fc41.x86_64
VERSION_ID=4.3
key files in /etc/pki/rpm-gpg: RPM-GPG-KEY-fedora-41-primary RPM-GPG-KEY-qubes-4.3-primary RPM-GPG-KEY-qubes-4.3-templates-community RPM-GPG-KEY-qubes-4.3-unstable RPM-GPG-KEY-qubes-devel-primary 

== keys in the RPM database of the installed system
7f3fada4  Mon Dec 14 17:22:43 2026  Qubes OS Release 4.3 Signing Key public key
9baef944  Mon Dec 14 17:22:43 2026  Qubes OS Release 4.3 Unstable Signing Key public key
e99d6ad1  Mon Dec 14 17:22:43 2026  Fedora (41) <fedora-41-primary@fedoraproject.org> public key

== what the other post-scripts left
hostname: dom0
default target: graphical.target
initial-setup.service: enabled
template packages: qubes-template-debian-13-xfce-4.3.0-202609140233.noarch.rpm qubes-template-fedora-44-xfce-4.3.0-202609140233.noarch.rpm qubes-template-whonix-gateway-18-4.3.0-202607021547.noarch.rpm qubes-template-whonix-workstation-18-4.3.0-202607021744.noarch.rpm 

== the two checks qubes-receive-updates runs on a package sent by the UpdateVM
--- qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm (signed with key 1c3d9b627f3fada4)
$ rpmcanon --allow-old-pkgs -- qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm canon-qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
exit 0
$ rpmkeys -K '--define=_pkgverify_level all' '--define=_pkgverify_flags 0x0' -- canon-qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
/mnt/out/canon-qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm: digests signatures OK
exit 0
--- qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm (signed with key c7abbe591cbe626c)
$ rpmcanon --allow-old-pkgs -- qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm canon-qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
Error canonicalizing file: No key available!
exit 1

== rpmkeys -K on one package per signing key
--- bash-5.2.32-1.fc41.x86_64.rpm (signed with key d0622462e99d6ad1)
bash-5.2.32-1.fc41.x86_64.rpm: digests signatures OK
--- qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm (signed with key 1c3d9b627f3fada4)
qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm: digests signatures OK
--- qubes-ansible-1.1.0-1.3.fc41.noarch.rpm (signed with key 4baabfdb9baef944)
qubes-ansible-1.1.0-1.3.fc41.noarch.rpm: digests signatures OK
--- qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm (signed with key c7abbe591cbe626c)
qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm: digests SIGNATURES NOT OK
--- qubes-template-whonix-gateway-18-4.3.0-202607021547.noarch.rpm (signed with key 2a4ba672b8d0b898)
qubes-template-whonix-gateway-18-4.3.0-202607021547.noarch.rpm: digests SIGNATURES NOT OK

== qvm-template's own check of the Whonix template the installer copied (first boot installs it with --nogpgcheck)
verify_rpm against /etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community -> qubes-template-whonix-gateway-18
verify_rpm with nogpgcheck=True -> qubes-template-whonix-gateway-18
exit 0

== end 2026-12-14T17:26:00Z
  0 logical volume(s) in volume group "qubes_dom0" now active
```

</details>

<details><summary>Regression for devel: the installer's own key import in a container, on R4.3 and devel qubes-release (main, the change, the change reverted)</summary>

```
$ keytest/run.sh <built RPMs> <label> <expected key IDs>   (once per arm)

######## main: 1-base-main.log
### base: main 388f85b (anaconda-41.35-4, unmodified)
d7419601e64c4ee85e4d090301bc851c3a8ed5dddde93402752121377d17f2b8  anaconda-core-41.35-4.fc41.x86_64.rpm
adb8f0d12108632292a34640589ba9d6e86feec885e70dae1edb22fc0b0b87b7  anaconda-tui-41.35-4.fc41.x86_64.rpm
    WARNING:py.warnings:/usr/lib64/python3.13/site-packages/gi/overrides/BlockDev.py:1151: DeprecationWarning: Passing arguments to gi.types.Boxed.__init__() is deprecated. All arguments passed will be ignored.
  plugin = PluginSpec(name=bd_plugins[name.lower()], so_name=None)

package under test: anaconda-core-41.35-4.fc41.x86_64
packaged post-scripts: 30-qubes-templates.ks 40-set-hostname.ks 50-qubes.ks 60-systemd-preset.ks
default_rpm_gpg_keys in the installed Qubes profile:
    /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
    /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary

=== root with qubes-release-4.3-6.fc41.noarch.rpm (VERSION_ID=4.3)
  key files: RPM-GPG-KEY-fedora-41-primary RPM-GPG-KEY-qubes-4.3-primary RPM-GPG-KEY-qubes-4.3-templates-community RPM-GPG-KEY-qubes-4.3-unstable RPM-GPG-KEY-qubes-devel-primary
  keys before: none
  ImportRPMKeysTask:
    INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
    INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
  50-qubes.ks: running its %post in the root: rpm --import /etc/pki/rpm-gpg/*
  keys after:
    1cbe626c  Qubes OS Devel Host Packages Signing Key public key
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
    b8d0b898  Qubes OS Release 4.3 Community Templates Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
  RESULT VERSION_ID=4.3: FAIL (expected exactly 7f3fada4 9baef944 e99d6ad1)

=== root with qubes-release-4.4-0.1.9.fc41.noarch.rpm (VERSION_ID=devel)
  key files: RPM-GPG-KEY-fedora-41-primary RPM-GPG-KEY-qubes-4.3-primary RPM-GPG-KEY-qubes-4.3-templates-community RPM-GPG-KEY-qubes-4.3-unstable RPM-GPG-KEY-qubes-devel-primary RPM-GPG-KEY-qubes-devel-templates-community
  keys before: none
  ImportRPMKeysTask:
    INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
    INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
  50-qubes.ks: running its %post in the root: rpm --import /etc/pki/rpm-gpg/*
  keys after:
    1cbe626c  Qubes OS Devel Host Packages Signing Key public key
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
    9f30ddd4  Qubes OS Release Devel Community Templates Signing Key public key
    b8d0b898  Qubes OS Release 4.3 Community Templates Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
  RESULT VERSION_ID=devel: FAIL (expected exactly 1cbe626c e99d6ad1)
exit 1

######## the change: 2-branch-pr42.log
### branch: pr42 639118a (tree 28bbc58b), anaconda-41.35-4
1a19fcd4e2cad4b5130af9f477b15a5bb2cda96212f161c97a722c2e597743d5  anaconda-core-41.35-4.fc41.x86_64.rpm
4c34721e806bd22720789ed663b928ee5a93a49d7cc13bb8f04b592c28125f25  anaconda-tui-41.35-4.fc41.x86_64.rpm
    WARNING:py.warnings:/usr/lib64/python3.13/site-packages/gi/overrides/BlockDev.py:1151: DeprecationWarning: Passing arguments to gi.types.Boxed.__init__() is deprecated. All arguments passed will be ignored.
  plugin = PluginSpec(name=bd_plugins[name.lower()], so_name=None)

package under test: anaconda-core-41.35-4.fc41.x86_64
packaged post-scripts: 30-qubes-templates.ks 40-set-hostname.ks 60-systemd-preset.ks
default_rpm_gpg_keys in the installed Qubes profile:
    /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
    /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$releasever-primary
    /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$releasever-unstable

=== root with qubes-release-4.3-6.fc41.noarch.rpm (VERSION_ID=4.3)
  key files: RPM-GPG-KEY-fedora-41-primary RPM-GPG-KEY-qubes-4.3-primary RPM-GPG-KEY-qubes-4.3-templates-community RPM-GPG-KEY-qubes-4.3-unstable RPM-GPG-KEY-qubes-devel-primary
  keys before: none
  ImportRPMKeysTask:
    INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
    INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
    INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-unstable
  50-qubes.ks: not shipped by this package
  keys after:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
  RESULT VERSION_ID=4.3: PASS (expected exactly 7f3fada4 9baef944 e99d6ad1)

=== root with qubes-release-4.4-0.1.9.fc41.noarch.rpm (VERSION_ID=devel)
  key files: RPM-GPG-KEY-fedora-41-primary RPM-GPG-KEY-qubes-4.3-primary RPM-GPG-KEY-qubes-4.3-templates-community RPM-GPG-KEY-qubes-4.3-unstable RPM-GPG-KEY-qubes-devel-primary RPM-GPG-KEY-qubes-devel-templates-community
  keys before: none
  ImportRPMKeysTask:
    INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
    INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-devel-primary
    INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-devel-unstable
    ERROR:anaconda.modules.payloads.payload.dnf.installation:Failed to import the GPG key.
  50-qubes.ks: not shipped by this package
  keys after:
    1cbe626c  Qubes OS Devel Host Packages Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
  RESULT VERSION_ID=devel: PASS (expected exactly 1cbe626c e99d6ad1)
exit 0

######## the change reverted: 3-reverted-pr42.log
### reverted: pr42 with its commit reverted, 08904ac (tree 6fb9f972, the same as main's)
912621b04a1baf07960cf38519a2a26d0edb30d3ba7f06db24c894997f1b83fd  anaconda-core-41.35-4.fc41.x86_64.rpm
bb8792ead25f27c0009fdc9a2b018ef9f50c296da8ccad146069e1854fea7919  anaconda-tui-41.35-4.fc41.x86_64.rpm
    WARNING:py.warnings:/usr/lib64/python3.13/site-packages/gi/overrides/BlockDev.py:1151: DeprecationWarning: Passing arguments to gi.types.Boxed.__init__() is deprecated. All arguments passed will be ignored.
  plugin = PluginSpec(name=bd_plugins[name.lower()], so_name=None)

package under test: anaconda-core-41.35-4.fc41.x86_64
packaged post-scripts: 30-qubes-templates.ks 40-set-hostname.ks 50-qubes.ks 60-systemd-preset.ks
default_rpm_gpg_keys in the installed Qubes profile:
    /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
    /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary

=== root with qubes-release-4.3-6.fc41.noarch.rpm (VERSION_ID=4.3)
  key files: RPM-GPG-KEY-fedora-41-primary RPM-GPG-KEY-qubes-4.3-primary RPM-GPG-KEY-qubes-4.3-templates-community RPM-GPG-KEY-qubes-4.3-unstable RPM-GPG-KEY-qubes-devel-primary
  keys before: none
  ImportRPMKeysTask:
    INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
    INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
  50-qubes.ks: running its %post in the root: rpm --import /etc/pki/rpm-gpg/*
  keys after:
    1cbe626c  Qubes OS Devel Host Packages Signing Key public key
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
    b8d0b898  Qubes OS Release 4.3 Community Templates Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
  RESULT VERSION_ID=4.3: FAIL (expected exactly 7f3fada4 9baef944 e99d6ad1)

=== root with qubes-release-4.4-0.1.9.fc41.noarch.rpm (VERSION_ID=devel)
  key files: RPM-GPG-KEY-fedora-41-primary RPM-GPG-KEY-qubes-4.3-primary RPM-GPG-KEY-qubes-4.3-templates-community RPM-GPG-KEY-qubes-4.3-unstable RPM-GPG-KEY-qubes-devel-primary RPM-GPG-KEY-qubes-devel-templates-community
  keys before: none
  ImportRPMKeysTask:
    INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
    INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
  50-qubes.ks: running its %post in the root: rpm --import /etc/pki/rpm-gpg/*
  keys after:
    1cbe626c  Qubes OS Devel Host Packages Signing Key public key
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
    9f30ddd4  Qubes OS Release Devel Community Templates Signing Key public key
    b8d0b898  Qubes OS Release 4.3 Community Templates Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
  RESULT VERSION_ID=devel: FAIL (expected exactly 1cbe626c e99d6ad1)
exit 1
```

</details>

<details><summary>Build: CI's prepare and build scripts (host-fc41) on the tested tree</summary>

```
source: 81be4cf77310d93dd9e91fa0d014141052d14caa tree 28bbc58b49364b4fd348c574f41aa2049194369d Import only the RPM keys that dom0 update repositories use
qubes-builderv2: 12fc331 2026-12-01
qubes-continuous-integration: 47b178b 2026-11-26
+ ./qb -o executor:type=podman -o executor:options:base_url=unix:///work/qb/podman-pr42.sock -o executor:options:image=localhost/qubes-builder-fedora:latest -o +components+anaconda -c anaconda package fetch
+ ./qb -o executor:type=podman -o executor:options:base_url=unix:///work/qb/podman-pr42.sock -o executor:options:image=localhost/qubes-builder-fedora:latest -o +components+anaconda -c anaconda -d host-fc41 package build
[38;5;246m16:27:02 [96m[qb.source_rpm.anaconda.host-fc41.prep] [38;5;246mWrote: /builddir/build/SRPMS/anaconda-41.35-4.1001.fc41.src.rpm[0m
[38;5;246m16:27:21 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/SRPMS/anaconda-41.35-4.1001.fc41.src.rpm[0m
[38;5;246m16:28:21 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/SRPMS/anaconda-41.35-4.1001.fc41.src.rpm[0m
[38;5;246m16:29:09 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-install-env-deps-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m16:29:09 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-widgets-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m16:29:09 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-debuginfo-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m16:29:09 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-core-debuginfo-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m16:29:09 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-install-img-deps-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m16:29:10 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-widgets-devel-debuginfo-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m16:29:10 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m16:29:10 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-live-41.35-4.1001.fc41.noarch.rpm[0m
[38;5;246m16:29:10 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-dracut-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m16:29:10 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-dracut-debuginfo-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m16:29:10 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-widgets-debuginfo-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m16:29:10 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-widgets-devel-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m16:29:10 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-debugsource-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m16:29:10 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-tui-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m16:29:10 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-gui-41.35-4.1001.fc41.x86_64.rpm[0m
[38;5;246m16:29:13 [96m[qb.build_rpm.anaconda.host-fc41.build] [38;5;246mWrote: /builddir/build/RPMS/anaconda-core-41.35-4.1001.fc41.x86_64.rpm[0m
CI-BUILD-OK pr42
CI-BUILD-EXIT pr42 0

$ scripts/compare-built.sh: the builder job's RPMs against the rpmbuild RPMs that the stage-2 image was made from
== pr42
builder job: anaconda-core-41.35-4.1001.fc41.x86_64.rpm anaconda-dracut-41.35-4.1001.fc41.x86_64.rpm
rpmbuild:    anaconda-core-41.35-4.fc41.x86_64.rpm anaconda-dracut-41.35-4.fc41.x86_64.rpm
--- builder job
56e248b2375c0eea54b353b3b4d2707606754d753f6aeb9020550c276c16cb9e  etc/anaconda/profile.d/qubesos.conf
ac09b616271e91d9f64c435045828f2a7685f940ec6d66d327b6bf32f53b0c53  usr/share/anaconda/post-scripts/30-qubes-templates.ks
1774692167fc3078da92fff1c1e74f420597204e13a495a7bf7cc849a04b449a  usr/share/anaconda/post-scripts/40-set-hostname.ks
0511e0c91dd9e6fa8c6789155e5020fcd619763592b71e5deff4bc31ab3f5da8  usr/share/anaconda/post-scripts/60-systemd-preset.ks
5fb1bf2cba7018a34330ea6a8451154f71fa8ea86c7a1479bd7df3844f0c0f68  usr/lib/dracut/modules.d/80anaconda/kickstart-genrules.sh
ace6fa297ce53d4c99ebbf3d618da3a2e0d23663d236d3b41f12580d1a407b0c  usr/lib/dracut/modules.d/80anaconda/driver-updates-genrules.sh
--- rpmbuild
56e248b2375c0eea54b353b3b4d2707606754d753f6aeb9020550c276c16cb9e  etc/anaconda/profile.d/qubesos.conf
ac09b616271e91d9f64c435045828f2a7685f940ec6d66d327b6bf32f53b0c53  usr/share/anaconda/post-scripts/30-qubes-templates.ks
1774692167fc3078da92fff1c1e74f420597204e13a495a7bf7cc849a04b449a  usr/share/anaconda/post-scripts/40-set-hostname.ks
0511e0c91dd9e6fa8c6789155e5020fcd619763592b71e5deff4bc31ab3f5da8  usr/share/anaconda/post-scripts/60-systemd-preset.ks
5fb1bf2cba7018a34330ea6a8451154f71fa8ea86c7a1479bd7df3844f0c0f68  usr/lib/dracut/modules.d/80anaconda/kickstart-genrules.sh
ace6fa297ce53d4c99ebbf3d618da3a2e0d23663d236d3b41f12580d1a407b0c  usr/lib/dracut/modules.d/80anaconda/driver-updates-genrules.sh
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

<details><summary>Regression: first boot of the system installed with the change, initial setup with every default</summary>

```
# install boot with the installer built from the change: 2026-12-14T22:16:44Z to 2026-12-14T22:24:56Z, qemu exited 0
$ qemu-system-x86_64 -name changed-build-install -no-user-config -nodefaults -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx -smp 4 -m 8192 -kernel /lab/boot-QUBES-R4-3-2-X86-64/xen -append console=com1 com1=115200,8n1 smt=off -initrd /lab/boot-QUBES-R4-3-2-X86-64/vmlinuz inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=QUBES_OEM inst.stage2=hd:LABEL=STAGE2,/lab/boot-QUBES-R4-3-2-X86-64/initrd.img -device virtio-scsi-pci,id=scsi0 -drive file=/lab/iso/Qubes-R4.3.2-x86_64.iso,format=raw,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0 -net none -no-reboot -display none -vga std -serial file:/lab/runsfb/pr42/install/serial.log -pidfile /lab/runsfb/pr42/install/qemu.pid -drive file=/lab/media/ks-install.img,format=raw,if=none,id=hd0,readonly=on -device scsi-hd,bus=scsi0.0,drive=hd0,lun=0 -drive file=/lab/media/stage2-pr42.iso,format=raw,if=none,id=hd1,readonly=on -device scsi-hd,bus=scsi0.0,drive=hd1,lun=1 -drive file=/lab/runsfb/pr42/target.qcow2,format=qcow2,if=none,id=target,cache=unsafe,discard=unmap -device nvme,drive=target,serial=installtarget

# first boot of the installed system, started 2026-12-14T22:25:01Z
$ qemu-system-x86_64 -name changed-build-first -no-user-config -nodefaults -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx,+invtsc -smp 8 -m 12288 -kernel /lab/runsfb/pr42/bootpart/xen-4.19.5 -append console=com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 -initrd /lab/runsfb/pr42/bootpart/vmlinuz-6.18.51-1.qubes.fc41.x86_64 root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-4d7ec0ab-9149-449a-b08e-d676b46fec7f rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0,/lab/runsfb/pr42/bootpart/initramfs-6.18.51-1.qubes.fc41.x86_64.img -drive file=/lab/runsfb/pr42/target.qcow2,format=qcow2,if=none,id=target,cache=unsafe,discard=unmap -device nvme,drive=target,serial=installtarget -device virtio-scsi-pci,id=scsi0 -drive file=/lab/runsfb/pr42/data.img,format=raw,if=none,id=hd0 -device scsi-hd,bus=scsi0.0,drive=hd0 -device virtio-tablet-pci -net none -display none -vga std -serial file:/lab/runsfb/pr42/first/serial.log -qmp unix:/lab/runsfb/pr42/first/qmp.sock,server=on,wait=off -pidfile /lab/runsfb/pr42/first/qemu.pid -daemonize

# commands, errors and end of initial setup in dom0's journal (first-boot/initial-setup-commands.txt, complete)
2026-12-14T23:01:22+00:00 dom0 initial-setup[50023]: Initial Setup 0.3.101
2026-12-14T23:01:24+00:00 dom0 run-initial-setup[50102]: The XKEYBOARD keymap compiler (xkbcomp) reports:
2026-12-14T23:02:36+00:00 dom0 initial-setup[50023]: The installation has started.
2026-12-14T23:02:39+00:00 dom0 INFO:anaconda.core.threads:Running Thread: AnaTaskThread-DefaultKernelTask-1
2026-12-14T23:02:39+00:00 dom0 INFO:program:Running... /usr/bin/qubes-prefs default-kernel 6.18.51-1.fc41
2026-12-14T23:02:39+00:00 dom0 INFO:anaconda.core.threads:Thread Done: AnaTaskThread-DefaultKernelTask-1
2026-12-14T23:02:39+00:00 dom0 INFO:anaconda.core.threads:Running Thread: AnaTaskThread-DefaultPoolTask-1
2026-12-14T23:02:39+00:00 dom0 INFO:program:Running... /usr/sbin/lvcreate -l 90%FREE --thinpool vm-pool qubes_dom0
2026-12-14T23:02:41+00:00 dom0 INFO:program:Running... qvm-pool info vm-pool
2026-12-14T23:02:42+00:00 dom0 INFO:program:Running... /usr/bin/qvm-pool --add vm-pool lvm_thin -o volume_group=qubes_dom0,thin_pool=vm-pool,revisions_to_keep=2
2026-12-14T23:02:42+00:00 dom0 INFO:program:Running... /usr/bin/qubes-prefs default-pool vm-pool
2026-12-14T23:02:44+00:00 dom0 INFO:anaconda.core.threads:Thread Done: AnaTaskThread-DefaultPoolTask-1
2026-12-14T23:02:44+00:00 dom0 INFO:anaconda.core.threads:Running Thread: AnaTaskThread-InstallTemplateTask-1
2026-12-14T23:02:44+00:00 dom0 INFO:program:Running... /usr/bin/qvm-template install --nogpgcheck /var/lib/qubes/template-packages/qubes-template-debian-13-xfce-4.3.0-202609140233.noarch.rpm
2026-12-14T23:10:23+00:00 dom0 INFO:anaconda.core.threads:Thread Done: AnaTaskThread-InstallTemplateTask-1
2026-12-14T23:10:23+00:00 dom0 INFO:anaconda.core.threads:Running Thread: AnaTaskThread-InstallTemplateTask-2
2026-12-14T23:10:23+00:00 dom0 INFO:program:Running... /usr/bin/qvm-template install --nogpgcheck /var/lib/qubes/template-packages/qubes-template-fedora-44-xfce-4.3.0-202609140233.noarch.rpm
2026-12-14T23:16:29+00:00 dom0 INFO:anaconda.core.threads:Thread Done: AnaTaskThread-InstallTemplateTask-2
2026-12-14T23:16:29+00:00 dom0 INFO:anaconda.core.threads:Running Thread: AnaTaskThread-InstallTemplateTask-3
2026-12-14T23:16:29+00:00 dom0 INFO:program:Running... /usr/bin/qvm-template install --nogpgcheck /var/lib/qubes/template-packages/qubes-template-whonix-gateway-18-4.3.0-202607021547.noarch.rpm
2026-12-14T23:21:39+00:00 dom0 INFO:anaconda.core.threads:Thread Done: AnaTaskThread-InstallTemplateTask-3
2026-12-14T23:21:39+00:00 dom0 INFO:anaconda.core.threads:Running Thread: AnaTaskThread-InstallTemplateTask-4
2026-12-14T23:21:39+00:00 dom0 INFO:program:Running... /usr/bin/qvm-template install --nogpgcheck /var/lib/qubes/template-packages/qubes-template-whonix-workstation-18-4.3.0-202607021744.noarch.rpm
2026-12-14T23:25:46+00:00 dom0 qubesd[49371]: ERROR: vm.whonix-workstation-18: Start failed: Cannot connect to qrexec agent for 60 seconds, see /var/log/xen/console/guest-whonix-workstation-18.log for details
2026-12-14T23:25:48+00:00 dom0 INFO:anaconda.core.threads:Thread Done: AnaTaskThread-InstallTemplateTask-4
2026-12-14T23:25:48+00:00 dom0 INFO:anaconda.core.threads:Running Thread: AnaTaskThread-CleanTemplatePkgsTask-1
2026-12-14T23:25:50+00:00 dom0 INFO:anaconda.core.threads:Thread Done: AnaTaskThread-CleanTemplatePkgsTask-1
2026-12-14T23:25:50+00:00 dom0 INFO:anaconda.core.threads:Running Thread: AnaTaskThread-ConfigureDom0Task-1
2026-12-14T23:25:50+00:00 dom0 INFO:program:Running... systemctl disable rdisc.service
2026-12-14T23:25:50+00:00 dom0 INFO:program:Running... systemctl stop rdisc.service
2026-12-14T23:25:50+00:00 dom0 INFO:program:Running... systemctl disable kdump.service
2026-12-14T23:25:50+00:00 dom0 INFO:program:Running... systemctl stop kdump.service
2026-12-14T23:25:50+00:00 dom0 INFO:program:Running... systemctl disable libvirt-guests.service
2026-12-14T23:25:51+00:00 dom0 INFO:program:Running... systemctl stop libvirt-guests.service
2026-12-14T23:25:51+00:00 dom0 INFO:program:Running... systemctl disable salt-minion.service
2026-12-14T23:25:52+00:00 dom0 INFO:program:Running... systemctl stop salt-minion.service
2026-12-14T23:25:52+00:00 dom0 INFO:anaconda.core.threads:Thread Done: AnaTaskThread-ConfigureDom0Task-1
2026-12-14T23:25:52+00:00 dom0 INFO:anaconda.core.threads:Running Thread: AnaTaskThread-SetDefaultTemplateTask-1
2026-12-14T23:25:52+00:00 dom0 INFO:program:Running... /usr/bin/qubes-prefs default-template fedora-44-xfce
2026-12-14T23:25:53+00:00 dom0 INFO:anaconda.core.threads:Thread Done: AnaTaskThread-SetDefaultTemplateTask-1
2026-12-14T23:25:53+00:00 dom0 INFO:anaconda.core.threads:Running Thread: AnaTaskThread-ConfigureDefaultQubesTask-1
2026-12-14T23:25:53+00:00 dom0 INFO:program:Running... qubesctl saltutil.clear_cache
2026-12-14T23:25:59+00:00 dom0 INFO:program:Running... qubesctl saltutil.sync_all
2026-12-14T23:26:07+00:00 dom0 INFO:program:Running... qubesctl top.enable qvm.sys-net
2026-12-14T23:26:12+00:00 dom0 INFO:program:Running... qubesctl top.enable qvm.sys-firewall
2026-12-14T23:26:16+00:00 dom0 INFO:program:Running... qubesctl top.enable qvm.default-dispvm
2026-12-14T23:26:20+00:00 dom0 INFO:program:Running... qubesctl top.enable qvm.disposable-sys-firewall pillar=True
2026-12-14T23:26:24+00:00 dom0 INFO:program:Running... qubesctl top.enable qvm.disposable-sys-usb pillar=True
2026-12-14T23:26:28+00:00 dom0 INFO:program:Running... qubesctl top.enable qvm.personal
2026-12-14T23:26:30+00:00 dom0 INFO:program:Running... qubesctl top.enable qvm.work
2026-12-14T23:26:32+00:00 dom0 INFO:program:Running... qubesctl top.enable qvm.untrusted
2026-12-14T23:26:34+00:00 dom0 INFO:program:Running... qubesctl top.enable qvm.vault
2026-12-14T23:26:36+00:00 dom0 INFO:program:Running... qubesctl top.enable qvm.sys-whonix
2026-12-14T23:26:37+00:00 dom0 INFO:program:Running... qubesctl top.enable qvm.anon-whonix
2026-12-14T23:26:39+00:00 dom0 INFO:program:Running... qubesctl top.enable qvm.sys-usb
2026-12-14T23:26:41+00:00 dom0 INFO:program:Running... qubesctl --all state.highstate
2026-12-14T23:27:30+00:00 dom0 INFO:program:Running... qubesctl top.disable qvm.sys-net
2026-12-14T23:27:31+00:00 dom0 INFO:program:Running... qubesctl top.disable qvm.sys-firewall
2026-12-14T23:27:33+00:00 dom0 INFO:program:Running... qubesctl top.disable qvm.default-dispvm
2026-12-14T23:27:35+00:00 dom0 INFO:program:Running... qubesctl top.disable qvm.personal
2026-12-14T23:27:36+00:00 dom0 INFO:program:Running... qubesctl top.disable qvm.work
2026-12-14T23:27:38+00:00 dom0 INFO:program:Running... qubesctl top.disable qvm.untrusted
2026-12-14T23:27:40+00:00 dom0 INFO:program:Running... qubesctl top.disable qvm.vault
2026-12-14T23:27:41+00:00 dom0 INFO:program:Running... qubesctl top.disable qvm.sys-whonix
2026-12-14T23:27:43+00:00 dom0 INFO:program:Running... qubesctl top.disable qvm.anon-whonix
2026-12-14T23:27:45+00:00 dom0 INFO:program:Running... qubesctl top.disable qvm.sys-usb
2026-12-14T23:27:47+00:00 dom0 INFO:anaconda.core.threads:Thread Done: AnaTaskThread-ConfigureDefaultQubesTask-1
2026-12-14T23:27:47+00:00 dom0 INFO:anaconda.core.threads:Running Thread: AnaTaskThread-ConfigureNetworkTask-1
2026-12-14T23:27:47+00:00 dom0 INFO:program:Running... /usr/bin/qvm-prefs sys-firewall netvm sys-net
2026-12-14T23:27:47+00:00 dom0 INFO:program:Running... /usr/bin/qubes-prefs default-netvm sys-firewall
2026-12-14T23:27:47+00:00 dom0 INFO:program:Running... /usr/bin/qubes-prefs updatevm sys-firewall
2026-12-14T23:27:47+00:00 dom0 INFO:program:Running... /usr/bin/qubes-prefs clockvm sys-net
2026-12-14T23:27:47+00:00 dom0 INFO:program:Running... /usr/bin/qvm-start sys-firewall
2026-12-14T23:28:55+00:00 dom0 INFO:program:Running... systemctl start qubes-vm@sys-usb.service
2026-12-14T23:29:37+00:00 dom0 INFO:program:Running... systemctl start qubes-vm@sys-whonix.service
2026-12-14T23:30:29+00:00 dom0 INFO:anaconda.core.threads:Thread Done: AnaTaskThread-ConfigureNetworkTask-1
2026-12-14T23:30:29+00:00 dom0 INFO:anaconda.core.threads:Running Thread: AnaTaskThread-CreateDefaultDVMTask-1
2026-12-14T23:30:29+00:00 dom0 INFO:program:Running... /usr/bin/qubes-prefs default-dispvm default-dvm
2026-12-14T23:30:29+00:00 dom0 INFO:anaconda.core.threads:Thread Done: AnaTaskThread-CreateDefaultDVMTask-1
2026-12-14T23:30:29+00:00 dom0 initial-setup[50023]: The initial setup has finished.
2026-12-14T23:30:30+00:00 dom0 initial-setup[65404]: Initial Setup finished successfully, disabling
2026-12-14T23:30:30+00:00 dom0 initial-setup[65477]: Initial Setup has been disabled

# state after initial setup, written in dom0 by scripts/fb.sh (first-boot/state.log up to its journal excerpt; the excerpt and the input log are in the folder)
== dom0 after the first boot, 2026-12-15T10:01:45Z
boot_id 8b9f0011-25eb-4ae0-a935-31dec3808fb9
Qubes release 4.3.2 (R4.3)
 10:01:45 up 11:36,  4 users,  load average: 0.36, 0.45, 0.44
kernel command line: root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-4d7ec0ab-9149-449a-b08e-d676b46fec7f rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0
qubes-release-4.3-6.fc41.noarch
qubes-core-dom0-4.3.51-1.fc41.noarch
qubes-core-admin-client-4.3.35-1.fc41.noarch
qubes-anaconda-addon-4.3.4-1.fc41.noarch
anaconda-core-41.35-3.fc41.x86_64
rpm-4.20.1-1.fc41.x86_64

== keys in the RPM database of dom0
7f3fada4  Mon 14 Dec 2026 10:22:53 PM UTC  Qubes OS Release 4.3 Signing Key public key
9baef944  Mon 14 Dec 2026 10:22:53 PM UTC  Qubes OS Release 4.3 Unstable Signing Key public key
e99d6ad1  Mon 14 Dec 2026 10:22:53 PM UTC  Fedora (41) <fedora-41-primary@fedoraproject.org> public key

== initial setup
initial-setup.service: enabled=disabled active=inactive result=success
display manager: active
template packages left in /var/lib/qubes/template-packages: ls: cannot access '/var/lib/qubes/template-packages': No such file or directory 

== templates that qvm-template lists as installed
Installed Templates
debian-13-xfce         0:4.3.0-202609140233  @commandline
fedora-44-xfce         0:4.3.0-202609140233  @commandline
whonix-gateway-18      0:4.3.0-202607021547  @commandline
whonix-workstation-18  0:4.3.0-202607021744  @commandline

== qubes
please wait... ........................................................................................................
NAME                       CLASS       STATE    LABEL   TEMPLATE               NETVM
anon-whonix                AppVM       Halted   red     whonix-workstation-18  sys-whonix
debian-13-xfce             TemplateVM  Halted   black   -                      -
default-dvm                AppVM       Halted   red     fedora-44-xfce         sys-firewall
default-mgmt-dvm           AppVM       Halted   black   fedora-44-xfce         -
dom0                       AdminVM     Running  black   -                      -
fedora-44-xfce             TemplateVM  Halted   black   -                      -
personal                   AppVM       Halted   yellow  fedora-44-xfce         sys-firewall
sys-firewall               DispVM      Running  green   default-dvm            sys-net
sys-net                    AppVM       Running  red     fedora-44-xfce         -
sys-usb                    DispVM      Running  red     default-dvm            -
sys-whonix                 AppVM       Running  black   whonix-gateway-18      sys-firewall
untrusted                  AppVM       Halted   red     fedora-44-xfce         sys-firewall
vault                      AppVM       Halted   black   fedora-44-xfce         -
whonix-gateway-18          TemplateVM  Halted   black   -                      -
whonix-workstation-18      TemplateVM  Halted   black   -                      -
whonix-workstation-18-dvm  AppVM       Halted   red     whonix-workstation-18  sys-whonix
work                       AppVM       Halted   blue    fedora-44-xfce         sys-firewall

== defaults
default_template: fedora-44-xfce
default_netvm: sys-firewall
updatevm: sys-firewall
clockvm: sys-net
default_dispvm: default-dvm
```

</details>

Related to QubesOS/qubes-issues#11404

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Carbon and Claude Fable 5.2, with Claude Opus 5.5 and Claude Fable 5.1 for parts of the first boot, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
