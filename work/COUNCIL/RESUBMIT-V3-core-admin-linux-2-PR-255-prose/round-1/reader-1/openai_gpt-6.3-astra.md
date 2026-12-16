1. A second internal disk can supply a fake `qubes_dom0` volume group and cause dom0 to boot an attacker’s OS. The change restricts which disks LVM can use during early boot, including when booting a signed UKI.

2. A qube with write access to a second internal disk, or another OS on that disk, can take over dom0 at the next boot. The attacker’s system runs after the user unlocks the real dom0 disk. A default installation doesn’t grant a qube that access.

3. Hostonly images inherit dom0’s existing LVM devices file. Generic images build one at boot from the LUKS devices named on the kernel command line. Without those parameters, LVM continues scanning as before.

4. Dracut currently leaves out the restriction that protects the running system. A signed UKI must work across machines, so it can’t carry a particular host’s devices file.

5. I’d check whether we support signed UKI installations whose root volume spans encrypted and unencrypted PVs. If so, I’d want a way to specify the additional devices before merging. I’d also check that the hook runs before any LVM activation and that all supported boot configurations supply the expected parameters.

6. I would have skimmed these sentences:

   > With stock Qubes OS 4.3.2, dom0 booted the second disk's system.

   > Existing installs get it with the next kernel update or `dracut -f`.

   > It accepts `rd.luks.uuid=` (the default), `rd.luks.name=` and both without the prefix.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the boot tests on Qubes OS 4.3.2 in a KVM virtual machine, with nothing checked by hand.

7. Yes. I’d want to see whether the tests covered both image types, whether the real dom0 booted with the second disk still attached, and which root volume layouts were tested. The stated boot regression makes that particularly relevant.
