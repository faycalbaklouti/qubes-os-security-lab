# REV-255-UKI: revision of QubesOS/qubes-core-admin-linux#255 for the no-hostonly (signed UKI) initramfs

14 Dec 2026, lane REV-255-UKI, written and tested by Claude Opus 5.5 (no refusals). Nothing was posted on GitHub, mailing lists or Matrix. Queue item: `JUDGE-QUEUE/items/REV-255-UKI-revision.json` (kind `pr-revision`, not before 2026-12-14T20:46:00Z).

## What marmarek asked

On #255 (head `696df560`, hostonly copy of `/etc/lvm/devices/system.devices`), 2026-12-13T20:45:39Z: the hostonly copy "might work as a temporary solution, but for the signed UKI build the no-hostonly mode should also be fully functional. I guess that means providing list of devices for LVM via cmdline." The PR was still unchanged at the end of this lane: open, head `696df560`, that one comment, no reviews (GitHub API read at the end of the run).

## What I found

- The signed UKI is built by QubesOS/qubes-vmm-xen-unified (main `72758f9`): its spec runs `dracut --no-hostonly` on the build host, embeds an empty `[global]` Xen config with this repo's `uki-generate`, and signs the result. `25_unified_xen_linux` chainloads it from GRUB with `GRUB_CMDLINE_LINUX` as dom0's command line. Host-specific data can only reach that initramfs through the command line (`logs/03-read-xen-unified.txt`).
- Upstream dracut (103-4 in dom0, and dracut-ng main through its 2026-08-25 lvm commits) never copies the devices file; a no-hostonly image has no `lvm.conf` either, and `lvm_scan` builds a filter that accepts every PV it saw (`logs/05-dom0-facts.txt`; dracut-ng main read through the GitHub API in this lane).
- lvm2 2.03.25 is built with `use_devicesfile=1`, so a devices file written in the initramfs is honoured without an `lvm.conf` (`logs/05-dom0-facts.txt`).
- A devices-file entry with a PVID is not safe in a generic initramfs. Without a matching `HOSTNAME`/`PRODUCT_UUID` line, LVM's device-ID refresh searches every device for the PVID of an entry whose device is missing and rebinds the entry. Before the passphrase, dom0's own PV is missing. Shown with LVM 2.03.25 in dom0 (scratch loop device and scratch devices files, `system.devices` hash unchanged): with a PVID, `Devices file PVID n3Q5… has new device ID loop_file … from /dev/loop0`, and `pvs` lists the loop device; without one, nothing (`raw-aws3/logs/arms-dom0.txt`, step `refreshcheck.sh`; lvm2 `device_id.c` v2_03_25). The hostonly copy keeps its PVIDs safely, because the hostonly initramfs has `/etc/hostname` = `dom0`, matching `HOSTNAME=dom0` (`logs/05-dom0-facts.txt`).

## The revision (decisions and why)

One new commit `7f5491d4` (tree `ef5f7d51`) on top of `696df560`, author and committer `faycalbaklouti <133955468+…>`, unsigned. The hostonly commit stays as it is. Files: `dracut/modules.d/90qubes-udev/module-setup.sh`, new `dracut/modules.d/90qubes-udev/qubes-lvm-devices.sh` (`planned/0002-…patch`, `planned/pr255-full-diff-after-revision.diff`).

- Interface `rd.qubes.lvm_device=<IDTYPE>:<PART>:<IDNAME>`, repeated per PV. I chose the `rd.qubes.*` namespace because this is Qubes' own module, next to `rd.qubes.hide_pci`/`dom0_usb`. The fields are LVM's own devices-file fields, so dom0 and the initramfs use the same IDs. The free-form IDNAME goes last because LVM allows `:` in it; `PART` comes before it, empty for whole devices, like dracut's own `ip=` fields.
- The cmdline hook writes the initramfs devices file from these entries with no PVID (see above), and overrides a copied file.
- Generator: a `cmdline()` function, so the standard `dracut --print-cmdline` prints the options next to `rd.luks.uuid=`/`rd.lvm.lv=`. It only covers the PVs of the volume groups the host boots from: those are what the initramfs needs, and dom0's command line is capped at 1024 bytes. It is all or none: it prints nothing, with a warning, for `devname` IDs or a LUKS mapping not named `luks-<UUID>` (the name a no-hostonly initramfs gives it), because a partial list would make the root VG incomplete.
- Not implemented, asked instead (rule 7e): who writes the option into the command line (installer next to `rd.luks.uuid=`, or `25_unified_xen_linux` from `dracut --print-cmdline`). The question is in the PR body and in `planned/reply-255.md`.
- Static checks: `bash -n`, `sh -n`, shellcheck clean except dracut-provided variables (SC2154) and the dracut-lib include note (SC1091) (`proof/…/logs/shellcheck.txt`).

## Proof

Published: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1c1f4a9e97283b7e9cc4133bd7c507c0edddedc1/proofs/QubesOS__qubes-core-admin-linux__255-uki/README.md (tracker `1c1f4a9e`, secret scans passed). Local copy: `proof/QubesOS__qubes-core-admin-linux__255-uki/`.

