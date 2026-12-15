Title: Btrfs installs have no LVM devices file, so a qube can block an LVM pool added later [sec:low]

Repository: QubesOS/qubes-issues, GraphQL `createIssue` with `issueTemplate: "Minor bug report (Markdown template)"` and the Bug type. No PR goes with it: the installer change is not built.

---

### Qubes OS release

Qubes OS 4.3.2, fresh install from the official ISO with the Btrfs layout

### Brief summary

R4.3 keeps dom0's LVM away from disks that qubes write with the LVM devices file (#9421). The installer fills that file with the devices where LVM is used, so a Btrfs install has none. When the user later adds an LVM thin pool on a second disk, `pvcreate` creates the file only if it sees no volume group at that moment. If it sees one, the system stays without the file, and a qube on the Btrfs pool can then block the new pool by writing a volume group with the same name onto its own volume.

### Steps to reproduce

1. Install 4.3.2 with Btrfs. `/etc/lvm/devices/` has no `system.devices`.
2. In a running qube, as root, write an LVM header with a volume group onto `/dev/xvdc`. I copied 2 MiB of a header made elsewhere with `pvcreate` and `vgcreate`. `sudo pvs` in dom0 now lists that qube's loop device.
3. Add a second disk as in the secondary-storage guide: `cryptsetup luksFormat`, `cryptsetup open`, `pvcreate`, `vgcreate`, `lvcreate -T`, `qvm-pool add … lvm_thin`. `pvcreate` prints `Not creating system devices file due to existing VGs.`
4. Create a qube in the new pool, start it and shut it down. That works.
5. In the qube from step 2, write a header with a volume group named like the one from step 3. Start the qube from step 4, shut it down and start it again, or create another qube in that pool.

### Expected behavior

dom0's LVM ignores disks that qubes control, as it does on an LVM install, and qubes in the second pool start.

### Actual behavior

`Multiple VGs found with the same name: skipping <vg>`. Qubes in the second pool don't start and can't be created or resized until the other qube stops.

### Additional information

Step 2 is not needed if some attached disk already carries a volume group during step 3: the file is not created then either, and step 5 has the same effect. If no volume group is visible, `pvcreate` creates the file with only the new PV.

`sudo lvmdevices --adddev /dev/mapper/luks-<uuid>` next to `pvcreate` prevents it, in either order, and the same command repairs a system that already has the pool.

`qubes-dist-upgrade` already covers this case for upgraded systems: without volume groups, stage 5 runs `lvmdevices --refresh --update`, which leaves an empty devices file. A fresh Btrfs install has no such step. Doing the same at install time would close the gap. I have not built or tested an installer change, only the resulting state.

This is setup (a) of QSB-078 on a fresh install. What is shown is the blocked pool. No access to other qubes' data was shown.

Tested in a nested lab on the 4.3.2 ISO state, lvm2 2.03.25-4.fc41. Full record: <PROOF_URL>

