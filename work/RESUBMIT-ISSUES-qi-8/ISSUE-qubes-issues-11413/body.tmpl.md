### Qubes OS release

Qubes OS 4.3.2 installed with the Btrfs layout (lvm2 2.03.25-4.fc41)

### Brief summary

A compromised qube can stop dom0 from using an LVM pool that the user added to a Btrfs install. While that qube runs, qubes in the new pool don't start and can't be created or resized. A Btrfs install has no LVM devices file, so LVM in dom0 reads volumes that qubes control. [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt) describes this exposure for an LVM pool next to a non-LVM one. The qube writes a volume group named like the user's onto its own volume, so it has to know or guess that name. The default LVM install is not affected. Shown on a fresh 4.3.2 install in a KVM VM: only this denial of service. I didn't test the disk imitation that QSB-078 also mentions.

### Steps to reproduce

1. Install Qubes OS 4.3.2 with the Btrfs layout. `/etc/lvm/devices/system.devices` doesn't exist.
2. In a running qube, as root, write an LVM header that holds a volume group onto `/dev/xvdc`. I copied 2 MiB from a disk prepared with `pvcreate` and `vgcreate`.
3. In dom0, set up a second disk as in the [secondary storage guide](https://doc.qubes-os.org/en/latest/user/advanced-topics/secondary-storage.html#example-setup-of-second-drive), through `qvm-pool add`. `pvcreate` prints `Not creating system devices file due to existing VGs.`
4. Create a qube in the new pool, start it and shut it down.
5. In the qube from step 2, write a header whose volume group has the name used in step 3. Start the qube from step 4 twice. The first start can still work.

### Expected behavior

Qubes in the second pool keep starting, because LVM in dom0 ignores devices that qubes control. QubesOS/qubes-issues#9421 says of R4.3 that "LVM doesn't look at other devices at all".

### Actual behavior

The second start fails, and so do creating and resizing qubes in that pool, until the other qube stops:

```
Error:   WARNING: VG name ver_secpool is used by VGs 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI and 9fhDlm-rhcK-21mm-S2PX-tn1H-b6sg-TBa7e9.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  Multiple VGs found with the same name: skipping ver_secpool
  Use VG uuid in place of the VG name.
```

### Additional information

Workaround: run `sudo lvmdevices --adddev /dev/mapper/luks-<uuid>` right before or after `pvcreate`. The same command repairs a system that already has the pool (second fold).

Step 2 isn't needed when an attached disk already carries a volume group during step 3.

`qubes-dist-upgrade` leaves an empty devices file on upgraded systems that have no volume group (`lvmdevices --refresh --update` in stage 5). I think the installer could do the same on a Btrfs install. I tested that state, not an installer change. QubesOS/qubes-dist-upgrade#26 is about the related problem on upgraded systems.

Full record, with the control runs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/670b1371eb5669b50d7fdd4b291d1766f0369d12/proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/README.md

<details><summary>The failing run: start, resize and create fail, and start works again when the other qube stops (from u25vb-vb03b.txt; the qube in the new pool is shown as work)</summary>

```
{{FOLD_FAIL}}
```

</details>

<details><summary>Repair of a system that already has the pool, with lvmdevices --adddev (from u25vb-vb07.txt; the qube on the Btrfs pool is shown as untrusted)</summary>

```
{{FOLD_REPAIR}}
```

</details>

Models used: finding by unknown, verification by Claude Fable 5.2 and Gemini 4 Neon, review by {{REVIEWERS}}, text by Claude Fable 5.2.

Written with AI assistance.
