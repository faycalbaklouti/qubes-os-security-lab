### Qubes OS release

Qubes OS 4.3.2, Btrfs layout, dom0 as installed from the ISO (lvm2 2.03.25-4.fc41)

### Brief summary

A malicious qube in the default pool can stop dom0 from starting, creating or resizing qubes in an LVM pool added later to a Btrfs install. A fresh Btrfs install has no LVM devices file, so the LVM parser in dom0 reads metadata that the qube writes on its own volume. [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt) lists these blocked operations for systems with both LVM and non-LVM pools, and says that this exposure of the parser could be chained with another attack.

Btrfs isn't the default layout. The [secondary storage guide](https://doc.qubes-os.org/en/latest/user/advanced-topics/secondary-storage.html#for-lvm) describes how advanced users can add an LVM pool on a second disk. The devices file stays missing only if LVM sees a volume group when the user runs `pvcreate`, for example on a running qube's volume or an attached disk. The qube must also know or guess the name of the new volume group.

I tested this in a KVM VM. After one start that still worked, all three operations failed with a duplicate volume group error. Starting worked again once the malicious qube stopped. I didn't test whether a qube that knows the volume group UUID could also imitate other qubes' disks, as QSB-078 says.

### Steps to reproduce

The second disk was a LUKS volume on a loop device. To stand in for a compromised qube, I used a throwaway qube in the default pool, which wrote prepared LVM metadata onto its own volume. Earlier checks had run on the same dom0, so I removed any devices file and the LVM hints file before this run. The [test log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/670b1371eb5669b50d7fdd4b291d1766f0369d12/proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/u25vb-vb03b.txt#L9-L62) covers steps 2 to 8.

1. The [fresh install](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/670b1371eb5669b50d7fdd4b291d1766f0369d12/proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/u25vb-vb01.txt#L30-L37) had no devices file in dom0, and `global_filter` accepted all devices.
2. The throwaway qube wrote a volume group onto its volume.
3. With the commands from the guide, I created the volume group `ver_secpool` and a thin pool on the second disk, and added the thin pool to Qubes OS as an LVM pool. `pvcreate` printed `Not creating system devices file due to existing VGs.`
4. I created `lvm-test` in the LVM pool, started it, stopped it and checked that it was halted.
5. The throwaway qube replaced its volume group with one named `ver_secpool`, like the one from step 3.
6. I started `lvm-test`, stopped it and tried to start it again.
7. I tried to resize the private volume of `lvm-test`, create a second qube in the LVM pool and start `lvm-test` once more.
8. I stopped the throwaway qube and started `lvm-test` again.

### Expected behavior

LVM in dom0 should ignore volumes that qubes control. Qubes OS 4.3 does this with the devices file instead of the `global_filter` change that fixed QSB-078 (QubesOS/qubes-issues#9421). The user should still be able to start, create and resize qubes in the LVM pool.

### Actual behavior

The first start in step 6 succeeded. By the time `lvm-test` had stopped, LVM had rewritten its hints file and recorded `# info: duplicate_vgnames`. Both later starts failed, and so did resizing the volume and creating the second qube. Each error included this line:

```
  Multiple VGs found with the same name: skipping ver_secpool
```

Once the throwaway qube stopped, `lvm-test` started again.

### Additional information

In a separate run, I worked around the failures while the qube with the colliding volume group kept running ([log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/670b1371eb5669b50d7fdd4b291d1766f0369d12/proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/u25vb-vb07.txt#L8-L36)). After `lvmdevices --adddev` on the LUKS mapping of the second disk, `lvmdevices --check` passed, and I could start and create qubes in the LVM pool again. I didn't retest resizing.

In another run, `lvmdevices --adddev` right after `pvcreate` avoided the problem. Starting and creating qubes kept working after a qube wrote a colliding volume group ([log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/670b1371eb5669b50d7fdd4b291d1766f0369d12/proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/u25vb-vb08.txt#L196-L211)).

I think the installer should create a valid empty devices file on Btrfs installs, as qubes-dist-upgrade does with `lvmdevices --refresh --update` on systems without volume groups. With such a file in place, `pvcreate` added the new disk to it, and the colliding volume group had no effect on starting, creating or removing qubes ([record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/670b1371eb5669b50d7fdd4b291d1766f0369d12/proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/README.md#a-fix-and-what-was-tested-of-it)). I tested only that resulting state, not an installer change. My related PR QubesOS/qubes-dist-upgrade#26 changes which devices the upgrade puts into the devices file.

<details><summary>Failure and recovery on Qubes OS 4.3.2 (log excerpt; qube name and run markers shortened, rc is the exit code)</summary>

```
WROTE_GUESTVG
  Physical volume "/dev/mapper/ver-sec2-luks" successfully created.
  Not creating system devices file due to existing VGs.
ls: cannot access '/etc/lvm/devices/system.devices': No such file or directory
  Not creating system devices file due to existing VGs.
  Volume group "ver_secpool" successfully created
  Thin pool volume with chunk size 64.00 KiB can address at most <15.88 TiB of data.
  Logical volume "poolhd0" created.
baseline lvm-test start OK
lvm-test state after stop: lvm-test|Halted
-- guest writes colliding ver_secpool VG --
WROTE_SECPOOL
-- /run/lvm/hints before start --
# Created by lvcreate pid 26061 Sun Dec 13 17:21:40 2026
hints_version: 2.1
global_filter:a|.*|
filter:a|.*|
scan_lvs:0
devices_file:.
scan:/dev/mapper/ver-sec2-luks pvid:DuYfkUZf8BLtsmgr2GA8fjAjQFsRp79P devn:252:2 vg:ver_secpool
scan:/dev/loop2 pvid:wQdMHD53hSiCxZsva3SwXjwJ8xhEzPwh devn:7:2 vg:ver_guestvg
devs_hash: 4271374197 13
-- try 1: qvm-start while /run/lvm/hints may be warm --
try 1 start rc=0
-- /run/lvm/hints after try 1 --
# Created empty by lvs pid 26741 Sun Dec 13 17:22:34 2026
# info: duplicate_vgnames
-- try 2: qvm-start again --
Error:   WARNING: VG name ver_secpool is used by VGs 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI and 9fhDlm-rhcK-21mm-S2PX-tn1H-b6sg-TBa7e9.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  Multiple VGs found with the same name: skipping ver_secpool
  Use VG uuid in place of the VG name.
try 2 start rc=1
-- try qvm-volume extend 2560MiB (2684354560B, multiple of 512) --
Error:   WARNING: VG name ver_secpool is used by VGs 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI and 9fhDlm-rhcK-21mm-S2PX-tn1H-b6sg-TBa7e9.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  Multiple VGs found with the same name: skipping ver_secpool
  Use VG uuid in place of the VG name.
extend rc=1
-- try qvm-create --
app: Error creating VM:   WARNING: VG name ver_secpool is used by VGs 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI and 9fhDlm-rhcK-21mm-S2PX-tn1H-b6sg-TBa7e9.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  Multiple VGs found with the same name: skipping ver_secpool
  Use VG uuid in place of the VG name.
create rc=1
-- try qvm-start after hints invalidated by create --
Error:   WARNING: VG name ver_secpool is used by VGs 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI and 9fhDlm-rhcK-21mm-S2PX-tn1H-b6sg-TBa7e9.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  Multiple VGs found with the same name: skipping ver_secpool
  Use VG uuid in place of the VG name.
start after create rc=1
-- stop colliding guest -> recovery check --
recovery start rc=0
RECOVERY_QREXEC_OK
```

</details>

<details><summary>Repair of the LVM pool in a separate run (log excerpt, path specific to the test disk)</summary>

```
-- the other qube writes a VG named ver_secpool onto its volatile volume
GUEST_WROTE_COLLIDING_VG
   start, attempt 1: rc=0
     Multiple VGs found with the same name: skipping ver_secpool
   start, attempt 2: rc=1
-- repair: put the real PV into a devices file
   $ sudo lvmdevices --adddev /dev/mapper/ver-sec3-luks
   rc=0; devices file: present
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-acf9767ef9d046cb8e431f74658fe100-ver-sec3-luks PVID=QJoY0Ns96Fg6B5uYLeRYxX635m60Vgln
   lvmdevices --check rc=0
   pvs --nohints:
     PV                        VG          VG UUID                               
     /dev/mapper/ver-sec3-luks ver_secpool tJGgeq-SWdL-6uDQ-0oeh-fwyd-6ese-K3WldT
   start after the repair, attempt 1: rc=0
   start after the repair, attempt 2: rc=0
   creating a qube in the second pool after the repair: rc=0
```

</details>

Models used: finding by unknown, verification by Claude Fable 5.2 and Gemini 4 Neon, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2, text by Claude Fable 5.2, Claude Opus 5.5 and GPT 6.3 Astra.

Written with AI assistance.
