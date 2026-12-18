# R4.2 to R4.3 upgrade: stage 5 adds a qube's disk to dom0's LVM devices file

Stage 5 of the official upgrade tool added sys-net's volatile volume to dom0's LVM devices file on a system upgraded from R4.2 with ephemeral volatile volumes, and the entry stayed. A volume group that sys-net later wrote there made starting and creating qubes fail on the default pool. With the patch the entry was never made. The finding and its fix were checked independently on 13 Dec 2026. Target: QubesOS/qubes-dist-upgrade `main` 2e5077735aab (release 4.2.5), the R4.2 to R4.3 script. Logs appear in each section and under [Files](#files).

The patch went upstream as [QubesOS/qubes-dist-upgrade#26](https://github.com/QubesOS/qubes-dist-upgrade/pull/26), opened on 14 December 2026 with the patch tested here. A revision on 16 December changed its head to `8e94a438`, and the revision has its own record: [QubesOS__qubes-dist-upgrade__26](../QubesOS__qubes-dist-upgrade__26/README.md). The pull request was open on 18 December 2026. A related problem of Btrfs installs is [QubesOS/qubes-issues#11413](https://github.com/QubesOS/qubes-issues/issues/11413).

## On what grounds this is a security item

The attacker is a compromised sys-net that runs during stage 5 of the upgrade. It controls the content of its own volatile volume. The boundary is the one QSB-078 drew: R4.2 keeps dom0's LVM away from disks that qubes write. After the official stage 5, the devices file lists the volume of sys-net, so dom0's LVM reads the metadata that sys-net writes there. The precondition is an in-place upgrade from R4.2 with ephemeral volatile volumes, one of the two setups QSB-078 named, so a default install is not affected. What was shown: the entry stayed after reboots, and a volume group that sys-net wrote blocked starting and creating qubes on the default pool. Reading or changing another qube's data, and code execution in dom0, were not shown.

## Result

R4.2 kept dom0's LVM away from disks that qubes write with a default `global_filter` in its own lvm2 package (QSB-078, 2022). R4.3 uses Fedora's lvm2 and the LVM devices file instead (QubesOS/qubes-issues#9421). A fresh install gets that file from the installer. An upgraded system gets it from stage 5 of `qubes-dist-upgrade`, which runs `vgimportdevices --all` while sys-net, sys-firewall and sys-usb are running.

With ephemeral volatile volumes (`ephemeral_volatile=True`, one of the two setups QSB-078 named), a running qube's volatile volume is a dm-crypt device in dom0 that the qube writes. In the test, sys-net had an LVM header on that volume during the upgrade. The official tool added the device to `/etc/lvm/devices/system.devices`, and the entry stayed. When dom0's LVM rescanned its devices, a `qubes_dom0` volume group written by sys-net blocked starting and creating qubes on the default pool. The error names the volume group, not one qube. With the patched tool the entry is never made and the same writes do nothing.

| Arm | Devices file after stage 5 | sys-net's later writes |
|---|---|---|
| 1. official packages (4.2.5-1) | LUKS PV and `CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt` | `qvm-start` and `qvm-create` fail on the default pool; start, create and resize fail on a second LVM pool |
| 2. patched package | LUKS PV only | no effect |
| 3. official package again on the system of arm 2, stage 5 only | both entries again | not run |
| 4. patched package again, stage 5 only, then a reboot | LUKS PV only | no effect |

Arm 2 used the patched package 4.2.5-1.1.u25ver. A default install is not affected. A volatile volume that is not ephemeral is a plain thin LV. dom0's LVM does not scan it (`scan_lvs=0`), and the official stage 5 code did not import it when a qube wrote the same header onto it (`u25vu-a1-vu13.txt`).

Evidence tier: live runs on Qubes OS running nested under KVM, with KSM on at the host (`15-host-ksm.txt`). Arms 1 and 2 are upgrades of the same R4.2.4 disk image with the real tool, stages 2 to 6. Arms 3 and 4 rerun only `--finalize` on the system of arm 2.

## Setup

- R4.2.4 from the official ISO (sha256 `f596adc4c40f2670321de0c41e65a4b94193ca77959149c62bcc2579425fac8e`, signature checked, `00-iso-dl-verify.txt`), default LVM thin layout, sys-net, disposable sys-firewall and sys-usb, template fedora-41-xfce. Install parameters: `20-u25vu-install-start.txt`.
- `qvm-pool set vm-pool -o ephemeral_volatile=True` (`u25vu-vu01.txt`).
- sys-net's `/rw/config/rc.local` writes a prepared 2 MiB LVM header (volume group `ver_guestvg`) onto its own `/dev/xvdc` at every boot. This stands in for a compromised sys-net. The script is printed in `u25vu-a1-vu12-facts.txt`.
- The prepared image was copied, and each copy was upgraded. Arm 1 used the official signed `qubes-dist-upgrade-4.2.5-1` packages (fc37 for stages 2-3, then the fc41 build that stage 3 installs). Arm 2 used a package built from the same tag plus the patch (sha256 `78e9b6789b7f0cb156715dfd01c8aba457a0a1ed3a3d71dab17398a4a9550b42`, `06-mkpatch-build.txt`, script diff in `07-extract-stage5.txt`). Stage 1 was not run in either arm. Arm 2 ran stages 2-3 with `--keep-running sys-net`, so sys-net was up during the new stage 3 step. Arm 1 used no extra option.
- Versions after the upgrade: Qubes release 4.3.2, Xen 4.19.6, `lvm2-2.03.25-4.fc41`, `qubes-core-dom0-4.3.53-1.fc41` (`*-vu12-facts.txt`). `qubes-core-dom0-4.3.53-1` is what the `current` repository had on the test day. `current-testing` had `qubes-core-dom0-4.3.55` and `qubes-utils-4.3.20`. Neither `current-testing` nor `security-testing` had a newer `qubes-dist-upgrade`, for R4.3 or R4.2 (`09-repo-versions.txt`). lvm2 comes from Fedora 41.

## The official tool, step by step (arm 1)

| Point | Devices file | What dom0's LVM sees |
|---|---|---|
| R4.2.4 before the upgrade | not used by lvm2 2.03.09 | LUKS PV only; sys-net's PV shows up only with the default filter overridden |
| after stage 3, before the reboot | none | LUKS PV and sys-net's volume |
| first R4.3 boot, before stage 5 | none | the same; the `lvs` command that qubesd runs returns sys-net's LV |
| stage 5 | `Added 2 devices to devices file.` | the same |
| after more reboots | unchanged, `lvmdevices --check` clean | `pvs` lists sys-net's volume |

The logs, in order: `u25vu-r42-control.txt`, `u25vu-a1-post-s3.txt`, `u25vu-a1-s456-reduced.txt` (the first R4.3 boot and stage 5) and `u25vu-a1-post-reboot.txt`.

```text
---> (STAGE 5) Creating LVM devices cache
  Added 2 devices to devices file.
[...]
IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=wQdMHD53hSiCxZsva3SwXjwJ8xhEzPwh
```

The entry names the device, not its content. When sys-net wrote a different header, lvm printed `Device … has PVID … (devices file …)`, kept using the device, and later recorded the new PVID (`u25vu-a1-post-reboot.txt`).

## What sys-net can do afterwards (arm 1)

Two runs after fresh boots. Up to the removal test at the end of the second one, nothing in them touches LVM's hints file or the devices file by hand. They only do what a user does (create and start qubes, restart sys-net, add a second LVM disk as the secondary-storage guide describes) and let sys-net write to its own volume.

`u25vu-a1-vu08.txt`: after this boot, LVM's hints file listed only the LUKS PV, and a volume group named `qubes_dom0` on sys-net's volume had no effect. sys-firewall and sys-net were then shut down and started again. After that the hints file listed sys-net's volume and qubesd's `lvs` returned its LV. sys-net wrote the colliding volume group again:

```text
=== N4: after that restart, sys-net writes the VG named qubes_dom0 again ===
SYSNET_WROTE_VG_NAMED_qubes_dom0
     Multiple VGs found with the same name: skipping qubes_dom0
   after the restart, first attempt: start of an existing qube rc=0, creating a qube rc=1
[...]
   after the restart, second attempt: start of an existing qube rc=1, creating a qube rc=1
```

Both worked again once sys-net put its first header back.

`u25vu-a1-vu09.txt`: after another boot, the hints file listed sys-net's volume from the start. A second LVM disk was set up as the secondary-storage guide describes. With a volume group named `qubes_dom0` on sys-net's volume, creating a qube on the default pool failed at once and starting one failed from the second attempt. With one named like the second pool's group, start, create and resize failed on that pool while the default pool worked.

Whether dom0's LVM reads sys-net's volume right after a boot depended on timing. LVM keeps the PVs it found at its last full scan in a hints file and does not look at other devices again until something invalidates that file, for example a restart of sys-net. In this lab sys-net's script writes about 27 seconds into sys-net's boot. The volume was in the hints from the start in one of three boots. An attacker that writes earlier in sys-net's boot was not tried.

Not shown: any read or change of another qube's data, or code execution in dom0. QSB-078 lists imitation of other qubes' disks as possible when the attacker knows dom0's volume group UUID. That was not tested.

## The patch

`qubes-dist-upgrade-0001-r4.3-lvm-devices-file.patch`, one file, 23 lines added and 5 removed, on `main` 2e5077735aab. A new function `import_lvm_devices` runs the same two commands with the default `global_filter` of the R4.2 lvm2 package, so only devices that R4.2's LVM could use are imported. The string is byte for byte what `lvmconfig --typeconfig full devices/global_filter` prints on R4.2.4 (`u25vu-r42-control.txt`). If `lvm.conf` sets its own `global_filter`, that one stays in effect. Stage 5 calls the function, and stage 3 calls it once after the dom0 distro-sync, so the first R4.3 boot already has the file. The stage 3 part needs the fixed package in the R4.2 repository as well, because stages 1-3 run from the package installed on R4.2.

It differs from the audit's first version in three places. The test for a user filter is `lvmconfig --typeconfig current devices/global_filter` instead of a string compare. The `vgs` check passes `--devicesfile ""`, which also removes a warning the first version printed in stage 5. A failed stage 3 import only prints a warning, since stage 5 runs it again.

`bash -n` passes, and the script in the tested package is the script of `main` plus this patch, apart from the `#!` line that the RPM build rewrites (`14-patch-checks.txt`). shellcheck reports the same three warnings as before the change (`06-mkpatch-build.txt`).

## With the patch (arms 2 and 4)

| Point | Devices file |
|---|---|
| end of stage 3 | `---> (STAGE 3) Creating LVM devices cache`, `Added 1 devices to devices file.`, LUKS PV only |
| first R4.3 boot, before stage 5 | LUKS PV only; qubesd's `lvs` returns nothing outside `qubes_dom0` |
| stage 5 | `Added 1 devices to devices file.`, LUKS PV only |
| after a reboot | LUKS PV only; `pvs --devicesfile ''` shows the header is still on sys-net's volume |
| arm 3: official package again, `--finalize` | `Added 2 devices to devices file.`, sys-net's volume is back |
| arm 4: patched package again, `--finalize` | `Added 1 devices to devices file.`, LUKS PV only |

The logs, in order: `u25vu-a2-post-s3.txt`, `u25vu-a2-s456-reduced.txt` (the first R4.3 boot and stage 5), `u25vu-a2-post-reboot.txt` (the reboot, and arm 3 in part 5) and `u25vu-a2-vu10.txt` (arm 4).

After arm 4 and a reboot, the run that broke arm 1 was repeated (`u25vu-a2-vu09.txt`). It added a second LVM disk as in the guide, then wrote volume groups named `qubes_dom0` and like the group of the second pool on the volume of sys-net. Every start, create and resize returned 0.

## Must keep working, with the patch

All on the system of arm 4 after a reboot, `u25vu-a2-vu11.txt`, every status is the command's own:

- create, start, run a command in, and shut down a qube on the default pool
- grow its private volume to 3 GiB and see the new size inside
- clone it and remove the clone
- back it up and verify the backup (`qvm-backup-restore --verify-only`)
- run a command in a new disposable
- remove the qube, with `lvmdevices --check` clean and no LVM line in qubesd's journal

From `u25vu-a2-vu09.txt` and part 4 of `u25vu-a2-post-reboot.txt`:

- a second LVM disk added after the upgrade as the guide describes: `pvcreate` adds it to the devices file and its pool works
- a second LUKS LVM disk present during the import is imported by the patched code (2 entries, where the official code makes 3, with sys-net's volume)
- with a user-set `global_filter` in `lvm.conf`, only what that filter allows is imported
- with a volume group named `qubes_dom0` on sys-net's volume during the import, the patched code imports 2 entries and the official code 3

The last three ran the import code of both packages by hand (`scripts/stage5-stock.sh`, `scripts/stage5-patched.sh`, cut from the packages), not a whole upgrade.

## Systems that were already upgraded

Check, and removal of an entry (`u25vu-a1-vu14.txt`, `u25vu-a1-vu09.txt` from "W1", `u25vb-vb09.txt` part 3):

```text
$ sudo grep -E "@crypt|IDTYPE=loop_file" /etc/lvm/devices/system.devices
IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=wQdMHD53hSiCxZsva3SwXjwJ8xhEzPwh
$ sudo lvmdevices --deldev /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt
```

No output from the first command means that no ephemeral volatile volume and no loop-backed volume is listed. The removal worked with sys-net running and with it shut down. Afterwards the colliding volume groups had no effect, and the entry did not come back when sys-net restarted and wrote its header again. Not tested: whether a rerun of stage 5 with the patched tool drops an entry that an earlier run made. `vgimportdevices` adds entries, so it is not expected to. In arm 4 the file was deleted first.

## File-backed pools

`u25vb-vb06-stage5-btrfs.txt`: on a fresh R4.3.2 install on Btrfs, the stage 5 code of both packages was run by hand while a qube had an LVM header on its volatile volume. The official code added `IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/…/volatile-dirty.img`, and the entry still matched after the qube restarted. The patched code left an empty devices file. This is the code path only. An upgrade of an R4.2 Btrfs install was not run.

## Not covered

- Stage 1, UEFI, real hardware, Whonix.
- Whether sys-net can still be shut down or killed while its colliding volume group is visible. In every run sys-net removed the collision itself.
- An R4.2 install on Btrfs or with a file pool, upgraded for real.
- A user-set `global_filter` through a whole upgrade.
- In both arms dom0 still booted the R4.2 kernel 6.6.77 after the upgrade. The `kernel-6.18.64` package is in stage 3's download list but is not installed afterwards, while `kernel-modules`, `kernel-devel` and `kernel-qubes-vm` 6.18.64 are (`*-vu12-facts.txt`). Stage 3 also logged mirror timeouts (`*-s23-filtered.txt`). This was not looked into. The results above depend on the lvm2 userspace, which is the R4.3 one in both arms.

## Notes on the raw logs

- `u25vu-a1-post-reboot.txt` parts 2 and 3 and `u25vu-a2-post-reboot.txt` part 3 delete LVM's hints file by hand before their checks. The two runs described above do not, so use those to judge what happens without help. In part 2, "Case B" also tried to build a header inside sys-net, where `pvcreate` is not installed.
- `u25vu-a2-post-reboot.txt` part 2: the backup step looked for the wrong file name and printed the status of `tail`. Ignore its two "backup" lines. `u25vu-a2-vu11.txt` has the valid run.
- `*-s456-full.txt` is the tool's whole output for stages 4 to 6. `*-s23-filtered.txt` is its output for stages 2 and 3 with terminal control codes and dnf's download and transaction progress lines removed. The first line of each file gives the counts. `*-reduced.txt` and `*-post-s3.txt` keep the stage markers and the state captured before and after.

## Files

- Patch: `qubes-dist-upgrade-0001-r4.3-lvm-devices-file.patch`
- Arm 1: `u25vu-a1-post-s3.txt`, `u25vu-a1-s23-filtered.txt`, `u25vu-a1-s456-reduced.txt`, `u25vu-a1-s456-full.txt`, `u25vu-a1-post-reboot.txt`, `u25vu-a1-vu08.txt`, `u25vu-a1-vu09.txt`, `u25vu-a1-vu13.txt`, `u25vu-a1-vu14.txt`, `u25vu-a1-vu12-facts.txt`
- Arms 2 to 4: `u25vu-a2-post-s3.txt`, `u25vu-a2-s23-filtered.txt`, `u25vu-a2-s456-reduced.txt`, `u25vu-a2-s456-full.txt`, `u25vu-a2-post-reboot.txt`, `u25vu-a2-vu10.txt`, `u25vu-a2-vu11.txt`, `u25vu-a2-vu09.txt`, `u25vu-a2-vu12-facts.txt`
- R4.2 state: `u25vu-vu01.txt`, `u25vu-r42-control.txt`
- Btrfs: `u25vb-vb06-stage5-btrfs.txt`, `u25vb-vb09.txt`
- Build and versions: `00-iso-dl-verify.txt`, `20-u25vu-install-start.txt`, `06-mkpatch-build.txt`, `07-extract-stage5.txt`, `14-patch-checks.txt`, `09-repo-versions.txt`, `15-host-ksm.txt`
- Scripts: `scripts/`
- `traces.md`: the main runs, ready to paste under a PR description

Models used: tests by Claude Fable 5.2 and Gemini 4 Neon, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
