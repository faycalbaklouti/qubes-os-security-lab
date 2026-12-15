dom0 can boot the root filesystem of another disk instead of its own. LVM in the initramfs activates a `qubes_dom0` volume group on that disk while dom0 waits for the passphrase. After the user unlocks the real disk, the other disk's system runs as dom0, with the LUKS container unlocked.

Security grounds: a malicious qube that a second internal disk is attached to, or another OS on that disk, can write such a volume group with its own root filesystem. Their system then runs as dom0 and can read the user's unlocked data. This needs a second internal disk that stays connected at boot. I showed it on Qubes OS 4.3.2 with both kinds of initramfs and with the unified image (table below).

The LVM devices file limits the running dom0 to its own PVs, but dracut doesn't copy it into the initramfs. Hostonly images now get a copy. A no-hostonly image, such as the one in the signed UKI, can't carry host files. For it, a cmdline hook creates the devices file at boot from the LUKS devices that the kernel command line names (`rd.luks.uuid=` on a default install). The installer, GRUB and the UKI build need no change. Without LUKS options the hook does nothing.

A root LV on a PV outside those LUKS devices no longer boots from a no-hostonly image. It still boots from a hostonly one. LVM also prints two notices at boot, about the ignored `lvm.conf` filter and, with the hook, about a PVID missing from the devices file. Neither stops the boot.

I built the package from this commit cherry-picked onto `release4.3` (4.3.26) and installed it in dom0 of Qubes OS 4.3.2 in a KVM virtual machine. With an unencrypted `qubes_dom0` volume group on a second disk:

| Boot | 4.3.26 | this commit | reverted |
|---|---|---|---|
| hostonly initramfs | other disk's root | dom0 | other disk's root |
| no-hostonly initramfs from the unified image | other disk's root | dom0 | other disk's root |
| unified image under UEFI | other disk's root | dom0 | not run |

Normal boots, starting a qube and a second LVM pool with a qube on it work with both images. Not tested: a signed image with Secure Boot on, and real hardware. The [proof folder](<PROOF_URL>) has the full logs and boots of more layouts, such as LUKS1 and a root VG with an unencrypted PV.
