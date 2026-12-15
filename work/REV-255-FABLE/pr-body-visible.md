dom0 can boot the root filesystem of another disk instead of its own. Before the user has typed the passphrase, LVM in the initramfs activates an unencrypted `qubes_dom0` volume group on that disk. After the user unlocks the real disk, the system on the other disk runs as dom0 with the LUKS container open.

Security grounds: if a malicious qube has write access to a second internal disk, it can write such a volume group there, and its own system then runs as dom0 at the next boot. So can another OS on that disk. A default install doesn't attach an internal disk to a qube, and the disk has to stay in the machine until that boot. I reproduced this on Qubes OS 4.3.2 in a KVM virtual machine, with a second disk that I prepared on the KVM host, not in a qube.

The LVM devices file limits the running dom0 to its own PVs, but dracut doesn't copy it into the initramfs. A hostonly image now gets a copy of the file as it is at build time, if it exists. So an existing install gets the copy with the next kernel update or `dracut -f`, and a PV added to `qubes_dom0` later reaches the initramfs the same way. The signed UKI uses a no-hostonly image, which can't include the devices file of one host. In no-hostonly images, a cmdline hook creates the file at boot from the LUKS devices named on the kernel command line. On a default install, the hook uses the LUKS UUID that GRUB already passes. The UKI gets the hook at its next build with this package.

When the kernel command line names LUKS devices, LVM in a no-hostonly image uses only those devices, so dom0 will no longer boot if its root LV needs any other PV. When it names none, the hook writes no file and LVM scans as before.

I built the package from this commit on top of `release4.3` (4.3.26), and once more with the commit reverted. I installed each of them, and the stock 4.3.26 package, in dom0 of that system. With the second disk attached, dom0 booted from:

| Boot of the installed dom0 | 4.3.26 and reverted | this commit |
|---|---|---|
| hostonly initramfs | second disk | own disk |
| no-hostonly initramfs of the UKI, through GRUB | second disk | own disk |
| unsigned UKI, from the UEFI shell | second disk (4.3.26 only) | own disk |

dom0 with this commit also booted normally from both kinds of initramfs, started a qube, and started another one whose private volume was on a second LVM pool. I didn't test GRUB chainloading the UKI or booting a signed UKI with Secure Boot on.

I also booted the no-hostonly initramfs directly in QEMU, on test disks with other layouts. LUKS1 still booted, and so did a root VG on two LUKS devices. One more layout had a volume group with an encrypted and an unencrypted PV, and the root LV on the unencrypted one. It booted with the 4.3.26 image, but with the image from this commit dracut timed out waiting for the root device. The [proof folder](<PROOF_URL>) has all logs.
