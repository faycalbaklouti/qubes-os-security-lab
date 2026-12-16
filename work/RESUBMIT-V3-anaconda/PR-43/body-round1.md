A qube that can write to a USB drive, such as a compromised sys-usb, can get its code run as root by the installer before dom0 is installed. It labels the drive `OEMDRV` and puts a `/ks.cfg` and a driver-update RPM on it. If the drive is still attached when someone boots the installer's default entry, the installer runs both. Nothing has to be typed, and nothing in the boot menu or on screen shows it. I booted the R4.3.2 ISO's Xen, kernel and initrd in a KVM virtual machine with such a drive attached. A `%pre` script from its `/ks.cfg` and a file from its unsigned RPM both ran as uid 0, and the installer switched to an automated install.

Two udev rules in Anaconda's dracut module cause this. One loads `/ks.cfg` from `LABEL=OEMDRV` when no `inst.ks` is given. The other applies driver updates from it unless the driver disk menu is requested, also when `inst.ks` is given, and it doesn't check signatures. Qubes OS already has a visible entry for unattended installs, "OEM installation (with kickstart file)", so it doesn't need these rules. The new patch removes both.

Kickstarts and driver disks named with `inst.ks=` or `inst.dd=` work as before, and so does the OEM installation entry. The one other change in behaviour is that boots that name no driver disk no longer wait for disks (`inst.wait_for_disks`, 5 seconds by default). Upstream added that wait for OEMDRV.

marmarek agreed in the issue to disable OEMDRV as extra hardening. For `release4.3`, the patch file applies unchanged, but the spec line conflicts because that branch ends at patch 0045.

<details><summary><strong>Testing and verification</strong></summary>

I ran 15 boots of the R4.3.2 ISO's Xen, kernel and initrd in a KVM virtual machine, with an `OEMDRV` USB drive holding a `/ks.cfg` and an unsigned driver-update RPM that each print a marker when they run. With the default entry's arguments, both markers showed "ran as uid=0" with the released initrd and with the hook scripts built from `main`. With the scripts built from this change, neither ran, and the installer stopped at its first question. With this change, `inst.ks=hd:LABEL=OEMDRV:/ks.cfg` and `inst.dd=hd:LABEL=OEMDRV` still work, bare `inst.dd` still shows the driver disk menu, and the OEM installation entry still runs the `QUBES_OEM` kickstart but no longer applies the driver update. I didn't test real hardware, a UEFI boot through GRUB, an install to the end, or a qube writing the label. All logs are on the proof page: PROOF_URL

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
