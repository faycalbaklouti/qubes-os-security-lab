# EXP-U49: The ZFS storage pool

| Field | Value |
|---|---|
| Rank | 19 |
| Category | `architect` |
| Hosts | aws4 private lab `u49` |
| Effort | 6 to 8 hours |
| Depends on | nothing |
| Coverage table rows | 25 |

## Why it matters

Qubes 4.3 ships a ZFS pool driver: `qubes/storage/zfs.py`, 2,871 lines and the largest storage driver, with the packages `qubes-zfs` and `qubes-zfs-dkms`. With it, every qube volume is a zvol in dom0, and the qube writes the contents.

ZFS scans block devices for pool labels, and a zvol can itself hold a pool, an LVM physical volume or a partition table. Qubes guards against this with one udev rule (`system-config/11-qubes-ignore-zvol-devices.rules`) and its helper `zvol_is_qubes_volume`. The rule's own comment says that if it cannot tell, it assumes the zvol is a Qubes volume.

The LVM and Btrfs equivalents were tested with hostile volume contents (EXP-U2, EXP-U25). The ZFS one was not. The coverage ledger's entry for `qubes-zfs` is "no-cross-boundary-code". Lane IF7 fixed a user-reported ZFS bug and ran the real-ZFS test class in a nested lab; that was a functional test, not an adversarial one.

The attacker is a qube writing into its own volumes. The boundary is volume contents to dom0 (ZFS import scanning, udev, blkid, LVM), the same class as QSB-078. The pool is opt-in, so fewer users are affected.

## Already covered (read first, don't repeat)

- EXP-U2 and EXP-U2-ver (LVM thin pool, live on bare metal); EXP-U25 and EXP-U25-ver (file-reflink on Btrfs; the scripts that plant hostile contents are in `EXP-U25/raw/bin/`).
- IF7 and IF7-fix: how a ZFS pool was set up in the lab and how `TC_10_ZFSPool` was run; proof `QubesOS__qubes-core-admin__zfs-remove-empty-parent`.

## Scope

`QubesOS/qubes-core-admin` `qubes/storage/zfs.py` on `release4.3` and `main`. `QubesOS/qubes-core-admin-linux` `system-config/11-qubes-ignore-zvol-devices.rules`, `zvol_is_qubes_volume`, `00-qubes-ignore-devices.rules`. `QubesOS/qubes-zfs` at `b6b27b0` and `QubesOS/qubes-zfs-dkms` at `5df69e7`: packaging, module options, the import units, the event daemon, and the ZFS version shipped.

## Method

1. Build the private lab with a ZFS pool as a second pool, as IF7 did, and as the default pool if the installer allows it.
2. From a throwaway qube, write into its private and volatile zvols: a ZFS pool label with the same pool name and identifier as dom0's pool; a pool with another name; an LVM physical volume with a volume group named `qubes_dom0`; an md superblock; a partition table with many partitions (are the partition devices of a zvol ignored too?); a Btrfs file system with dom0's UUID.
3. Watch dom0 while the qube runs, at its shutdown, when pools are scanned for import (at boot and when an administrator runs `zpool import`), after a reboot, and during snapshot, clone, revert and backup. Record what gets probed, imported or activated, and the udev properties of each device.
4. Test the helper's failure mode: can a qube get a dom0-owned zvol ignored, or get its own zvol probed?
5. Read `zfs.py` for how commands are built from qube names, how properties and snapshot names are handled, and where the keys of ZFS native encryption live.

## Expected proof

A table in the form of EXP-U25's (property, LVM result, ZFS result) with logs. Patches to the udev rule or the driver with a before and after run and normal use (qube start, clone, backup).

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u49-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U49/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