Private nested Qubes OS 4.3.2 lab on aws3 (KSM on at L0), Xen 4.19.6-7, kernel 6.18.66-2, dracut 103-4, lvm2 2.03.25-4. RPMs: stock signed `4.3.26-1`, `4.3.26-1.1.r255` (both commits), `4.3.26-1.2.r255rev` (both reverted; `git diff v4.3.26` empty) (`proof/…/logs/20-build.txt`, `21-build-rpms.txt`). A second disk carries an unencrypted `qubes_dom0` VG with a test `/sbin/init` (`44c-mk-testdisk-host-osrelease.txt`).

| Arm | initramfs | Root that booted |
|---|---|---|
| U1 / U2 / U3 | no-hostonly, the exact initramfs from each unified image (`.ramdisk` byte-compared), stock / patched / reverted | second disk / dom0 / second disk |
| H1 / H2 / H3 / H4 | hostonly stock / patched without option / patched with option / reverted | second disk / dom0 / dom0 / second disk |

The regression list all passed: R1, R2, R4 normal boots with and without the option; a qube start; a second LVM pool disk added later, with a qube on it (R3, R7); the upgraded-layout parts (R5); and a fresh R4.3.2 Btrfs install in a separate lab (`64-btrfs-results.txt`). All 20 boots as expected (`proof/…/logs/arms-summary.txt`).

Difference from the ask: the unified image itself was not booted under UEFI. In this nested lab OVMF's ACPI NVS at 0x800000-0x8fffff overlaps the PV dom0 kernel's load range (`Xen hypervisor allocated kernel memory conflicts with E820 map`), so dom0 stops before the initramfs. The UKI's own initramfs was booted under BIOS with the same command line instead (`proof/…/README.md`, "Why not under UEFI"; `logs/earlier-attempts/`).

## For the orchestrator

- Not a new finding, nothing to file: `25_unified_xen_linux` chainloads the image from `/boot/uki-xen-signed*` on `GRUB_DEVICE_BOOT` (ext4 by default), and Xen 4.19.6's EFI loader then stops with `Couldn't obtain the File System Protocol Interface` (`proof/…/logs/earlier-attempts/arm-U1-uki-stock-attempt1-*`). Upstream Xen already fixed exactly this in xen-project/xen@880e40b187aa (2026-05-28, "xen/efi: Fix boot from a device without a file system", suggested and acked by marmarek). stable-4.19 has no backport (`logs/06-duplicate-checks.txt`). The PR body says so in one sentence. EXP-U42 (UEFI lane, told to read this dir first) should start from this.
- The judge still owes the clarity review, the maintainer-view review and the priority check (title in `planned/pr-title.txt` keeps `[sec:mid]`).
- Lab resources removed: labs `r255` (4.3 GB) and `r255b` (13 GB) deleted, the 8.4 GB ISO and the build artifacts removed, no nbd/LUKS mappings left (`raw-aws3/logs/90-cleanup.txt`). What remains on aws3: 14 MB of scripts and logs in `/srv/qubes-lab/runs/REV-255-UKI`.

## Duplicate check (standing rule of 14 Dec)

Raw output: `logs/06-duplicate-checks.txt` (GitHub REST search incl. closed and merged items, timelines, queue and lane greps, ACTIONS.md).

- The revision updates our own open PR, which is what the rule asks for. #255 is the only PR or issue proposing this anywhere I searched: QubesOS, dracut-ng/dracut, dracutdevs/dracut, lvmteam/lvm2. Its timeline links only our qubes-issues#11407. We have not replied to marmarek yet (ACTIONS.md, PR comments).
- No other queue item or lane plans a reply or edit on #255. SEC-GROUNDS-20261214 left it as is, and COMMENTS-20261214 skipped it for this lane. No other queued core-admin-linux item touches dracut.
- Related, not duplicates: QubesOS/qubes-dist-upgrade#26 (ours) fixes the stray devices-file entry the upgraded-layout test emulates. The body now links it in that sentence. qubes-issues#11413 (ours, Btrfs) is not linked, because #255 doesn't touch Btrfs roots.
- dracut-ng/dracut#2911 (open, someone else) separates host config files from hostonly. It doesn't copy the devices file, and it can't reach an image built on the build host, so it doesn't replace this fix. Worth knowing for the maintainer-view review.
- Lore was not searched: its Anubis bot check answers scripts with 403, and I didn't get around it. This lane plans no mail.
- Two edits to `planned/pr-body.md` came out of this check: the qubes-dist-upgrade#26 link and the Xen sentence. The body is now 40,002 bytes. The commits and the reply are unchanged.

## Files in this lane dir

- `planned/`: `push.md` (procedure), `pr-title.txt`, `pr-body.md` (40,002 bytes, traces from the tracker at `1c1f4a9e`), `reply-255.md`, `rev255-uki.bundle`, the patch and the full diff.
- `proof/QubesOS__qubes-core-admin-linux__255-uki/`: the published proof folder.
- `raw-aws3/`: every raw log and script from the run, unscrubbed (not public).
- `logs/`: the source reads from the start of the lane, the dom0 facts (`05-dom0-facts.txt`) and the duplicate checks (`06-duplicate-checks.txt`).
- `judge-item-REV-255-UKI-revision.json`: a copy of the queue manifest.
