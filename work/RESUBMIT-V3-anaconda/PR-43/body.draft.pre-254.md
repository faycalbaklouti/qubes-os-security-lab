A qube that can write to a USB drive, for example sys-usb, can label it `OEMDRV` and have the installer run the drive's kickstart and driver updates as root, before dom0 is installed. The drive only has to be attached when someone boots the default entry. Nothing in the boot menu or on screen shows it. I showed this with the R4.3.2 ISO's Xen, kernel and initrd in a KVM virtual machine. A `%pre` script from the drive's `/ks.cfg` and a file from its unsigned driver-update RPM both ran as uid 0, and the installer switched to an automated install. I prepared the drive outside a qube.

The new patch removes both OEMDRV udev rules from the dracut stage. Both have to go, because the driver-update rule also runs when `inst.ks=` is given, so it runs from the OEM installation entry too. Kickstarts and driver disks named with `inst.ks=` or `inst.dd=` work as before, and so does the OEM installation entry. Boots that name no driver disk also lose the disk wait (`inst.wait_for_disks`, 5 seconds by default) that upstream added for OEMDRV. On the issue, marmarek agreed to disable OEMDRV as extra hardening.

<details><summary><strong>Testing and verification</strong></summary>

I booted the R4.3.2 ISO's Xen, kernel and initrd in a KVM virtual machine with a USB drive labeled `OEMDRV`, whose `/ks.cfg` and unsigned driver-update RPM each print a marker when they run. With the default entry's arguments, both markers showed "ran as uid=0" with the released initrd and with `main`, and the installer switched to an automated install. With this change neither ran, and the installer stopped at its first question. `inst.ks=hd:LABEL=OEMDRV:/ks.cfg`, `inst.dd=hd:LABEL=OEMDRV`, bare `inst.dd` and the OEM installation entry still work, and the installer still starts with no drive attached and behind the media check. I didn't test real hardware, a UEFI boot through GRUB, an install to the end, or a qube writing the label. All logs are on the proof page: PROOF_URL

</details>

<details><summary>Serial console, default entry</summary>

Before, released initrd:

```
[    0.643295] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
DD-MARKER: driver-update RPM from the OEMDRV volume ran as uid=0
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
KS-MARKER: /ks.cfg from the OEMDRV volume ran as uid=0
16:28:47 Not asking for VNC because of an automated install
```

After, with this change:

```
[    0.616417] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
custom partitioning for full control over the disk layout. Would you like to useVNC mode instead?1) Start VNC
```

</details>

Fixes QubesOS/qubes-issues#11406

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the installer boots in a KVM virtual machine, with nothing checked by hand.
