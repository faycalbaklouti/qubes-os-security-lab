# EXP-U49-02-FABLE round 1 (plan): responses

Author: anthropic/claude-opus-5-5 (refusal fallback for claude-fable-5-2; ai-gateway-anthropic/claude-opus-5-5 after a provider fallback). `git diff --shortstat` of the qubes-zfs branch against main: before this round `2 files changed, 74 insertions(+)` (draft `bc628c4`); after it `2 files changed, 104 insertions(+)` (`ca4d6e34`, tree `ce14337f`). The patch grew by the fail-closed handling and the descriptor check that all three critics asked for (blocking points A1, A2, G2, F1); nothing else was added.

Outcomes: fixed in the owner (O), fixed with a new branch (B, only when reproduced), out of scope as its own tracker item (S), rejected with reason (R).

## openai/gpt-6.3-astra

- A1 (blocking) missing udev information treated as permission to scan. O. `udev_should_skip()` now skips the device when `fstat64()`, `udev_new()` or the devnum lookup fails, and when `udev_device_is_ready()` says udev hasn't processed it. It reuses the file's own readiness helper. Proof: section 3 of every arm creates an LV named `vm-*` while udev's queue is stopped and writes a pool to it; the stock build lists it, the patched build doesn't. The shipped build's libzfs links libudev (`ldd` line in `logs/07-install-pr.log`), and the flag string is in the library, so the check is compiled in.
- A2 (blocking) policy bound to the pathname, not the opened device. O. The check now runs on the opened descriptor (`fstat64(fd)`, devnum lookup) right before `zpool_read_label()`, so the device whose label is read is the device that was checked.
- A3 (blocking) the flags are disk-processing flags, not an ownership record. O for the wording, R for the rest. Texts now say "devices that udev rules exclude from disk processing; Qubes' rules set this on every qube volume". The zvol helper's `0` cases are a partition of a zvol (Qubes zvols use `volmode=dev`, so dom0 has no partition nodes) and a failing `zvol_id` (tracked in our tracker as a hardening bug, no natural trigger found in 202 zvols). Added to the must-keep-working list and run in every arm: a pool on an ordinary LV, on a zvol outside the qvm pool, on a regular file with `-d <dir>`, and on a LUKS disk opened read-only. Loop devices: the compatibility change is stated in the PR text and tested (a loop device over the file is skipped; `-d <dir>` on the file finds the pool). Pools on loop partitions get the same answer: rule 00 matches `loop*`, so they are skipped like loop devices, and the way out is a file vdev; no maintainer evidence shows ZFS users rely on loop partitions in dom0 (the qubes-lvm2 exception was for an LVM thin pool).
- A4 (blocking) builderv2 build missing, 2.4.4 vs 2.4.5. O in part. The packages are now built the way builderv2 builds them: builderv2's own `generate-spec` fills `@VERSION@`, `@REL@` and `@CHANGELOG@` from the git checkout, the source RPM is made with the checkout as the source directory (what `mock --buildsrpm --sources=<checkout>` does; `rpm -qpl` shows the patch in the SRPM), and the RPMs are rebuilt from that SRPM in Fedora 41 without network. The full `./qb` run (mock in a privileged container executor) was not done here; the PR's CI runs it. All arms ran on 2.4.5-1 (Qubes' build from current-testing, the PR build, main built the same way), with discovery (`zpool import` listing), kernel load (`spa_tryimport`) and mounting (`findmnt`) recorded separately.
- A5 packaging and scope. O: one commit, one patch, `Patch0:` next to `Source0`, `%patch -P0 -p1` after `%setup -q`, signature check kept, `version`/`rel` untouched; one comment line above `Patch0:` says what it is.
- A6 reject A'. Agreed.
- A7 reject B; "four places" names three; drop #255. O: B rejected on the short-name lookup in `zfs_resolve_shortname()` and on callers that don't inherit the environment; the count is fixed; #255 is dropped as evidence.
- A8 keep D separate. Agreed; S as tracker follow-up. OpenZFS requires a real-name `Signed-off-by`, so we can't send it; the PR says why it isn't sent there.
- A9 lead with the consequence. O in the issue and PR texts.
- A10 "covers every caller of libzfs" overstates. O: "every import search" (`zpool import`, `zdb -e`, `zhack` go through `zpool_search_import()`).
- A11 boot and by-id wording. O: "a normal boot imports from the cache file"; the workaround is worded for the tested setup.
- A12 split discovery from the verified effect. O in the issue text.
- A13 issue and PR structure. O: Bug template, six headings, one decisive output, workaround, PR link; explanation and limits in the PR; folded traces; trailer.

## ai-gateway/gemini/gemini-4-neon

- G1 (blocking) libblkid still probes every qube volume. R for this PR, with the limitation stated correctly and a question to the maintainer. The demonstrated effects (kernel tryimport, import, mount, code in dom0) are all stopped by the patch. libblkid probing is a parser exposure with no demonstrated impact, which the `blkid` command has as well. Both ways to remove it change OpenZFS's default discovery: the directory scan changes the device names pools are found and imported under (the order of `zpool_default_import_path` instead of libblkid's names plus label paths), and a libudev enumeration replaces `zpool_find_import_blkid()`, a larger carried patch. There is no maintainer evidence for either, so the PR asks: "Do you also want the default search to skip libblkid in dom0?" (Fable's proposal). The plan's `lsblk -f` claim was wrong and is gone: `lsblk -f` reads udev's database.
- G2 (blocking) fail-open on udev failure, readiness, `HAVE_LIBUDEV`. O for the failure and readiness cases (see A1). The 2.4.5 readiness helper tests a misspelled macro and falls back to `DEVLINKS`; the patch reuses the helper so it follows upstream's fix, and a processed legitimate device always has links (disks, `/dev/mapper`, `/dev/zvol`, `dm-uuid` links). Skip at once, no wait: a device udev hasn't processed is a volume being created, and the user's disks are processed long before they run `zpool import`. R for failing the build without `HAVE_LIBUDEV`: the spec has `BuildRequires: libudev-devel`, the stub follows the file's own pattern (`zfs_device_get_devid()`), and the proof shows the shipped library links libudev.
- G3 (blocking) read-only DM devices get `DM_UDEV_DISABLE_DISK_RULES_FLAG`. R, measured. On this 4.3.2 dom0 (lvm2 2.03.25-4, systemd 256.17), `cryptsetup open --readonly` gives `ro=1` and no flag, also after `udevadm trigger --action=add` and `--action=change` (`lab/logs/09-readonly-dm.log`). A read-only LUKS pool imported with `-o readonly=on` is now in every arm's must-keep-working section.
- G4 (blocking) boot claim and attribution. O. Boot is worded as "a normal boot imports from the cache file"; when that import fails, its fallback scan goes through `zpool_open_func()`, so it is covered. zfs-dracut isn't installed by `qubes-dom0-update zfs zfs-dkms`, and its initramfs has Qubes' rules 00 and 12 but not the zvol rule: named as untested, follow-up S. Attribution corrected: the zvol rule came with #118 (Rudd-O), the fail-closed default "If in doubt, do not scan zvols" (`9606ad4`) with #120 (Demi Marie Obenour), both merged by marmarek; checked with `git log 2c2fc4f^1..2c2fc4f^2`.
- G5 (blocking) builderv2 and the text plan. O in part (builderv2 as A4). Text plan added to PLAN.md. "three-arm", "nested", "KSM" are kept out of the issue and PR; the proof README states KSM as the workspace rules require for every proof, and avoids "nested lab".
- G6 BEGIN/END QUBES SPECIFIC PART markers. R: the qubes-zfs spec has none and is synced with upstream wholesale; a one-line comment above `Patch0:` marks the delta, as Fable proposed; qubes-lvm2's QSB-078 patch lines carried no markers either.
- G7 D0 defects in the plan's problem paragraph. O in the public texts (the plan itself is internal).
- G8 owner note and siblings. O: NOTES.md has the four-line note; ZED only matches vdevs of pools already imported and never imports, so it is outside this fix.
- G9 must-keep-working gaps. O (see A3).
- G10 follow-ups. S: dracut zvol rules; upstream OpenZFS.
- G11 citation hygiene. O: #255 dropped; no internal labels in public text.

## anthropic/claude-fable-5-2

- F1 (blocking) devices udev hasn't processed. O in the code (see A1) and a proof arm (section 3). The cost is named in the PR: without udev's database (a chroot or rescue shell without `/run/udev`), `zpool import` finds no pool on a block device.
- F2 (blocking) the libblkid limit sentence is wrong and understates. O: corrected to "without `-d`, libblkid still probes each device that isn't in its cache with its superblock and partition-table parsers, as the `blkid` command does; the patch stops the ZFS label read, the kernel load and the mount". Decision: keep A and ask the maintainer (see G1).
- F3 "every caller of libzfs". O (see A10).
- F4 "zvols of a qvm pool (fail-closed)" overstates; partition arm. O for the wording (see A3). R for the partition arm: device-mapper volumes have no partition scanning, Qubes attaches volume loop devices without `LO_FLAGS_PARTSCAN`, and Qubes zvols use `volmode=dev`, so a partition table inside a qube volume gives dom0 no device to find. Stated in the proof, not tested.
- F5 file-reflink qube. O: `untrusted-file` on a file-reflink pool is in every arm's running section.
- F6 "broke legitimate setups twice". O: "once" (`8fd2d2a`), and the way out is named: a pool on regular files with `-d <dir>`, tested in every arm.
- F7 #255 is an analogy. O: dropped.
- F8 upstream status. O: one PR sentence on why it isn't sent to OpenZFS.
- F9 rebase cost. O: one helper and one call in one file; comment line above `Patch0:`.
- F10 `%patch -P0`, `version`/`rel`. Agreed. R for stating a `rel` bump in the PR: maintainers make `version X.Y.Z-R` commits themselves (repo guide sections 4 and 5).
- F11 builderv2, libudev linkage. O (see A4; `ldd` in the install logs).
- F12 zfs-dracut. O as a named untested case (see G4).
- F13 dom0 devices attached to a qube with `qvm-block` aren't marked. O in the proof README's "Not covered". R for the issue text: the issue's Additional information holds the one limitation that matters to the reader of the issue; the fix's limits go with the fix.
- F14 duplicate search. O: recorded in SUMMARY.md (earlier searches plus Fable's).
- F15 CONTEXT.md stale. O: commits and the two nits updated.
- F16, F17 problem sentences. O in the issue and PR texts.
- F18 issue title. O: "`zpool import -a` in dom0 imports a pool that a qube wrote to its volume [sec:mid]".
- F19 `sec:mid`, user action first. Agreed; the issue opens with the user's action.

## Choice

A, as an issue plus a PR on QubesOS/qubes-zfs. All three critics chose A once the fail-closed and descriptor points were fixed. The libblkid question goes to the maintainer.
