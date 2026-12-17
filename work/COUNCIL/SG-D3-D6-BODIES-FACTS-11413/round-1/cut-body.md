### Qubes OS release

4.3.2

### Brief summary

A compromised qube on the default Btrfs pool controls its own volume data, including LVM metadata. dom0's LVM reads this metadata. The R4.3 LVM devices file is meant to prevent this (#9421). This is setup (a) of [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt), an LVM pool together with a non-LVM pool.

This requires an uncommon setup: a Btrfs install with an LVM thin pool added later on a second disk, as in the secondary-storage guide. LVM also has to see some volume group when `pvcreate` runs, and the attacker has to know or guess the name of the user's volume group. I showed only denial of service on the added pool, not access to other qubes' data. Qubes in that pool can't start or be created or resized until the compromised qube stops.

### Steps to reproduce

1. Install 4.3.2 with the Btrfs layout. In dom0, `ls /etc/lvm/devices/` shows no `system.devices`.
2. In a running qube, write LVM metadata (a volume group) onto its own volume `/dev/xvdc`. This is legitimate use. In dom0, `sudo pvs` now lists that qube's loop device.
3. Add a second disk as in the secondary-storage guide:
   ```
   sudo cryptsetup luksFormat /dev/sdb
   sudo cryptsetup open /dev/sdb luks-<uuid>
   sudo pvcreate /dev/mapper/luks-<uuid>
   sudo vgcreate <vg> /dev/mapper/luks-<uuid>
   sudo lvcreate -T -n <pool> -l 90%FREE <vg>
   qvm-pool add <pool> lvm_thin -o volume_group=<vg>,thin_pool=<pool>
   ```
   `pvcreate` prints `Not creating system devices file due to existing VGs.`
4. Create a qube in the new pool, then start it and shut it down. This works:
   ```
   qvm-create -P <pool> -l red lvmq
   qvm-start lvmq
   qvm-shutdown --wait lvmq
   ```
5. In the qube from step 2, rename its volume group to `<vg>`. Then start `lvmq` twice, shutting it down in between, or create another qube in `<pool>`.

### Expected behavior

dom0's LVM ignores disks that qubes control, as it does on an LVM install, and qubes in the second pool start.

### Actual behavior

LVM reports `Multiple VGs found with the same name: skipping <vg>`, and qubes in the second pool can't be started, created or resized until the other qube stops.

### Additional information

- Cause: the installer fills `/etc/lvm/devices/system.devices` with the devices where LVM is used, so a Btrfs install gets no file. `pvcreate` creates the file only if it sees no volume group. 
- Step 2 isn't needed if an attached disk already carries a volume group during step 3. If no volume group is visible, `pvcreate` creates the file with only the new PV.
- Workaround: run `sudo lvmdevices --adddev /dev/mapper/luks-<uuid>` right before or after `pvcreate`. It also repairs a system that already has the pool.
- Proposed fix: QubesOS/qubes-anaconda-addon#31 creates an empty `/etc/lvm/devices/system.devices` at install time when the file is missing. I haven't built or tested that PR. With an empty devices file in place before adding the second pool, the same steps had no effect.
- Related: QubesOS/qubes-dist-upgrade#26 proposes a fix for upgrade stage 5 when it finds volume groups.

<details><summary><strong>Testing and verification</strong></summary>

I ran these steps in a virtual machine, on a fresh Qubes OS 4.3.2 install from the official ISO with the Btrfs layout (lvm2 2.03.25-4.fc41). 

```
  Physical volume "/dev/mapper/ver-sec2-luks" successfully created.
  Not creating system devices file due to existing VGs.
ls: cannot access '/etc/lvm/devices/system.devices': No such file or directory
baseline lvmq start OK
-- guest writes colliding ver_secpool VG --
-- try 2: qvm-start again --
  Multiple VGs found with the same name: skipping ver_secpool
ARM1_TRY2 start rc=1
ARM1 extend rc=1
ARM1 create rc=1
-- stop colliding guest -> recovery check --
ARM1 recovery start rc=0
```

Full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/670b1371eb5669b50d7fdd4b291d1766f0369d12/proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/README.md).

</details>

Written with AI assistance: AI models found the problem, ran the steps on a fresh Qubes OS 4.3.2 install and wrote this text; no person re-ran them by hand.
