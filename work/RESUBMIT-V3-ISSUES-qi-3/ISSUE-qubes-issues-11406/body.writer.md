Title: Installer default boot entry runs /ks.cfg and unsigned driver updates from any OEMDRV-labelled volume [sec:mid]

### Qubes OS release

Qubes OS 4.3.2 (`Qubes-R4.3.2-x86_64.iso`, `anaconda-41.35-3.fc41`)

### Brief summary

A malicious qube that once had a USB drive or a second disk attached can label a filesystem on it `OEMDRV` and put a `/ks.cfg` and driver-update RPMs on it. If the device is still connected when the user boots the installer with the default "Install Qubes OS R4.3.2" entry, the installer runs those files as root. This can happen during a reinstall after a compromise. A kickstart's `%post` section would then run in the new dom0. I booted the official ISO in KVM with a stick labelled `OEMDRV`, and it ran the stick's `%pre` script and an unsigned driver-update RPM as root. The same stick labelled `NOTOEM` was ignored.

This is not the `QUBES_OEM` path. A `QUBES_OEM` volume adds a visible "OEM installation (with kickstart file)" entry to the GRUB menu. Upstream Anaconda's dracut hooks pick up `OEMDRV` without any menu entry, and nothing in GRUB or the installer shows that the volume was used.

### Steps to reproduce

1. Create a stick image, then attach it to the machine as a USB stick or second disk:
   ```
   cat > ks.cfg <<'EOF'
   %pre
   echo "EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=$(id -u) ($(id -un))" > /dev/console
   %end
   EOF
   truncate -s 8M stick.img
   mkfs.vfat -n OEMDRV stick.img && mcopy -i stick.img ks.cfg ::
   ```
2. Boot `Qubes-R4.3.2-x86_64.iso` and pick the default "Install Qubes OS R4.3.2" entry. Don't add `inst.ks=` or `inst.dd=`.

### Expected behavior

The installer ignores the `OEMDRV` volume and starts the normal interactive install.

### Actual behavior

The `%pre` script runs as root, and the installer says "Not asking for VNC because of an automated install".

### Additional information

If the stick also holds a driver update (`rhdd3` plus an unsigned `rpms/x86_64/*.rpm`), the installer unpacks it and runs it before stage 2 starts. The cause is upstream Anaconda's dracut hook. When no `inst.ks=` is given, it waits for a disk labelled `OEMDRV` and fetches `/ks.cfg` from it: https://github.com/rhinstaller/anaconda/blob/4dff289f11d954babafc8895e2c643f22d841984/dracut/kickstart-genrules.sh#L35-L41. `dracut/driver-updates-genrules.sh` does the same for driver updates. `QubesOS/qubes-anaconda` main has the same code.

I made the stick with `mkfs.vfat` outside Qubes, not from a qube, and I didn't run `%post` in an installed dom0.

**Workaround:** Before booting the installer, disconnect every USB drive except the installer itself. Then check that no internal disk has a filesystem labelled `OEMDRV` (`blkid -L OEMDRV`).

**Fix:** QubesOS/qubes-anaconda#43 drops the two automatic `LABEL=OEMDRV` rules. An explicit `inst.ks=hd:LABEL=OEMDRV:/ks.cfg` or `inst.dd=hd:LABEL=OEMDRV` still works, and the `QUBES_OEM` entry is not affected. With the patched initrd, the installer ignored the same stick and the normal graphical installer started.

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e970615be0032ceb6324c143c15bdce27b775d09/proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/README.md

<details><summary>Serial console of the stock ISO with the OEMDRV stick</summary>

```
[    0.667592] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
EXP-U9-OEMDRV-DD: unsigned driver-update RPM from OEMDRV executed as uid=0 (root)
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
17:13:26 Running pre-installation scripts
EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=0 (root)
17:13:28 Not asking for VNC because of an automated install
```

</details>

Written with AI assistance: AI models found the bug, ran the tests in a KVM virtual machine and wrote this text, with nothing checked by hand.
