# End-to-end verification: detached dom0 loop devices stay exported (QubesOS/qubes-issues#7000)

Independent verification on a fresh Qubes OS R4.3.2 Btrfs install (`varlibqubes`, `file-reflink` pool) in a nested KVM lab (KSM enabled at L0).

## Target and versions

- Repository: `QubesOS/qubes-core-admin-linux` (`main` `f2120f69f8fa906698d994c68880c48a2ee87ddd`, tag `v4.3.26` `261db2e`; identical `system-config/00-qubes-ignore-devices.rules`)
- Official ISO: `Qubes-R4.3.2-x86_64.iso` (sha256 `13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776`, GPG verified against Release 4.3 key certified by Master Signing Key; `00-iso-dl-verify.txt`)
- dom0 environment (`u25vb-vb01.txt`): kernel `6.18.51-1.qubes.fc41.x86_64`, Xen `4.19.5`, `qubes-core-dom0-4.3.51-1.fc41`, `qubes-utils-4.3.19-1.fc41`, `systemd-udev-256.17-1.fc41`, `util-linux-2.40.4-1.fc41`
- Packages tested (all built on tag `v4.3.26` in a Fedora 41 container, `06-mkpatch-build.txt`, `08-build-al-pr246.txt`):
  - Official signed `qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm` (`rpm -K` OK, sha256 `eb50504d53bc16307acd5d6785e66d0128602ddbbc9b459e17d84d2da285df07`)
  - Patched `qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64.rpm` (`qubes-core-admin-linux-0001-udev-detached-loop.patch`, 3-line `ACTION=="change", ENV{DEVTYPE}=="disk", TEST!="loop/backing_file"` rule, sha256 `8a20e2837c63576bedb8326f91480a640bc04b9f9e90d194d62c74f5c2f9f5a9`)
  - Open draft PR `QubesOS/qubes-core-admin-linux#246` (head `821b1e47`, unchanged) built as `qubes-core-dom0-linux-4.3.26-1.3.pr246.fc41.x86_64.rpm` (sha256 `9a2dd2551c05ae6d7a9e8b84f596e8ba0ff43da341dcc3968e13cc3f5eca68f1`)

## Four-arm test results

Scenario: attach four user image files with `losetup -f --show`, detach all four with `losetup -d`, start a Btrfs qube (`e2e-u25v-victim`, which receives the freed loop numbers including `/dev/loop5` for `private-dirty.img`), and attempt `qvm-block attach --ro e2e-u25v-reader dom0:loop5` (`u25vb-vb02v2.txt`, `u25vb-vb05-pr246.txt`).

| Arm | Package | Stale `qvm-block` entries after `losetup -d` | Attach `dom0:loop5` to reader | Data read by reader |
|---|---|---|---|---|
| 1. Baseline | Official signed `4.3.26-1` | 4 of 4 | `rc=0` | `VER-VICTIM-PRIVATE-MARKER` (victim private volume) |
| 2. Patched | `4.3.26-1.2.u25ver` (3-line rule) | 0 of 4 | `rc=1` (`doesn't expose block device 'loop5'`) | none |
| 3. Reverted | Official signed `4.3.26-1` | 4 of 4 | `rc=0` | `VER-VICTIM-PRIVATE-MARKER` (reproduces again) |
| 4. Draft PR #246 | `4.3.26-1.3.pr246` (`821b1e47` unchanged) | 0 of 4 | `rc=1` | none (but see D1-D4 below) |

## Rule comparison: draft PR #246 vs 3-line patch vs official 4.3.26-1

Tested in `u25vb-vb05-pr246.txt`. Draft PR #246 matches `KERNEL=="loop*", ENV{.LOOP_SETUP}==""` without checking `ACTION=="change"` or `ENV{DEVTYPE}=="disk"`. Loop partitions (`loop*p*`) match `KERNEL=="loop*"` but do not have a `loop/backing_file` sysfs attribute directly on the partition node, so PR #246 sets `QUBES_EXPORT_BLOCK_DEVICE=1` on them; in `/usr/lib/qubes/udev-block-add-change`, partitions have major `259` (not `7`) and no `/sys/block/loopNp1/loop/backing_file`, so `.qubes-exclude-block-devices` and `*/appvms/*/*.img*` exclusions are bypassed for `loop*p*`.

| Case | Official `4.3.26-1` | 3-line patch (`1.2.u25ver`) | Draft PR #246 (`1.3.pr246`) |
|---|---|---|---|
| D1. `ACTION==add` on empty `/dev/loop4` | `QUBES_EXPORT_BLOCK_DEVICE` unset | unset | set on all empty loop nodes |
| D2. `losetup -P` user image | exports `loop4` (stale after detach) | exports `loop4`, clears on detach | exports `loop4` and `loop4p1`, clears on detach |
| D3. `losetup -P` in `.qubes-exclude-block-devices` dir | exports nothing | exports nothing | exports `dom0:loop4p1` |
| D4. `losetup -P` under `*/appvms/*/*.img*` | exports nothing | exports nothing | exports `dom0:loop4p1` |

## Must-keep-working regression checks (with `1.2.u25ver`)

All checked in `u25vb-vb02v2.txt` (M1-M8) and `u25vb-vb05-pr246.txt` (D1-D4):

- M1: User image attached with `losetup`, listed in `qvm-block`, attached read-only to a qube (`VER-USER-IMAGE-OK`), detached, and removed from `qvm-block` on `losetup -d`.
- M2: Image mounted in dom0 is hidden (`qubes-core-admin#805` `test_001`).
- M3: Loop backing a device-mapper device is hidden while the dm device is listed; both clear on `dmsetup remove` and `losetup -d` (`test_010`, `test_013`).
- M4a: Autoclear (`losetup -d` while attached to a running qube) keeps the device readable (`VER-AUTOCLEAR-IMAGE-OK`) until `qvm-block detach`, then removes `dom0:loop4` from `qvm-block`.
- M4b: Partitioned loop (`losetup -P`) exports the whole loop device and clears on detach; partition is not falsely exported.
- M4c: `ACTION==add` on an empty loop does not set `QUBES_EXPORT_BLOCK_DEVICE`.
- M5: Volumes of a running Btrfs qube keep `DM_UDEV_DISABLE_DISK_RULES_FLAG=1` and `UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG=1` and stay absent from `qvm-block`.
- M6: A second `file-reflink` pool outside `/var/lib/qubes` stays hidden from `qvm-block`.
- M7: No udev helper errors in the journal; `udevadm verify` reports `Success: 1, Fail: 0`.

## Not tested

- LVM-only installs (qube volumes are thin LVs there, so only other loop devices or `modules.img` reuse loop numbers).
- Running the `qubes-core-admin#805` integration test runner directly (note that `#805` also unskips `test_020_list_loop_partition` in dom0, which expects `loopNp1` export; stock `4.3.26-1` already does not export `loopNp1` in dom0).
- Bare-metal hardware (tests ran in a nested KVM lab with KSM enabled at L0).

## Files

- `u25vb-vb01.txt`: fresh Btrfs baseline and package versions
- `u25vb-vb02v2.txt`: 3-arm reproduction (official -> patched -> reverted) and M1-M8 regression checks
- `u25vb-vb05-pr246.txt`: 4th arm (draft PR #246) and D1-D4 rule comparison
- `00-iso-dl-verify.txt`, `06-mkpatch-build.txt`, `08-build-al-pr246.txt`, `rpmbuild-*.log`: ISO GPG verification and RPM builds
- `qubes-core-admin-linux-0001-udev-detached-loop.patch`, `qubes-core-admin-linux-pr246-crass.patch`: patches tested
