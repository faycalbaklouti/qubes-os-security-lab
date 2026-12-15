Target: https://github.com/QubesOS/qubes-issues/issues/11413 (no comments, nothing quoted; checked 14 Dec 2026)
Current visible words: 616 and 4 folds. Proposed: see the count in GAP-REPORT.md.
What changes: the story of each case is cut to five steps and one verbatim line, and the repair and upgrade notes shrink to one sentence each. The tag changes from `sec` to `bug`, because only a denial of service was shown and EXP-RULES.md (qubes-devel steer) treats DoS-only findings as non-security. The priority judge should confirm the change before any edit. The four folds stay in the proof record and are linked once.

--- TITLE ---
No LVM devices file on Btrfs installs lets a qube block an LVM pool added later [bug:low]

--- BODY ---
### Qubes OS release

Qubes OS 4.3.2, fresh install from the official ISO with the Btrfs layout (lvm2 2.03.25-4.fc41).

### Brief summary

A Btrfs install has no LVM devices file, and adding an LVM thin pool later doesn't always create one. A qube on the Btrfs pool can then block the new pool by writing a volume group with the same name: while that qube runs, qubes in the new pool don't start and can't be created.

### Steps to reproduce

1. Install 4.3.2 with Btrfs. `/etc/lvm/devices/system.devices` doesn't exist.
2. In a running qube, as root, copy an LVM header with a volume group (made elsewhere with `pvcreate` and `vgcreate`) onto `/dev/xvdc`. `sudo pvs` in dom0 now lists that qube's loop device.
3. Add an LVM thin pool on a second disk as in the secondary-storage guide. `pvcreate` prints `Not creating system devices file due to existing VGs.`
4. Create a qube in the new pool, start it and shut it down.
5. In the qube from step 2, write a volume group named like the new pool's, then start the qube from step 4 again.

### Expected behavior

dom0's LVM ignores disks that qubes control, as on an LVM install (QubesOS/qubes-issues#9421), and the qube starts.

### Actual behavior

`Multiple VGs found with the same name: skipping <vg>`. Qubes in the second pool don't start until the other qube stops.

### Additional information

Only the blocked pool was shown. `sudo lvmdevices --adddev /dev/mapper/luks-<uuid>` next to `pvcreate` prevents it, and repairs an affected system. The installer could create an empty devices file, as qubes-dist-upgrade does (not tested). Record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/670b1371eb5669b50d7fdd4b291d1766f0369d12/proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/README.md

Written with AI assistance.
