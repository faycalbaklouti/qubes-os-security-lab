1. The default Qubes installer trusts installation instructions and driver updates on an attached drive labeled `OEMDRV`. This patch removes both automatic loading paths so a compromised qube can't use that drive to run code as root during a subsequent installation.

2. Anyone who boots the default installer entry with a USB drive that an untrusted qube could write to risks running attacker-controlled code as root before dom0 is installed. The installer gives no warning.

3. It removes the two udev rules that automatically load kickstart files and unsigned driver updates. Boots without an explicit driver disk also skip the default five-second wait for `OEMDRV`.

4. Qubes already has an explicit boot menu entry for unattended installation, so it doesn't need to discover installation instructions automatically on ordinary boots.

5. I'd check that the explicit OEM installation entry still works, that explicitly requested driver disks still load, and that removing the wait doesn't affect discovery of slow installation media.

6. I would have skimmed these sentences:

   > I reproduced this with the R4.3.2 ISO's Xen, kernel and initrd in a KVM virtual machine.

   > The kickstart's `%pre` script and a file from the unsigned RPM ran as root, and the installer switched to automated installation.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests in a KVM virtual machine, with nothing checked by hand.

7. Yes. I want to see that the patched installer ignores both inputs on a default boot and that the explicitly requested installation paths still work. The visible description gives the before result but not the after result.
