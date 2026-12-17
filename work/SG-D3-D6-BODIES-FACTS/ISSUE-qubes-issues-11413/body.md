### Qubes OS release

4.3.2

### Brief summary

A compromised qube on the default Btrfs pool controls its own volume data, including LVM metadata. dom0's LVM reads this metadata. The R4.3 LVM devices file is meant to prevent this (#9421). This is setup (a) of [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt).

This requires an uncommon setup: a Btrfs install with an LVM thin pool added later on a second disk. LVM must also see a volume group when `pvcreate` runs. The attacker must know or guess the user's volume group name. I showed denial of service on the added pool, not access to other qubes' data. While the compromised qube runs, qubes in that pool can't start, be created or be resized. They start again after it stops.

### Steps to reproduce

1. Install 4.3.2 with the Btrfs layout. In dom0, `ls /etc/lvm/devices/` shows no `system.devices`.
2. In a running qube, write LVM metadata (a volume group) onto its own volume `/dev/xvdc`. In dom0, `sudo pvs` now lists that qube's loop device.
3. Add a second disk as in the secondary-storage guide: a LUKS volume, an LVM thin pool on it, and a Qubes pool for it with `qvm-pool add`. At the `pvcreate` step, LVM prints `Not creating system devices file due to existing VGs.`
4. Create, start and shut down a qube in the new pool. All three succeed.
5. In the qube from step 2, rename its volume group to the name of the volume group from step 3.
6. Start the qube from step 4 and shut it down. The first start succeeds.
7. Start that qube again, then try to create a qube in that pool or resize one there.

### Expected behavior

dom0's LVM ignores disks that qubes control, as it does on an LVM install, and qubes in the second pool start.

### Actual behavior

From step 7 on, LVM reports `Multiple VGs found with the same name: skipping <vg>`, and starting, creating and resizing qubes in the second pool fail while the other qube runs.

### Additional information

- Cause: the installer fills `/etc/lvm/devices/system.devices` with the devices where LVM is used, so a Btrfs install gets no file. `pvcreate` creates the file only if it sees no volume group.
- Step 2 isn't needed if an attached disk already carries a volume group during step 3. If no volume group is visible, `pvcreate` creates the file with only the new PV.
- Workaround: run `sudo lvmdevices --adddev /dev/mapper/luks-<uuid>` right before or after `pvcreate`. It also works if the pool already exists.
- Proposed fix: QubesOS/qubes-anaconda-addon#31 creates an empty `/etc/lvm/devices/system.devices` at install time if missing. I haven't built or tested that PR. With an empty devices file made by `lvmdevices --refresh --update` before adding the second pool, the same steps had no effect.

<details><summary><strong>Testing and verification</strong></summary>

I tested a fresh Qubes OS 4.3.2 Btrfs install from the official ISO in a VM (lvm2 2.03.25-4.fc41). The second disk was a LUKS volume on a file-backed loop device.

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

Full logs: [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3c72b15bddb47c0dfc26864aa6304a19ea911875/proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/README.md).

</details>

Written with AI assistance: AI models found the problem, ran the steps and wrote this text, and no person re-ran them by hand.
