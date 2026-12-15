# PLAN: revision of QubesOS/qubes-dist-upgrade#26

## Problem

A running qube can get a volume it writes added to dom0's LVM devices file during the R4.3 upgrade; dom0's LVM then reads metadata supplied by that qube for good. Stage 5 fills the file with `vgimportdevices --all` while sys-net, sys-firewall and sys-usb run, and R4.3 no longer has the default `global_filter` with which the R4.2 lvm2 package hid such volumes (QSB-078). Affected setups are the two QSB-078 names: ephemeral volatile volumes, and a file-backed pool next to LVM.

The open PR (one commit, 23 insertions, 5 deletions, no review yet) filters the import, and runs it a second time in stage 3 through a new helper.

Owner: the stage 5 block "Creating LVM devices cache" ([`-r4.3.sh:564-569`](https://github.com/QubesOS/qubes-dist-upgrade/blob/2e5077735aaba6dd9bdceba331f6406ff14805f5/scripts/qubes-dist-upgrade-r4.3.sh#L564-L569)) is the only place that builds `/etc/lvm/devices/system.devices` on an upgraded system.

## Options

**A. Filter the import where stage 5 does it.** The block keeps its shape; `vgs` and `vgimportdevices --all` get the R4.2 default `global_filter` through `--config`, unless lvm.conf sets one. Reuses: `vgimportdevices` applies the regex filter by itself ([man page](https://man7.org/linux/man-pages/man8/vgimportdevices.8.html)); the rules are the R4.2 package default ([qubes-lvm2 patch](https://github.com/QubesOS/qubes-lvm2/blob/release4.2/lvm2-set-default-global_filter.patch)); an option array as in line 420.

**B. Keep the PR:** helper `import_lvm_devices()`, calls in stage 3 and stage 5. Also covers the time between the stage 3 package swap and stage 5.

**C. No filter:** `vgimportdevices --rootvg`, or one `vgimportdevices <vg>` per Qubes pool.

## Trade-offs

| | A | B | C |
|---|---|---|---|
| Places that schedule the import | 1, as on `main` | 2 | 1 |
| A qube's device gets listed for good | fixed | fixed | fixed |
| No filter between stage 3 and stage 5 | as on `main` | fixed, if the extra import succeeds | as on `main` |
| A second volume group that R4.2 could use | imported | imported | `--rootvg` imports none; by pool name only pools |
| A qube shows a group with the same name during the import | hidden by the filter | hidden | `--rootvg` matches by ID; by name fails |
| New failure path after the package upgrade | none | one, made non-fatal | none |

A and B need the lvm.conf test: `--config` overrides lvm.conf, and QSB-078 told users whose root device the default rejects to set `global_filter`. If the default excluded every volume group of such a system, stage 5 would write an empty devices file.

## What the maintainers would prefer: A (an inference, not a recorded decision on this PR)

- marmarek put the import in stage 5 ([bf61bf1](https://github.com/QubesOS/qubes-dist-upgrade/commit/bf61bf1ef2e2cacae5b4e7df650619375af7ea13), for [qubes-issues#9421](https://github.com/QubesOS/qubes-issues/issues/9421)). A fixes the persistent entry in that block and adds no second import.
- Review here asks for the simplest shell and correct option arrays ([#15](https://github.com/QubesOS/qubes-dist-upgrade/pull/15)).
- The rules are the project's own allow-list ([qubes-lvm2 2a17e61](https://github.com/QubesOS/qubes-lvm2/commit/2a17e61)), written one per line there. C drops storage that R4.2 could use.
- B's stage 3 import is a second operation with its own failure path ([#22](https://github.com/QubesOS/qubes-dist-upgrade/pull/22) is an example of a step there that had to be made non-fatal). Whether stage 3 should create the file as well is a question for the maintainer, asked with the PR; it also gets a tracker note.

## Test plan

No unit tests exist here; CI builds the dom0 RPM. Checks: `bash -n`; `shellcheck qubes-dist-upgrade.sh scripts/*.sh` on `main` and on the branch; RPMs built from the spec for fc41 and fc37; the ten rules compared with the R4.2 lvm2 patch by script.

**Upgrade lab** (nested, KSM on at the host): R4.2.4 from the signed ISO, LUKS and LVM thin, template fedora-41-xfce. `ephemeral_volatile=True` on `vm-pool`; sys-net builds a volume group in a loop device of its own and writes the first 2 MiB (PV header and metadata) onto `/dev/xvdc` at every boot; a qube `work` on the file pool `varlibqubes` does the same and is kept running (`--keep-running work`). Real stages 1 to 3 once with the official 4.2.5 package, then the disk state is saved. From that state, each on its own copy:
1. Official 4.2.5-1, stage 4, then stages 5 and 6. Recorded between stage 4 and stage 5: devices file, `lvm-devices-import.path`, what `pvs` lists, and that both groups are complete. Expected after: the file lists both qubes' volumes. Then a reboot, normal use, then sys-net writes a group named `qubes_dom0`.
2. This change as an RPM, stages 4 to 6. Expected: the file lists the LUKS PV only; the rest of stage 5 runs, including removal of the dom0 snapshot. Then the same normal use and the same write by sys-net.
3. On system 2, devices file removed before each run: official `--finalize` (entries expected back), then patched `--finalize` (LUKS PV only).

Must keep working on system 2: create, start, resize, clone, back up, disposable, remove on the default pool. Import cases, devices file removed first, real `--finalize` (with `--skip-template-upgrade --skip-standalone-upgrade`, which only leaves out the per-template step): a second LUKS volume group is imported; with `global_filter` set in lvm.conf, a group on a device the default rejects is imported, and without it it is not. Existing file: a second `--finalize` keeps the same devices and prints no LVM warning; an empty file; on system 1, the patched `--finalize` keeps the qubes' entries (the limit), and `lvmdevices --deldev` removes them.

**No LVM in dom0**: fresh R4.3.2 Btrfs install, a running qube with a volume group on its volatile volume (a loop device in dom0). Real `--finalize` with the official package (expected: the loop device is imported) and with the patched one (expected: empty devices file, stage 5 completes). This is not an upgraded Btrfs system; stage 5 is the same code.

Every run uses `--assumeyes`. Not run: the interactive path, UEFI, real hardware.

## Choice

Option A, after round 1 (all three critics chose it; answers in `round-1/RESPONSES.md`): `--devicesfile ""` stays on `vgs`, the lvm.conf test redirects nothing, the rules are written one per line. After round 2 (`round-2/RESPONSES.md`): the lvm.conf test matches the setting only (`'^\s*global_filter='`), and the commit message says what `vgimportdevices --all` adds (the PVs of complete volume groups) and which volumes R4.2 hid.
