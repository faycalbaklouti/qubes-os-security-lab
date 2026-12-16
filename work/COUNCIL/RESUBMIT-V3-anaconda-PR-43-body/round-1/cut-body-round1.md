A qube with write access to a USB drive, such as a compromised sys-usb, can run code as root in the installer before dom0 is installed. It labels the drive `OEMDRV` and puts a `/ks.cfg` and a driver-update RPM on it. If the drive is still attached when someone boots the installer's default entry, the installer runs both. This requires no input and gives no indication in the boot menu or on screen.  The kickstart's `%pre` script and a file from the unsigned RPM ran as root, and the installer switched to automated installation.

The patch removes two udev rules from Anaconda's dracut module. One loads `/ks.cfg` from `LABEL=OEMDRV` when no `inst.ks` is given. The other applies driver updates without checking signatures, even with `inst.ks`, unless the driver disk menu is requested. Qubes OS already has a visible entry for unattended installs, "OEM installation (with kickstart file)", so it doesn't need these rules. 

 Boots without an explicit driver disk also skip the wait upstream added for OEMDRV (`inst.wait_for_disks`, 5 seconds by default).

marmarek agreed in the issue to disable OEMDRV as extra hardening. On `release4.3`, the patch applies unchanged, but the spec line conflicts because the branch ends at patch 0045.

<details><summary><strong>Testing and verification</strong></summary>

I ran 15 boots of the R4.3.2 ISO's Xen, kernel and initrd in a KVM virtual machine, with an `OEMDRV` USB drive holding a `/ks.cfg` and an unsigned driver-update RPM that each print a marker when they run. With the default entry's arguments, both markers showed "ran as uid=0" with the released initrd and with the hook scripts built from `main`. With the scripts built from this change, neither ran, and the installer stopped at its first question. `inst.ks=hd:LABEL=OEMDRV:/ks.cfg` and `inst.dd=hd:LABEL=OEMDRV` still work. Bare `inst.dd` still shows the driver disk menu. The OEM entry still runs the `QUBES_OEM` kickstart but no longer applies the driver update. I didn't test real hardware, a UEFI boot through GRUB, an install to the end, or a qube writing the label. All logs are on the proof page: PROOF_URL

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

After, with the two scripts built from this change:

```
[    0.616417] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
custom partitioning for full control over the disk layout. Would you like to useVNC mode instead?1) Start VNC
```

</details>

Fixes QubesOS/qubes-issues#11406

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests in a KVM virtual machine, with nothing checked by hand.
