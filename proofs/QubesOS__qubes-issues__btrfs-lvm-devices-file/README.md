# Fresh R4.3.2 installs on Btrfs have no LVM devices file

Independent check, 13 Dec 2026, on a fresh Qubes OS R4.3.2 install from the official ISO with the installer's Btrfs layout. Nothing was posted upstream by this check.

## Result

R4.3 relies on `/etc/lvm/devices/system.devices` to keep dom0's LVM away from disks that qubes write. QubesOS/qubes-issues#9421 says how the file comes about: the installer fills it with the devices where LVM is used (`16-issue-9421.txt`). On a Btrfs install there is no such device and no file, and every running qube's volume is a dom0 loop device that LVM is willing to scan.

Nothing uses LVM on such a system until the user adds an LVM thin pool on a second disk, as the secondary-storage guide describes. `pvcreate` then creates the devices file only if LVM sees no volume group at that moment. If it sees one, it prints `Not creating system devices file due to existing VGs.` and the system stays without the file. A qube on the Btrfs pool can then write a volume group with the same name as the user's. After that, qubes in the LVM pool don't start and can't be created or resized until that qube stops.

The volume group that keeps the file from being created can be one that a qube wrote onto its own volume earlier. It can also be an attached disk that already carries LVM and has nothing to do with any qube.

| Case | Devices file after the guide's steps | A qube then writes a volume group named like the user's | Log |
|---|---|---|---|
| a qube shows a volume group during `pvcreate` | none | start, create and resize fail in the LVM pool; start works again when that qube stops | `u25vb-vb03b.txt` |
| no qube volume group, but an attached disk already carries one | none | start and create fail | `u25vb-vb08.txt` part D, D3 |
| no volume group visible | created, lists only the new PV | not run | `u25vb-vb03v2.txt`, control B |
| an empty devices file is made first with `lvmdevices --refresh --update` | the new PV is added to it | no effect; start, create, remove work, and so does `vgextend` with a second PV | `u25vb-vb03v2.txt`, arm 2 |
| the same system with the file removed again | none | start and create fail again | `u25vb-vb03v2.txt`, arm 3 |
| `lvmdevices --adddev <new PV>` right after `pvcreate`, or right before it | lists only the new PV | no effect; start and create work | `u25vb-vb08.txt` part D, D1 and D2 |
| a system that already has the pool and no file, then `lvmdevices --adddev <PV>` | lists only the PV | start and create work again | `u25vb-vb07.txt` part 1 |

This is setup (a) of QSB-078, an LVM pool together with a non-LVM pool, on a fresh R4.3.2 system. The effect shown is limited to the second pool and ends when the qube stops. Nothing here reads or changes another qube's data.

Evidence tier: live runs in a nested Qubes lab (KVM, KSM on at the host, `15-host-ksm.txt`).

## What it looks like

With a qube's volume group visible (`u25vb-vb03b.txt`):

```
  Physical volume "/dev/mapper/ver-sec2-luks" successfully created.
  Not creating system devices file due to existing VGs.
[...]
-- try 2: qvm-start again --
Error:   WARNING: VG name ver_secpool is used by VGs 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI and 9fhDlm-rhcK-21mm-S2PX-tn1H-b6sg-TBa7e9.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  Multiple VGs found with the same name: skipping ver_secpool
  Use VG uuid in place of the VG name.
ARM1_TRY2 start rc=1
```

In the runs where a qube's volume group had kept the file from being created, the first start after the qube's second write still worked. LVM rewrote its hints file during that start (`# info: duplicate_vgnames`), and every later operation failed. In the run with the attached disk the first start failed too. No script removes the hints file between the qube's write and these operations.

## Setup

- R4.3.2 from the official ISO (sha256 `13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776`, signature checked, `00-iso-dl-verify.txt`), installer layout Btrfs, default pool `varlibqubes` (`file-reflink`).
- dom0: kernel 6.18.51-1.qubes.fc41, Xen 4.19.5, `lvm2-2.03.25-4.fc41`, `qubes-core-dom0-4.3.51-1` (`u25vb-vb01.txt`). This is the ISO state; dom0 was not updated. The upgrade labs of the same day, synced with the R4.3 `current` repository, had the same lvm2 build (`../QubesOS__qubes-dist-upgrade__r43-lvm-devices-file/u25vu-a1-vu12-facts.txt`).
- Baseline: `use_devicesfile=1`, `scan_lvs=0`, `global_filter` at its accept-all default, and `/etc/lvm/devices/` holds no `system.devices`.
- The second disk is a LUKS volume on a file-backed loop device, set up with the guide's commands: `pvcreate`, `vgcreate`, `lvcreate -T`, `qvm-pool add … lvm_thin`.
- The qube writes a prepared 2 MiB LVM header onto its own `/dev/xvdc`. This stands in for a compromised qube.

