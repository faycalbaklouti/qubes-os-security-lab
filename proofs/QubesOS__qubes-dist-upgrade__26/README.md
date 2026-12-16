# R4.2 to R4.3 upgrade: stage 5 imports LVM devices with the R4.2 default filter

During an in-place upgrade from R4.2, a compromised qube that runs in stage 5 can get one of its own volumes added to the LVM devices file in dom0. The qube controls what is on that volume, and LVM in dom0 then reads the metadata on it at every scan and after every reboot. Only the two storage setups that [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt) names are affected, and a default install is not. This was shown in a real upgrade of R4.2.4. The official tool lists the volumes of two qubes, and a volume group that one of them then writes makes starting and creating qubes fail. With the change, stage 5 lists the LUKS PV of dom0 only, and the same write has no effect.

This is the end-to-end record for the revision of [QubesOS/qubes-dist-upgrade#26](https://github.com/QubesOS/qubes-dist-upgrade/pull/26), run on 14 Dec 2026. The change is one commit on `main` 2e50777 (release 4.2.5). The commit adds 19 lines and removes 2 in the R4.3 upgrade script ([patch](patch/0001-Import-LVM-devices-with-the-R4.2-default-filter.patch)).

## Result

The test system has both setups. sys-net has an ephemeral volatile volume. The qube `work` is on a file-backed pool next to the LVM pool. Each of them keeps a volume group on its volatile volume.

| Run, each from the same R4.2.4 disk after stage 3 | Devices file after stage 5 | After a reboot, `lvs` in dom0 also lists | sys-net then writes a volume group named `qubes_dom0` |
|---|---|---|---|
| official qubes-dist-upgrade 4.2.5-1 | LUKS PV, volatile volume of sys-net, volatile volume of `work` | `qube_netvg` and `qube_workvg` | starting and creating a qube fail, three of three attempts |
| with the change | LUKS PV only | nothing else | no effect, three of three attempts |
| official stage 5 again on the second system | all three again | not run | not run |
| the change again | LUKS PV only | not run | not run |

The last two rows run only `--finalize`, with the devices file removed first. LVM's import adds entries and never removes one.

On R4.2.4 installed on Btrfs, where dom0 has no LVM, the official stage 5 adds the volatile volumes of sys-net and `work` as well. After a reboot `pvs` in dom0 lists both qubes' volume groups. With the change the devices file has no entry, and `pvs` lists nothing ([official](logs/btrfs-official-after-reboot.txt), [with the change](logs/btrfs-patched-after-reboot.txt)). QSB-078 does not list that setup among the affected ones, because it has no LVM pool.

Not shown: a qube imitating the disks of other qubes, and code execution in dom0. QSB-078 says the first needs the UUID of dom0's volume group, which this misconfiguration does not reveal. It calls the second hypothetical.

## What the official tool does

`vgimportdevices --all` adds the PVs of every volume group that dom0 can see. On R4.2 the default filter of the lvm2 package hid the two kinds of volume (the QSB-078 fix). R4.3 uses lvm2 from Fedora, which has no such default and relies on the devices file. An upgraded system has no devices file until stage 5 creates it. At that point sys-net, sys-firewall and sys-usb are up, and so is any qube given with `--keep-running`.

Between stage 4 and stage 5 ([official run, stages 4 to 6](logs/official-stages-4-6.txt)):

```
## pvs as dom0 uses LVM now
  PV                                                    VG          PV UUID
  /dev/loop6                                            qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
  /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0  T4yurG-AZE7-V79r-yBE9-Nr2B-w9Zi-CH2kHJ
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
```

Stage 5, and the file it leaves:

```
---> (STAGE 5) Creating LVM devices cache
  Added 3 devices to devices file.
[...]
IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 DEVNAME=/dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img DEVNAME=/dev/loop6 PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
```

After a reboot the three entries are still there. The `lvs` command that qubesd runs returns the logical volumes of both qubes ([official run, after a reboot](logs/official-after-reboot.txt)). sys-net then replaces its volume group with one named `qubes_dom0` ([official run, colliding name](logs/official-collision.txt)):

```
   first attempt: start of an existing qube rc=1
      |   Multiple VGs found with the same name: skipping qubes_dom0
      |   Use VG uuid in place of the VG name.
   first attempt: creating a qube rc=1
```

Both work again once sys-net writes its first volume group back.

## With the change

Stage 5 applies the default filter of the R4.2 lvm2 package to the import, unless `lvm.conf` sets a `global_filter` of its own. The ten rules in the script are the ones the R4.2 package compiles in. The R4.2.4 system reported the same ten before the upgrade ([rule comparison](logs/filter-rules.txt)).

At the same point of the same upgrade, dom0 sees the same three PVs before stage 5 ([run with the change, stages 4 to 6](logs/patched-stages-4-6.txt)). Then:

```
---> (STAGE 5) Creating LVM devices cache
  Added 1 devices to devices file.
[...]
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 DEVNAME=/dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
## pvs as dom0 uses LVM now
  PV                                                    VG         PV UUID
  /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0 T4yurG-AZE7-V79r-yBE9-Nr2B-w9Zi-CH2kHJ
```

The rest of stage 5 and stage 6 run as before, including the removal of the dom0 snapshot. After a reboot the file is unchanged and `lvs` returns no volume of a qube ([after a reboot](logs/patched-after-reboot.txt)). The same write by sys-net changes nothing. Starting and creating a qube succeed in all three attempts ([colliding name](logs/patched-collision.txt)).

## Must keep working

This list was written before the run with the change and checked after it. The cases are in [stage 5 cases](logs/patched-stage-5-cases.txt).

| Behaviour | Result with the change | Log |
|---|---|---|
| The upgrade completes, stages 4 to 6, unattended | exit status 0, dom0 snapshot and `/boot` backup removed | [stages 4 to 6](logs/patched-stages-4-6.txt) |
| The upgraded system boots and LVM finds its volume group | boots, and `lvmdevices --check` is clean | [after a reboot](logs/patched-after-reboot.txt) |
| Normal use of the default pool: create, start, grow, clone, back up and verify, disposable, remove | every step succeeds, as after the official upgrade | [with the change](logs/patched-normal-use.txt), [official](logs/official-normal-use.txt) |
| A second run of `--finalize` on the file it wrote, and one on an empty file | the same single entry each time, and no line of the output mentions `global_filter` | cases 3 and 4 |
| An empty devices file, with the stage 5 block of `main` and of the change, in a container | `main` takes the `else` branch and leaves the file empty. The change imports the PV of the volume group. | [container test](logs/container-empty-devices-file.txt) |
| A second volume group on another LUKS device | imported: both LUKS PVs are listed | case 5 |
| A volume group on a device the R4.2 default rejects (a plain loop device) | not imported, as on R4.2 | case 6a |
| The same, with a `global_filter` in `lvm.conf` that accepts the device | imported, and the volumes of the two qubes are not: the filter from `lvm.conf` decides | case 6b |
| sys-net shows a volume group named `qubes_dom0` while the import runs | LUKS PV only, no warning. The official package prints LVM's duplicate-name warning and imports the volume of sys-net. | case 7 |
| No LVM in dom0: R4.2.4 on Btrfs, upgraded the same way | stages 5 and 6 exit 0, and the devices file has no entry, also after a reboot. Normal use passes, as after the official upgrade. | [stages 4 to 6](logs/btrfs-patched-stages-4-6.txt), [after a reboot](logs/btrfs-patched-after-reboot.txt), [normal use](logs/btrfs-patched-normal-use.txt), [official](logs/btrfs-official-normal-use.txt) |
| The same system: the change run again, and the official `--finalize` again | a second run keeps the file empty and `lvmdevices --check` clean. The official package adds both volumes again. | [Btrfs cases](logs/btrfs-patched-stage-5-cases.txt) |

## Limits

- A system that the official package has already upgraded keeps its entries. That also holds when `--finalize` runs again with the change ([official, then the change](logs/official-then-this-change.txt)). The Btrfs system shows the same in case 4 of its [stage 5 cases](logs/btrfs-patched-stage-5-cases.txt). `sudo grep -E "@crypt|IDTYPE=loop_file" /etc/lvm/devices/system.devices` prints them, and `sudo lvmdevices --deldev <DEVNAME>` removes one.
- Between the package swap in stage 3 and stage 5 there is neither the R4.2 filter nor a devices file, with or without the change. LVM in dom0 reads the qubes' volume groups during that time ([stages 1 to 3](logs/upgrade-stages-1-3.txt), last block). The first version of the pull request also imported in stage 3. The revision leaves that to the maintainers' decision.

## Not covered

- The interactive path. Every run uses `--assumeyes`, and the change adds no prompt.
- UEFI and real hardware. Both test systems are KVM guests that boot through BIOS, on hosts with KSM on ([hosts](logs/kvm-hosts.txt)). Nothing here depends on timing or memory.
- Debian and Whonix templates, and standalones, in stage 4. The system has one template, fedora-41-xfce.
- A whole upgrade of a system whose root device the R4.2 default rejects. Case 6b runs `--finalize` with such a volume group next to the normal one.

## Setup

- R4.2.4 from the official ISO, with both signatures good ([ISO check](logs/iso-r4.2.4-verify.txt)). LUKS and LVM thin, sys-net, disposable sys-firewall and sys-usb, one template ([install](logs/install-r4.2.4.txt)).
- Ephemeral volatile volumes are switched on for the default pool, and a qube `work` is created on the file pool ([preparation](logs/prepare-r4.2.txt)).
- sys-net and `work` each write a prepared 2 MiB image of a volume group onto their own volatile volume at every boot. This script stands in for a compromised qube. Each image holds a PV, a volume group and one logical volume ([images](logs/test-volume-groups.txt)).
- Stages 1 to 3 ran once, from the official repositories, with qubes-dist-upgrade 4.2.5-1 as `qubes-dom0-update` installed it ([stages 1 to 3](logs/upgrade-stages-1-3.txt)). I saved the disk at the reboot that follows stage 3, and each run boots its own copy-on-write copy of it ([saved disk](logs/saved-disk.txt)).
- The run with the change installs a package built from the commit with the repository's spec file, before stage 4. Its payload differs from the official signed package in the changed script only ([build](logs/package-build.txt)). shellcheck reports the same 8 findings on `main` and on the branch ([lint](logs/shellcheck.txt)).
- After the upgrade the system is Qubes release 4.3.2 with Xen 4.19.6 and lvm2 2.03.25, from the `current` repository of the test day ([versions](logs/upgraded-system-versions.txt)). The testing repositories hold no newer qubes-dist-upgrade ([repositories](logs/repository-state.txt)).
- The Btrfs system is R4.2.4 from the same verified ISO ([ISO check](logs/btrfs-iso-r4.2.4-verify.txt)), installed on Btrfs. dom0 has no LVM, and every qube is on the file-reflink pool ([install](logs/btrfs-install-r4.2.4.txt), [preparation](logs/btrfs-prepare-r4.2.txt)). sys-net and `work` write the same volume groups. Stages 1 to 3 ran once ([stages 1 to 3](logs/btrfs-upgrade-stages-1-3.txt)), and both runs started from the disk saved after them. The first try of both runs stopped at the first boot, because the host's disk filled up and QEMU paused both test systems. Both ran again from the same disk ([runs](logs/btrfs-run.txt), [first try](logs/btrfs-first-try.txt)).
- The comparison on an empty devices file ran on 15 Dec in a Fedora 41 container with lvm2 2.03.25, the version in R4.3.2, not in a Qubes system. The container sees one loop partition with one volume group, and each stage 5 block is cut from its own script ([container test](logs/container-empty-devices-file.txt)).

Lines marked "lab transport" in the scripts only keep the console and the network of the test systems working. The scripts are in [`scripts/`](scripts/).

## Four things a reader of the logs will notice

- The devices file of the run with the change says it was created by `vgs`. The import wrote the entry with the by-id name that the filter matched, and the next LVM command rewrote that name hint. Type, ID and PVID of the entry are the same in both versions ([follow-up](logs/patched-follow-up.txt), part 1).
- Between stage 4 and the reboot, the lines "what the qubes wrote" show a `dmesg` error. In that time a command sent as root runs as `user` in qubes that still run the R4.2 agent, with the official package too ([probe](logs/patched-root-probe.txt)). The volume groups are in the `pvs` output of the same block.
- With a `global_filter` in `lvm.conf`, stage 5 prints "Please remove the lvm.conf global_filter, it is ignored with the devices file." twice after the import. The official package prints the same two lines ([follow-up](logs/patched-follow-up.txt), part 2). LVM on R4.3 stops using that filter once the devices file exists.
- The stage 1 to 3 log prints `signature: (none)` for the installed tool. That query reads the signature over header and payload. In the upgraded Btrfs dom0, 1441 of 1459 packages carry only the header signature in the package database. The tool is one of them, as stage 3 installed it: its header signature is from the R4.3 release key, and `rpm -V` is clean ([signature tags](logs/btrfs-official-rpm-signatures.txt)).

Models used: finding by Claude Opus 5.5, verification by Claude Fable 5.2 and Gemini 4 Neon on 13 Dec and by Claude Fable 5.2 and Claude Opus 5.5 for this record, patch by Claude Fable 5.2 with the last wording of its commit message by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, last review of the code on 16 Dec by GPT 6.3 Astra, text of this page by Claude Fable 5.2 and Claude Opus 5.5, pull request description by Claude Opus 5.5 with cuts by GPT 6.3 Astra.

Written with AI assistance.

<!-- models: QubesOS/qubes-dist-upgrade#26 -->
## Models used for each step of QubesOS/qubes-dist-upgrade#26

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Opus 5.5 (lane EXP-U25, 13 Dec, its own statement in EXP-U25/SUMMARY.md) |
| verification | Claude Fable 5.2 and Gemini 4 Neon (EXP-U25-ver, 13 Dec); the proof runs of the revision by Claude Fable 5.2 (LVM upgrade runs, 14 Dec) and Claude Opus 5.5 (Btrfs runs and the container test, 14-15 Dec), lane RESUBMIT-CODE-dist-upgrade |
| code | Claude Fable 5.2 (code, tree d307e4e6, and the commit message); Claude Opus 5.5 applied the last wording of the commit message (14 Dec 23:10 UTC, as Fable's fallback); unchanged in this lane |
| text | Claude Opus 5.5 (prose_writer.py, clean context, /srv/prose-writer/RESUBMIT-V3-dist-upgrade-PR-26/MODEL.txt), five mechanical lane edits by Claude Opus 5.5 (PR-26/PLAN.md), cuts by GPT 6.3 Astra in prose rounds 1-3; the disclosure sentence by this lane (Claude Opus 5.5) |
| review | GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (code council rounds 1-4, 14-15 Dec), GPT 6.3 Astra (shape rounds 1-2 on tree d307e4e6, 16 Dec), GPT 6.3 Astra (prose rounds 1-3: cuts and reader tests, 16 Dec) |
| lane | Claude Opus 5.5 only (both attempts of this lane; attempt 1: 43 answered messages, attempt 2: all answered messages on anthropic/claude-opus-5-5) |
<!-- /models: QubesOS/qubes-dist-upgrade#26 -->
