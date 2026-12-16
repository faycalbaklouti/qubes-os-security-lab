# Council RESUBMIT-V3-core-admin-linux-2-PR-255-prose, round 1 (prose, QubesOS/qubes-core-admin-linux), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-linux-2-PR-255-prose/round-1/cut-body.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "LVM in dom0's initramfs activates it while the initramfs waits for the passphrase, and after the user unlocks the real disk, the system on the second disk runs as dom0 with dom0's LUKS container open." WITH "LVM activates it while dom0's initramfs waits for the passphrase. Once the user unlocks the real disk, the second disk's system runs as dom0 with dom0's LUKS container open."
- REPLACE "On Qubes OS 4.3.2, I observed dom0 boot the second disk's system with the stock package." WITH "With stock Qubes OS 4.3.2, dom0 booted the second disk's system."
- REPLACE "A default install doesn't give a qube such a disk, so this needs one to be in the machine at the next boot." WITH "The disk must be present at the next boot. A default install doesn't give a qube such a disk."
- REPLACE "The devices file, `/etc/lvm/devices/system.devices`, limits LVM to dom0's own PVs on the running system, but dracut doesn't copy it into the initramfs." WITH "`/etc/lvm/devices/system.devices` limits LVM to dom0's own PVs on the running system, but dracut omits it from the initramfs."
- REPLACE "Copy the devices file, when there is one, into hostonly images; an existing install gets it with the next kernel update or `dracut -f`." WITH "Copy the devices file into hostonly images if it exists. Existing installs get it with the next kernel update or `dracut -f`."
- REPLACE "For no-hostonly images, add a cmdline hook that creates the file at boot from the LUKS devices named on the kernel command line (`rd.luks.uuid=` on a default install, also `rd.luks.name=` and the forms without `rd.`)." WITH "In no-hostonly images, a cmdline hook builds the file at boot from LUKS devices on the kernel command line. It accepts `rd.luks.uuid=` (the default), `rd.luks.name=` and both without the prefix."
- REPLACE "With LUKS devices on the command line, LVM in a no-hostonly image uses only those devices, so dom0 will no longer boot if its root LV needs any other PV, for example an unencrypted PV in the root volume group." WITH "When the command line names LUKS devices, no-hostonly images restrict LVM to those devices. Dom0 then fails to boot if its root LV needs another PV, such as an unencrypted one in the same VG."
- REPLACE "One question is still open from the thread: are the LUKS devices enough for the signed UKI, or should the hook also read an explicit list of devices from the kernel command line?" WITH "Are the LUKS devices enough for the signed UKI, or should the hook also read an explicit device list from the kernel command line?"
- REPLACE "I installed the package built from this commit on top of `release4.3` (4.3.26), the stock 4.3.26 package and a build with the commit reverted in dom0 of Qubes OS 4.3.2 in a KVM virtual machine, with a second disk holding an unencrypted `qubes_dom0` volume group that I prepared on the KVM host, not in a qube." WITH "In Qubes OS 4.3.2 dom0 under KVM, I installed stock 4.3.26, `release4.3` (4.3.26) with this commit, and a build with it reverted. I prepared the second disk's unencrypted `qubes_dom0` VG on the KVM host, not in a qube."
- REPLACE "started a qube and a qube on a second LVM pool" WITH "started two qubes, one on a second LVM pool"
- REPLACE "All logs are on the proof page:" WITH "Full logs:"
- REPLACE "One line per boot of the test dom0; SECOND_DISK_ROOT means the root filesystem came from the second disk, DOM0_UP means dom0 came up from its own disk:" WITH "One line per boot. SECOND_DISK_ROOT means dom0 booted from the second disk; DOM0_UP means it booted from its own disk:"
- REPLACE "This commit, same initramfs kind: the hook ran, and the root is on dom0's LUKS device:" WITH "Patched no-hostonly initramfs: the hook ran and root is on dom0's LUKS device:"

### Reader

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
