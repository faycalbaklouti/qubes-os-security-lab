Title: Btrfs installs have no LVM devices file, so a qube can keep LVM from using one when a second LVM disk is added [sec:low or bug:mid, priority judge]

Repository: QubesOS/qubes-issues, "Bug report (Markdown template)" (or the minor template if the judge rates it :low), via GraphQL createIssue.

---

### Qubes OS release

Qubes OS 4.3.2 (fresh install from the official ISO, Btrfs selected in the installer)

### Brief summary

R4.3 relies on the LVM devices file to keep dom0's LVM away from disks that qubes write. The installer creates it only on LVM installs. On a Btrfs install every qube volume is a dom0 loop device, and when the user later adds an LVM disk as the secondary-storage guide describes, lvm creates the devices file only if it sees no volume group yet. A qube that has written an LVM header onto its own volume prevents that, and can then make qube start and creation in the secondary pool fail by naming its VG like the user's.

### Steps to reproduce

1. Install R4.3.2 with Btrfs. `ls /etc/lvm/devices/` is empty.
2. In a qube, as root: write an LVM PV with a VG onto `/dev/xvdc` (or `/dev/xvdb`). In dom0, `sudo pvs` now lists that qube's loop device.
3. Add a second disk as in the secondary-storage guide: `cryptsetup luksFormat`, `cryptsetup open`, `pvcreate`, `vgcreate u25data`, `lvcreate -T -n poolhd0`, `qvm-pool add u25lvm lvm_thin -o volume_group=u25data -o thin_pool=poolhd0`. `pvcreate` prints `Not creating system devices file due to existing VGs.`
4. Create a qube in the new pool and start it: works.
5. In a running qube on the Btrfs pool, write an LVM header with a VG named `u25data` onto its volatile volume. Start or create a qube in `u25lvm`.

### Expected behavior

dom0's LVM ignores disks that qubes control, as on an LVM install, and qubes in the secondary pool start.

### Actual behavior

`Multiple VGs found with the same name: skipping u25data`: qube start fails (rc 1), and `qvm-create` in the pool fails with the same error. It works again when the other qube stops.

### Additional information

The same steps with no qube VG visible during `pvcreate` give a devices file that lists only the new disk, and the colliding VG is then ignored. Creating an empty `/etc/lvm/devices/system.devices` before step 3 also works: `pvcreate` adds the new disk to it. Suggested fix: write an empty devices file at install time when no LVM PV is created, and add that step to the secondary-storage guide for existing Btrfs systems. Tested in a nested lab (KSM on the host); full record: <PROOF_URL>

<details><summary>Trace: step 3 to step 5</summary>

```
<A-07c-secondary-lvm-with-guest-vg.txt, relevant part, verbatim>
```
</details>

<details><summary>Trace: controls (no qube VG during setup; empty devices file)</summary>

```
<A-07d-controls.txt, verbatim>
```
</details>

Written with AI assistance.
