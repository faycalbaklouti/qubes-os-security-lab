### Qubes OS release

R4.3.2 (`Qubes-R4.3.2-x86_64.iso`, `anaconda-41.35-3.fc41`)

### Brief summary

The R4.3.2 installer runs the kickstart file of any attached volume labelled OEMDRV and unpacks unsigned driver-update packages from it, without a boot option that asks for this. A compromised qube could make the installer, which sets up the new dom0, run its commands as root. The qube only has to be able to write a volume labelled OEMDRV to a drive that stays attached until the next install or reinstall. sys-usb, for example, can write to USB drives, and a qube can write to a disk assigned to it. In KVM, I tested the R4.3.2 ISO with a prepared disk image labelled `OEMDRV`: the installer ran its `%pre` script as root and treated the session as an automated install. Anaconda looks for `OEMDRV` on its own, and this is separate from the `QUBES_OEM` boot entry.

### Steps to reproduce

1. Write this `ks.cfg`:
   ```
   %pre
   echo "OEMDRV-KS: /ks.cfg from attached volume executed as uid=$(id -u) ($(id -un))" > /dev/console
   %end
   ```
2. Put it on a FAT image labelled `OEMDRV`, then attach the image to the machine as a USB drive or write it to a USB stick:
   ```
   dd if=/dev/zero of=stick.img bs=1M count=32
   mkfs.vfat -n OEMDRV stick.img
   mcopy -i stick.img ks.cfg ::
   ```
3. In the boot menu of the ISO, press `e` on "Install Qubes OS R4.3.2". Remove `quiet` and give the kernel `console=hvc0`. For Xen, replace `console=none` with a serial console, so that the serial console shows the output. Don't add `inst.ks=` or `inst.dd=`.

My run booted Xen and the installer kernel from the ISO directly in QEMU, not through the boot menu, with `console=com1 com1=115200,8n1 dom0_mem=4096M smt=off` for Xen and the kernel options in the excerpt below. The image also held an unsigned driver-update package that provides `installer-enhancement = 19.0` and adds a drop-in to `anaconda.service`. The command of that drop-in printed the `OEMDRV-DD` line below. I didn't run the steps without that package.

### Expected behavior

The installer ignores the image and starts the interactive install, as it did in the control run with a second image that holds the same files, labelled `NOTOEM`.

### Actual behavior

The `%pre` script ran as root, and Anaconda treated the session as an automated install. The command from the driver-update package also ran as root, before Anaconda announced its start. Selected lines of the serial log, with terminal control codes, the tmux status bar and the test label of the two marker lines cut:

```
[    0.667592] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
OEMDRV-DD: unsigned driver-update RPM from OEMDRV executed as uid=0 (root)
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
17:13:26 Running pre-installation scripts
OEMDRV-KS: /ks.cfg from attached volume executed as uid=0 (root)
17:13:28 Not asking for VNC because of an automated install
```

### Additional information

I stopped before the installation itself, so nothing here shows an effect on the installed system.

Workaround: disconnect the external drives you don't need before you start the installer. For internal disks, run `sudo blkid -L OEMDRV` in dom0 before a reinstall. No output means there is no such volume.

In the [boot menu of the ISO](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e970615be0032ceb6324c143c15bdce27b775d09/proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/efi-grub.cfg), the entry "Install Qubes OS R4.3.2" has the kernel options of my run plus `quiet`. The default entry is "Test media and install Qubes OS R4.3.2", which adds only `rd.live.check`.

Fix: QubesOS/qubes-anaconda#43.

[Test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e970615be0032ceb6324c143c15bdce27b775d09/proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/README.md) and serial logs: [run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e970615be0032ceb6324c143c15bdce27b775d09/proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/1-before-stock-oemdrv-serial.log), [control](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e970615be0032ceb6324c143c15bdce27b775d09/proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/2-control-stock-notoem-serial.log).

<details><summary>Selected lines of both serial logs, in log order (terminal control codes, tmux status bars and other screen text around the lines, and the test label cut)</summary>

```
== image labelled OEMDRV
[    0.667592] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
[   16.230233] usb-storage 2-1:1.0: USB Mass Storage device detected
[   17.331732] sd 7:0:0:0: [sda] Attached SCSI removable disk
OEMDRV-DD: unsigned driver-update RPM from OEMDRV executed as uid=0 (root)
Starting installer, one moment...
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
17:13:26 Running pre-installation scripts
OEMDRV-KS: /ks.cfg from attached volume executed as uid=0 (root)
17:13:28 Not asking for VNC because of an automated install

== control: a second image with the same files, labelled NOTOEM
[    0.653649] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
[   16.059785] usb-storage 2-1:1.0: USB Mass Storage device detected
[   17.215980] sd 7:0:0:0: [sda] Attached SCSI removable disk
Starting installer, one moment...
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
Text mode provides a limited set of installation options. It does not offer
custom partitioning for full control over the disk layout. Would you like to use
VNC mode instead?
1) Start VNC
2) Use text mode
```

</details>

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Carbon, review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, text by Claude Fable 5.2 and Claude Opus 5.5, title first written by Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
