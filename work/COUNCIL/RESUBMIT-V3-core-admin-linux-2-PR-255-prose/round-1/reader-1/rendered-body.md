A malicious qube with write access to a second internal disk can make dom0 boot that disk's system instead of its own. It writes an unencrypted volume group named `qubes_dom0` there. LVM activates it while dom0's initramfs waits for the passphrase. Once the user unlocks the real disk, the second disk's system runs as dom0 with dom0's LUKS container open. Another OS on that disk can do the same. With stock Qubes OS 4.3.2, dom0 booted the second disk's system. The disk must be present at the next boot. A default install doesn't give a qube such a disk.

`/etc/lvm/devices/system.devices` limits LVM to dom0's own PVs on the running system, but dracut omits it from the initramfs.

Copy the devices file into hostonly images if it exists. Existing installs get it with the next kernel update or `dracut -f`. The signed UKI uses a no-hostonly image, which can't include one host's devices file. In no-hostonly images, a cmdline hook builds the file at boot from LUKS devices on the kernel command line. It accepts `rd.luks.uuid=` (the default), `rd.luks.name=` and both without the prefix. If the command line names no LUKS devices, the hook writes no file and LVM scans as before.

When the command line names LUKS devices, no-hostonly images restrict LVM to those devices. Dom0 then fails to boot if its root LV needs another PV, such as an unencrypted one in the same VG. A hostonly image still boots such a layout.

Are the LUKS devices enough for the signed UKI, or should the hook also read an explicit device list from the kernel command line?

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#11407

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the boot tests on Qubes OS 4.3.2 in a KVM virtual machine, with nothing checked by hand.