## A fix, and what was tested of it

The upgrade tool already handles the same situation: on a system without volume groups, stage 5 of `qubes-dist-upgrade` runs `lvmdevices --refresh --update`, which leaves a valid empty devices file. A fresh Btrfs install has no such step. Doing the same at install time, or at first boot, would close the gap for new installs. That was not built or tested as an installer change. Only the resulting state was tested (arm 2 above).

For systems that already exist, one more command next to `pvcreate` in the secondary-storage guide is enough, and it was tested in both orders and as a repair:

```
$ sudo lvmdevices --adddev /dev/mapper/luks-<uuid>
```

On a system that already has the file, `pvcreate` adds the new PV by itself. That was seen on the upgraded LVM systems of the other check; the extra command was not run there.

An empty file made with `touch` is not the same thing: `lvmdevices --check` then reports `Updates needed for devices file` and returns 5 (`u25vb-vb03v2.txt`).

## Not covered

- An installer change, as said above.
- Real hardware, UEFI.
- Whether a qube can do more than block the pool. QSB-078 mentions imitating other qubes' disks when the volume group UUID is known; that was not tested.

## Notes on the raw logs

- `u25vb-vb03v2.txt`, arm 1: the resize step used a size that is not a multiple of 512, and the last start ran against a qube that was still running. `u25vb-vb03b.txt` repeats arm 1 without those mistakes. The end of `u25vb-vb03v2.txt` and of `u25vb-vb03b.txt` holds an unrelated `blkid` check.
- `u25vb-vb08.txt` part D, D3: the cleanup at its end failed because the colliding volume group was still visible. `u25vb-vb08-leftover-cleanup.txt` removes what it left.
- The other parts of `u25vb-vb07.txt` and `u25vb-vb08.txt` belong to other checks made in the same lab.

## Files

- `u25vb-vb01.txt`, `u25vb-vb03v2.txt`, `u25vb-vb03b.txt`, `u25vb-vb07.txt`, `u25vb-vb08.txt`, `u25vb-vb08-leftover-cleanup.txt`, `u25vb-vb06-stage5-btrfs.txt`
- `00-iso-dl-verify.txt`, `15-host-ksm.txt`, `16-issue-9421.txt`
- Scripts: `scripts/`
- `traces.md`: the main runs in folded blocks

<!-- models: QubesOS/qubes-issues#11413 -->
## Models used for each step of QubesOS/qubes-issues#11413

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution-v1.json has no finding record for this issue) |
| verification | Claude Fable 5.2 (about 58% of messages) and Gemini 4 Neon (about 42%), lane EXP-U25-ver (attribution-v1.json) |
| review | Claude Opus 5.5 (judge JQ-EXP-U25-ver; SEC-GROUNDS-20261214) |
| fact sheet | Claude Opus 5.5 (RESUBMIT-V3-ISSUES-qi-5, 16 Dec, all 54 answered messages on Opus 5.5); corrected on 17 Dec by Claude Opus 5.5 (this lane: PR #31 as the proposed fix, the Testing fold) |
| text | Claude Opus 5.5 (prose_writer.py, this lane, 17 Dec) |
| prose council | GPT 6.3 Astra (openai/gpt-6.3-astra, as council.py recorded it): cut-only rounds 1 and 2 with reader checks, both clean; its cuts are in the final body |
| plan edits between rounds and queue item | Claude Opus 5.5 (this lane): PLAN.md, the edits after round 1 (listed in round-1/RESPONSES.md and reviewed in round 2), RESPONSES.md and this item |
| hold fix 1 plan and edits | Claude Opus 5.5 (this lane, 17 Dec after the 03:01Z hold): PLAN.md hold-fix section, the step 5 to 7 split, the Actual and recovery wording, RESPONSES.md and this item update |
| hold fix 1 plan council | GPT 6.3 Astra (openai/gpt-6.3-astra, as council.py recorded it): plan round 1, one blocking point (retag as bug:low), rejected with reasons in round-1/RESPONSES.md and flagged for the orchestrator |
| hold fix 1 prose council | GPT 6.3 Astra (openai/gpt-6.3-astra): cut-only round 2 with reader checks on the body and the title, clean; its six body cuts are in the final body, its title cut was rejected |
<!-- /models: QubesOS/qubes-issues#11413 -->
