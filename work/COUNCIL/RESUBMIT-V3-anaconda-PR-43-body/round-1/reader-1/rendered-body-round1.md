A qube with write access to a USB drive, such as a compromised sys-usb, can run code as root in the installer before dom0 is installed. It labels the drive `OEMDRV` and puts a `/ks.cfg` and a driver-update RPM on it. If the drive is still attached when someone boots the installer's default entry, the installer runs both. This requires no input and gives no indication in the boot menu or on screen.  The kickstart's `%pre` script and a file from the unsigned RPM ran as root, and the installer switched to automated installation.

The patch removes two udev rules from Anaconda's dracut module. One loads `/ks.cfg` from `LABEL=OEMDRV` when no `inst.ks` is given. The other applies driver updates without checking signatures, even with `inst.ks`, unless the driver disk menu is requested. Qubes OS already has a visible entry for unattended installs, "OEM installation (with kickstart file)", so it doesn't need these rules. 

 Boots without an explicit driver disk also skip the wait upstream added for OEMDRV (`inst.wait_for_disks`, 5 seconds by default).

marmarek agreed in the issue to disable OEMDRV as extra hardening. On `release4.3`, the patch applies unchanged, but the spec line conflicts because the branch ends at patch 0045.

[collapsed: Testing and verification]

[collapsed: Serial console, default entry]

Fixes QubesOS/qubes-issues#11406

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests in a KVM virtual machine, with nothing checked by hand.
