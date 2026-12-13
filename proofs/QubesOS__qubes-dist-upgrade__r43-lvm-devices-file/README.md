# R4.2 to R4.3 upgrade: stage 5 adds a qube's disk to dom0's LVM devices file

Independent check of an audit finding and of its fix, run on 13 Dec 2026. Target: QubesOS/qubes-dist-upgrade `main` 2e5077735aab (release 4.2.5), the R4.2 to R4.3 script. Nothing here was posted upstream by this check.

## Result

R4.2 kept dom0's LVM away from disks that qubes write with a default `global_filter` in its own lvm2 package (QSB-078, 2022). R4.3 uses Fedora's lvm2 and the LVM devices file instead (QubesOS/qubes-issues#9421). A fresh install gets that file from the installer. An upgraded system gets it from stage 5 of `qubes-dist-upgrade`, which runs `vgimportdevices --all` while sys-net, sys-firewall and sys-usb are running.

With ephemeral volatile volumes (`ephemeral_volatile=True`, one of the two setups QSB-078 named), a running qube's volatile volume is a dm-crypt device in dom0 that the qube writes. In the test, sys-net had an LVM header on that volume during the upgrade. The official tool added the device to `/etc/lvm/devices/system.devices`, and the entry stayed. sys-net then wrote a volume group named `qubes_dom0`, and `qvm-start` and `qvm-create` failed for every qube on the default pool. With the patched tool the entry is never made and the same writes do nothing.

| Arm | Devices file after stage 5 | sys-net's later writes |
|---|---|---|
| 1. official packages (4.2.5-1) | LUKS PV and `CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt` | `qvm-start` and `qvm-create` fail on the default pool; start, create and resize fail on a second LVM pool |
| 2. patched package (4.2.5-1.1.u25ver) | LUKS PV only | no effect |
| 3. official package again on the system of arm 2, stage 5 only | both entries again | not run |
| 4. patched package again, stage 5 only, then a reboot | LUKS PV only | no effect |

A default install is not affected. A volatile volume that is not ephemeral is a plain thin LV. dom0's LVM does not scan it (`scan_lvs=0`), and the official stage 5 code did not import it when a qube wrote the same header onto it (`u25vu-a1-vu13.txt`).

Evidence tier: live runs in a nested Qubes lab (KVM, KSM on at the host). Arms 1 and 2 are whole upgrades from the same R4.2.4 disk image with the real tool. Arms 3 and 4 rerun only `--finalize` on the system of arm 2.

## Setup

- R4.2.4 from the official ISO (sha256 `f596adc4c40f2670321de0c41e65a4b94193ca77959149c62bcc2579425fac8e`, signature checked, `00-iso-dl-verify.txt`), default LVM thin layout, sys-net, disposable sys-firewall and sys-usb, template fedora-41-xfce. Install parameters: `20-u25vu-install-start.txt`.
- `qvm-pool set vm-pool -o ephemeral_volatile=True` (`u25vu-vu01.txt`).
- sys-net's `/rw/config/rc.local` writes a prepared 2 MiB LVM header (volume group `ver_guestvg`) onto its own `/dev/xvdc` at every boot. This stands in for a compromised sys-net. The script is printed in `u25vu-a1-vu12-facts.txt`.
- The prepared image was copied, and each copy was upgraded: arm 1 with the official signed `qubes-dist-upgrade-4.2.5-1` packages (fc37 for stages 2-3, then the fc41 build that stage 3 installs), arm 2 with a package built from the same tag plus the patch (sha256 `78e9b6789b7f0cb156715dfd01c8aba457a0a1ed3a3d71dab17398a4a9550b42`, `06-mkpatch-build.txt`, script diff in `07-extract-stage5.txt`). Stage 1 was not run in either arm. Arm 2 ran stages 2-3 with `--keep-running sys-net`, so sys-net was up during the new stage 3 step; arm 1 used no extra option.
- Versions after the upgrade: Qubes release 4.3.2, Xen 4.19.6, `lvm2-2.03.25-4.fc41`, `qubes-core-dom0-4.3.53-1.fc41` (`*-vu12-facts.txt`). These are the versions in the `current` repository on the test day. `current-testing` had `qubes-core-dom0-4.3.55` and `qubes-utils-4.3.20`; neither `current-testing` nor `security-testing` had a newer `qubes-dist-upgrade`, for R4.3 or R4.2 (`09-repo-versions.txt`). lvm2 comes from Fedora 41.

## The official tool, step by step (arm 1)

| Point | Devices file | What dom0's LVM sees | Log |
|---|---|---|---|
| R4.2.4 before the upgrade | not used by lvm2 2.03.09 | LUKS PV only; sys-net's PV shows up only with the default filter overridden | `u25vu-r42-control.txt` |
| after stage 3, before the reboot | none | LUKS PV and sys-net's volume | `u25vu-a1-post-s3.txt` |
| first R4.3 boot, before stage 5 | none | the same; the `lvs` command that qubesd runs returns sys-net's LV | `u25vu-a1-s456-reduced.txt` |
| stage 5 | `Added 2 devices to devices file.` | the same | `u25vu-a1-s456-reduced.txt` |
| after more reboots | unchanged, `lvmdevices --check` clean | `pvs` lists sys-net's volume | `u25vu-a1-post-reboot.txt` |

```
---> (STAGE 5) Creating LVM devices cache
  Added 2 devices to devices file.
[...]
IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=wQdMHD53hSiCxZsva3SwXjwJ8xhEzPwh
```

The entry names the device, not its content. When sys-net wrote a different header, lvm printed `Device … has PVID … (devices file …)`, kept using the device, and later recorded the new PVID (`u25vu-a1-post-reboot.txt`).

## What sys-net can do afterwards (arm 1)

Two runs after fresh boots. Nothing in them changes LVM's state by hand; they only create and start qubes, restart sys-net, and let sys-net write to its own volume.

`u25vu-a1-vu08.txt`: after this boot, LVM's hints file listed only the LUKS PV, and a volume group named `qubes_dom0` on sys-net's volume had no effect. sys-firewall and sys-net were then shut down and started again. After that the hints file listed sys-net's volume and qubesd's `lvs` returned its LV. sys-net wrote the colliding volume group again:

```
=== N4: after that restart, sys-net writes the VG named qubes_dom0 again ===
SYSNET_WROTE_VG_NAMED_qubes_dom0
     Multiple VGs found with the same name: skipping qubes_dom0
   after the restart, first attempt: start of an existing qube rc=0, creating a qube rc=1
[...]
   after the restart, second attempt: start of an existing qube rc=1, creating a qube rc=1
```

Both worked again once sys-net put its first header back.

`u25vu-a1-vu09.txt`: after another boot, the hints file listed sys-net's volume from the start. A second LVM disk was set up as the secondary-storage guide describes. With a volume group named `qubes_dom0` on sys-net's volume, creating a qube on the default pool failed at once and starting one failed from the second attempt. With one named like the second pool's group, start, create and resize failed on that pool while the default pool worked.

Whether dom0's LVM reads sys-net's volume right after a boot depended on timing. LVM writes its hints file with the first command after boot, and in this lab sys-net's script runs about 27 seconds after sys-net starts. The volume was in the hints from the start in one of three boots. An attacker that writes earlier in sys-net's boot was not tried.

Not shown: any read or change of another qube's data, or code execution in dom0. QSB-078 lists imitation of other qubes' disks as possible when the attacker knows dom0's volume group UUID; that was not tested.

## The patch

`qubes-dist-upgrade-0001-r4.3-lvm-devices-file.patch`, one file, 23 lines added and 5 removed, on `main` 2e5077735aab. A new function `import_lvm_devices` runs the same two commands with the default `global_filter` of the R4.2 lvm2 package, so only devices that R4.2's LVM could use are imported. The string is byte for byte what `lvmconfig --typeconfig full devices/global_filter` prints on R4.2.4 (`u25vu-r42-control.txt`). If `lvm.conf` sets its own `global_filter`, that one stays in effect. Stage 5 calls the function, and stage 3 calls it once after the dom0 distro-sync, so the first R4.3 boot already has the file. The stage 3 part needs the fixed package in the R4.2 repository as well, because stages 1-3 run from the package installed on R4.2.

It differs from the audit's first version in three places. The test for a user filter is `lvmconfig --typeconfig current devices/global_filter` instead of a string compare. The `vgs` check passes `--devicesfile ""`, which also removes a warning the first version printed in stage 5. A failed stage 3 import only prints a warning, since stage 5 runs it again.

`bash -n` passes and shellcheck reports the same three warnings as before the change (`06-mkpatch-build.txt`).

## With the patch (arms 2 and 4)

| Point | Devices file | Log |
|---|---|---|
| end of stage 3 | `---> (STAGE 3) Creating LVM devices cache`, `Added 1 devices to devices file.`, LUKS PV only | `u25vu-a2-post-s3.txt` |
| first R4.3 boot, before stage 5 | LUKS PV only; qubesd's `lvs` returns nothing outside `qubes_dom0` | `u25vu-a2-s456-reduced.txt` |
| stage 5 | `Added 1 devices to devices file.`, LUKS PV only | `u25vu-a2-s456-reduced.txt` |
| after a reboot | LUKS PV only; `pvs --devicesfile ''` shows the header is still on sys-net's volume | `u25vu-a2-post-reboot.txt` |
| arm 3: official package again, `--finalize` | `Added 2 devices to devices file.`, sys-net's volume is back | `u25vu-a2-post-reboot.txt`, part 5 |
| arm 4: patched package again, `--finalize` | `Added 1 devices to devices file.`, LUKS PV only | `u25vu-a2-vu10.txt` |

After arm 4 and a reboot, the run that broke arm 1 was repeated (`u25vu-a2-vu09.txt`): a second LVM disk as in the guide, then volume groups named `qubes_dom0` and like the second pool's group on sys-net's volume. Every start, create and resize returned 0.

## Must keep working, with the patch

All on the system of arm 4 after a reboot, `u25vu-a2-vu11.txt`, every status is the command's own:

- create, start, run a command in, and shut down a qube on the default pool
- grow its private volume to 3 GiB and see the new size inside
- clone it and remove the clone
- back it up and verify the backup (`qvm-backup-restore --verify-only`)
- run a command in a new disposable
- remove the qube; `lvmdevices --check` clean; no LVM line in qubesd's journal

From `u25vu-a2-vu09.txt` and part 4 of `u25vu-a2-post-reboot.txt`:

- a second LVM disk added after the upgrade as the guide describes: `pvcreate` adds it to the devices file and its pool works
- a second LUKS LVM disk present during the import is imported by the patched code (2 entries; the official code makes 3, with sys-net's volume)
- with a user-set `global_filter` in `lvm.conf`, only what that filter allows is imported
- with a volume group named `qubes_dom0` on sys-net's volume during the import, the patched code imports 2 entries and the official code 3

The last three ran the import code of both packages by hand (`scripts/stage5-stock.sh`, `scripts/stage5-patched.sh`, cut from the packages), not a whole upgrade.

## Systems that were already upgraded

Check, and removal of an entry (`u25vu-a1-vu14.txt`, `u25vu-a1-vu09.txt` from "W1", `u25vb-vb09.txt` part 3):

```
$ sudo grep -E "@crypt|IDTYPE=loop_file" /etc/lvm/devices/system.devices
IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=wQdMHD53hSiCxZsva3SwXjwJ8xhEzPwh
$ sudo lvmdevices --deldev /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt
```

No output from the first command means no qube volume is listed. The removal worked with sys-net running and with it shut down. Afterwards the colliding volume groups had no effect, and the entry did not come back when sys-net restarted and wrote its header again. Rerunning stage 5 with the patched tool does not remove an entry an earlier run made; in arm 4 the file was deleted first.

## File-backed pools

`u25vb-vb06-stage5-btrfs.txt`: on a fresh R4.3.2 install on Btrfs, the stage 5 code of both packages was run by hand while a qube had an LVM header on its volatile volume. The official code added `IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/…/volatile-dirty.img`, and the entry still matched after the qube restarted. The patched code left an empty devices file. This is the code path only; an upgrade of an R4.2 Btrfs install was not run.

## Not covered

- Stage 1, UEFI, real hardware, Whonix.
- An R4.2 install on Btrfs or with a file pool, upgraded for real.
- A user-set `global_filter` through a whole upgrade.
- In both arms dom0 still booted the R4.2 kernel 6.6.77 after the upgrade. The `kernel-6.18.64` package was downloaded in stage 3 but is not installed, while `kernel-modules`, `kernel-devel` and `kernel-qubes-vm` 6.18.64 are (`*-vu12-facts.txt`). Stage 3 also logged mirror timeouts. This was not looked into. The results above depend on the lvm2 userspace, which is the R4.3 one in both arms.

## Notes on the raw logs

- `u25vu-a1-post-reboot.txt` parts 2 and 3 and `u25vu-a2-post-reboot.txt` part 3 delete LVM's hints file by hand before their checks. The two runs described above do not; use those to judge what happens without help. In part 2, "Case B" also tried to build a header inside sys-net, where `pvcreate` is not installed.
- `u25vu-a2-post-reboot.txt` part 2: the backup step looked for the wrong file name and printed the status of `tail`. Ignore its two "backup" lines; `u25vu-a2-vu11.txt` has the valid run.
- `*-s456-full.txt` is the tool's whole output for stages 4 to 6. `*-s23-filtered.txt` is its output for stages 2 and 3 without dnf's download and transaction progress lines, which were about 2 MB per arm; nothing else was dropped. `*-reduced.txt` and `*-post-s3.txt` keep the stage markers and the state captured before and after.

## Files

- Patch: `qubes-dist-upgrade-0001-r4.3-lvm-devices-file.patch`
- Arm 1: `u25vu-a1-post-s3.txt`, `u25vu-a1-s23-filtered.txt`, `u25vu-a1-s456-reduced.txt`, `u25vu-a1-s456-full.txt`, `u25vu-a1-post-reboot.txt`, `u25vu-a1-vu08.txt`, `u25vu-a1-vu09.txt`, `u25vu-a1-vu13.txt`, `u25vu-a1-vu14.txt`, `u25vu-a1-vu12-facts.txt`
- Arms 2 to 4: `u25vu-a2-post-s3.txt`, `u25vu-a2-s23-filtered.txt`, `u25vu-a2-s456-reduced.txt`, `u25vu-a2-s456-full.txt`, `u25vu-a2-post-reboot.txt`, `u25vu-a2-vu10.txt`, `u25vu-a2-vu11.txt`, `u25vu-a2-vu09.txt`, `u25vu-a2-vu12-facts.txt`
- R4.2 state: `u25vu-vu01.txt`, `u25vu-r42-control.txt`
- Btrfs: `u25vb-vb06-stage5-btrfs.txt`, `u25vb-vb09.txt`
- Build and versions: `00-iso-dl-verify.txt`, `20-u25vu-install-start.txt`, `06-mkpatch-build.txt`, `07-extract-stage5.txt`, `09-repo-versions.txt`
- Scripts: `scripts/`
- `traces.md`: the main runs, ready to paste under a PR description
