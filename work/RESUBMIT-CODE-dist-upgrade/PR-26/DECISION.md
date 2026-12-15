# PR 26: decision

QubesOS/qubes-dist-upgrade#26, "Build the LVM devices file only from devices R4.2 used [sec:mid]".
Read on 14 Dec 2026, 15:18 UTC and again at 19:20 UTC: head 8c446065222c, one signed commit on `main` 2e5077735aab, 23 insertions and 5 deletions in `scripts/qubes-dist-upgrade-r4.3.sh`. No review and no comment by another person. CI pipeline passed; only the maintainer tag is pending.

**Decision: rewrite, smaller.** The fix stays, in the block that already builds the devices file. The second call site and the helper go.

## Owner note (before any code)

1. Module and trust domain: `scripts/qubes-dist-upgrade-r4.3.sh`, the stage 5 block "Creating LVM devices cache" (dom0; added by bf61bf1 for qubes-issues#9421). dom0 decides which block devices its LVM trusts, so the check belongs where dom0 builds the list.
2. Existing helper: `vgimportdevices` already applies the regex filter while it imports (lvm2 2.03.25 `tools/vgimportdevices.c`: `filter_regex_with_devices_file = 1`; `man vgimportdevices`). The filter to apply exists too: the default `global_filter` of the R4.2 lvm2 package (qubes-lvm2 `lvm2-set-default-global_filter.patch`, the QSB-078 fix). Searched `main` for `global_filter`, `lvmconfig`, `--config`, `devicesfile`: 0 hits, so the script has no filter code to reuse. Optional options are passed as arrays in this file (`qvm_shutdown_exclude`, line 420).
3. Sibling entry points: `main` builds the devices file in one place only (line 565). `-r4.2.sh` has no import; the dispatcher has none.
4. Owner: the stage 5 block owns `/etc/lvm/devices/system.devices` on an upgraded system. Places the patch will change: that block, nothing else.

## Why the current code doesn't stay

| What the PR adds | Rule it meets | Verdict |
|---|---|---|
| Import under the R4.2 default `global_filter` in stage 5 | the fix itself | keep |
| Keep a `global_filter` that lvm.conf sets | must-keep-working: `--config` would override it, and such a user's volume group would not be imported (see below) | keep |
| The same import a second time in stage 3 | C1.5 one problem per PR (the body says "It also runs the import once in stage 3"); CG1, CG2: a second place that schedules the same job | remove, tracker note |
| `import_lvm_devices()` | C3.2 no helper; it exists only because of the second call | remove, code goes back inline |
| `vgs --devicesfile ""` | a second `--finalize` finds the file that the first one wrote. `vgs` then reads that file and ignores the filter, and LVM prints "Please remove the lvm.conf global_filter, it is ignored with the devices file." (reproduced on lvm2-2.03.25-4.fc41) | keep, on `vgs` only |
| Top-level `r42_lvm_filter` with a 4-line comment that points to the helper | C2.1 nearest idiom: this file defines a value used once where it is used (`packages`, `log_path`, `default_kernel_path`) | move into the block |

Counts (CG2): `vgimportdevices` is written once on `main` and once on the PR head, but the PR reaches it from 2 call sites. The rewrite has 1 call site, like `main`. `vgs` and `lvmdevices --refresh --update` stay at one place each. The ten filter rules are new in this repository (0 places on `main`, 1 in the rewrite): lvm2 in R4.3 no longer carries them.

Size: the PR head has 23 insertions and 5 deletions against `main`, the rewrite 19 and 2, of which 10 lines are the rules, written one per line as in the R4.2 lvm2 patch.

## Why the lvm.conf check stays

A user whose volume group sits on a device the R4.2 default rejects (unencrypted LVM on eMMC or virtio, LVM on bcache or multipath) had to set `global_filter` in lvm.conf to boot R4.2; QSB-078 says so. `--config devices/global_filter=...` overrides lvm.conf. Without the check, `vgs` under the R4.2 default would list nothing for that user, the script would take the `lvmdevices --refresh --update` branch and leave an empty devices file, and LVM would then see no device at all. So the R4.2 default is applied only when lvm.conf sets none. The test is `lvmconfig --typeconfig current | grep -q '^\s*global_filter='`: `lvmconfig` prints only what the configuration sets, and the pattern is anchored the way `shutdown_nonessential_vms` already anchors its `grep`. Checked on lvm2-2.03.25-4.fc41 with eight configurations (`checks/lvmconfig.txt`), and run end to end: with a filter in lvm.conf that accepts one more device, stage 5 imports that device and none of the qubes' volumes (proof folder, case 6b).

## Options I looked at and dropped

- `vgimportdevices --rootvg`, or one `vgimportdevices <vg>` per Qubes pool: no filter string, but a second volume group that is no Qubes pool disappears from LVM after the upgrade, and a qube that writes a group with the same name makes the import fail.
- A deny-list of qube devices: the R4.2 filter is the project's reviewed allow-list (QSB-078). Using it unchanged keeps the upgrade from widening what LVM trusts.
- Writing the R4.2 filter into lvm.conf in stage 3: closes the gap before stage 5 too, but changes a system config file, needs cleanup in stage 5, and does nothing for a system that already passed stage 3.
- Moving the import to stage 3 only: same last point, and it changes where the maintainer put it.

## What leaves the PR and where it goes

The time between the stage 3 package swap and stage 5 has no devices file and no filter, so dom0's LVM scans every device. The rewrite doesn't change that; with it, stage 5 no longer makes the result permanent. This is written up as its own tracker note (`TRACKER-NOTE-stage3-window.md`) and listed as the PR's one limit in FACTS.md.

## Timing

No review or comment by another person exists, and fixed waits were dropped on 14 Dec (JUDGE-QUEUE README: lanes leave `not_before` empty), so `not_before` is empty. The PR is a single commit that the revision replaces, so the judge force-pushes one signed commit (C5.2).

## 15 Dec

Re-read at 10:44 UTC without credentials: the PR is still open at head 8c446065, with no review or comment by another person. The shape round on the final tree `d307e4e6` (commit 6974a16, council round 4) said `ship` three times with no blocking point, so the decision stands: 19 insertions and 2 deletions against `main`, where the PR head has 23 and 5. The round's one point that needs action is a clause for the PR text, not a code change: a repeat `--finalize` over an empty devices file now imports what the filter accepts (FACTS.md, fact 21a).
