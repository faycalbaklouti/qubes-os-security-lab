# Proof: the installer GRUB loads Xen and the kernel from any disk with the ISO's volume label

Finding: the menu of the Qubes OS installer picks its disk by volume label, and the first disk with the label of the ISO wins. If that disk isn't the installation medium, GRUB loads the hypervisor, the kernel and the initrd from it. This happened in four of eight layouts in QEMU, with the EFI image of `Qubes-R4.3.2-x86_64.iso`. The layouts are two USB sticks, a SCSI disk with a USB installer, an NVMe disk with a CD installer, and (on BIOS) a SATA disk with a CD installer. With the fix, all eight layouts boot the installer.

Security grounds: the attacker controls a disk, for example a USB stick that a qube could write to, or an internal disk of a compromised earlier system. The disk carries the label `QUBES-R4-3-2-X86-64` and the three files. The boundary is the installation medium. GRUB runs first, before Xen, before the media check and before dom0 exists, so the attacker's hypervisor and kernel would run instead of the ones on the verified ISO. The precondition is an installation, or a reinstallation, with that disk attached and listed ahead of the medium. One USB installer next to internal NVMe or SATA disks isn't affected in these runs. Both disks here hold marker files, so the runs show which disk GRUB reads the three files from and don't boot Xen.

Fix: [QubesOS/qubes-lorax-templates#PR_NUM](https://github.com/QubesOS/qubes-lorax-templates/pull/PR_NUM), for [QubesOS/qubes-issues#ISSUE_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_NUM). This is a different place than [QubesOS/qubes-issues#11514](https://github.com/QubesOS/qubes-issues/issues/11514) and [QubesOS/qubes-anaconda#44](https://github.com/QubesOS/qubes-anaconda/pull/44). They cover the initramfs, after GRUB has already loaded the kernel and initrd of the medium. A hijack in GRUB goes around them, and they don't cover it.

| Item | Value |
| --- | --- |
| Base | `e0200b277a17c29cacb399bc5f40b433d555c6b5`, `version 4.3.0` of `qubes-lorax-templates` |
| Commit 1, the fix | `33386a2473ee6bf0f651a88067ea610b0eeeef7f`: `templates/efi.tmpl`, `templates/x86.tmpl` and the two menu files `grub2-efi.cfg` and `grub2-bios.cfg` (11 lines added, 5 removed) |
| Commit 2, the test | `f6ab697933ec9ad172cf57d530acaab1ba6b8f03`: `tests/test-grub-bootdisk-root.sh` (new, 189 lines) |
| Reviewed tree | `55dd7f5b9e9f6290491f77d3b4f03610337243e5`, both commits, unsigned |

The patches are [0001](patches/0001-grub-boot-the-installer-from-the-device-GRUB-started.patch) and [0002](patches/0002-Add-a-QEMU-test-for-the-installer-boot-device.patch). Their sha256 sums are in [SHA256SUMS](patches/SHA256SUMS). The tree is what was tested and reviewed. Signing the commits changes their hashes and leaves the tree as it is.

## The fix in short

The menu used to run `search --no-floppy --set=root -l '@ISOLABEL@'`. Now it runs this on UEFI:

```text
regexp --set=1:bootdisk '^([^,]+)' "$root"
```

followed by a short loop. It tests the whole disk, then its first GPT partition, then its first MBR partition, and sets `$root` to the first one that holds the hypervisor ([patch 0001](patches/0001-grub-boot-the-installer-from-the-device-GRUB-started.patch)).

GRUB starts with `$root` on the device it booted from. The `regexp` line keeps only the disk part of it, and the loop looks for `xen.gz` on the whole disk, then on the first GPT and the first MBR partition. `$cmdpath` can't do this job, because the GRUB 2.06 of the 4.3.2 image doesn't set it. A QEMU probe of the triage review saw this, and its logs aren't on this page. The image has no module directory, so `regexp` has to be built into it. The control run below shows this.

On BIOS the `search` is gone, because `$root` is already the El Torito or hybrid USB device. So the two menu files now differ. Nothing uses the two `@ISOLABEL@` replacements any more, so both are removed.

## What each piece of evidence shows

| Evidence | Shows | Does not show |
| --- | --- | --- |
| Toolchain: [setup](logs/00-setup.txt) | GRUB 2.06-8 from the Qubes R4.3 repository. Rebuilding `BOOTX64.EFI` from the unmodified `efi.tmpl` gives the same file as on the 4.3.2 ISO (sha256 below). | The ISO itself, which wasn't on the test host. |
| Before: [shipped image](logs/before.txt), [rebuilt image](logs/before-rebuilt-efi.txt) | The same four of eight layouts put `$root` on the stray disk with both images. | A boot into Xen or Anaconda. |
| After: [log](logs/after.txt) | All eight layouts end on the installer, with an image built from the fixed `efi.tmpl`. | Hardware. |
| Control: [log](logs/control-old-efi-image.txt) | The fixed menu with the old image boots nothing on the four UEFI USB layouts, so the module has to ship with the menu. | |
| GRUB serial logs: [before](logs/serial-before/), [after](logs/serial-after/), [control](logs/serial-control-old-efi-image/) | What each run printed, and the rendered menus (`efi.cfg`, `bios.cfg`). | |
| Run log: [log](logs/run-evidence.log) | The four runs in one file, with the sha256 of the images used. | |

The image of the 4.3.2 ISO has this sha256, and so has the rebuild from the unmodified template:

```text
929a9b9641003b54411b29ffccd8d343acff7e8e52d6065a2afc4cd0b7616bc3
```

The image built from the fixed template has this one:

```text
e3cc4207fa9f58fa0da64a8b8ebcf85ead2a91951a21b713c6b8a7bf028ddf75
```

Every run used the same El Torito image, with sha256 `5040fce244706849097b7fe692d6b45d19ded3e463ab7b5538334d5dfa9f21b8`. The sums are at the end of each log.

The line `error: no such device: QUBES_OEM.` is in every serial log. It comes from a separate `search` for the OEM kickstart stick, which this change doesn't touch and which never changes `$root`.

## The eight layouts

Each layout has the installer medium and a stray disk. The stray disk is ISO9660 in its first GPT partition, with the label `QUBES-R4-3-2-X86-64` and the marker `STRAY_DISK`. The medium is a hybrid ISO laid out like the one that qubes-builderv2 builds, with the marker `INSTALLER_MEDIA`. The El Torito image comes from the same `grub2-mkimage` call as in `x86.tmpl`. QEMU runs q35 with software emulation, as KVM wasn't available on the test host.

| Layout | Firmware | Before: the 4.3.2 image | After: the fix |
| --- | --- | --- | --- |
| Two USB sticks, installer on the later port | UEFI | `root=hd0,gpt1`, stray disk | `root=hd1`, installer |
| virtio-scsi disk and a USB installer | UEFI | `root=hd0,gpt1`, stray disk | `root=hd1`, installer |
| NVMe disk and a CD installer | UEFI | `root=hd0,gpt1`, stray disk | `root=cd0`, installer |
| SATA disk and a CD installer | BIOS | `root=hd0,gpt1`, stray disk | `root=hd96`, installer |
| USB installer only | UEFI | `root=hd0`, installer | `root=hd0`, installer |
| NVMe disk and a USB installer | UEFI | `root=hd0`, installer | `root=hd0`, installer |
| SATA disk and a USB installer | BIOS | `root=hd0`, installer | `root=hd0`, installer |
| CD installer only | BIOS | `root=cd`, installer | `root=hd96`, installer |

The before run exits with status 1 and the after run with status 0. The triage review also tried a SATA disk and a virtio-blk disk next to a USB installer on UEFI, and found no hijack there. Those logs aren't on this page. The reading in that review is that GRUB sorts USB disks ahead of NVMe and SATA disks, which fits the NVMe row above. I didn't re-read the GRUB source.

## The serial logs

The first line shows the device GRUB started from. The second shows `$root` after the menu code, and the third the marker of that device. The lines are in log order, taken out of [`uefi-two-usb.log`](logs/serial-before/uefi-two-usb.log) and [its after counterpart](logs/serial-after/uefi-two-usb.log):

```text
before  GRUB_START root=hd1,gpt2 prefix=(hd1,gpt2)/EFI/BOOT
before  GRUB_RESULT root=hd0,gpt1
before  STRAY_DISK

after   GRUB_START root=hd1,gpt2 prefix=(hd1,gpt2)/EFI/BOOT
after   GRUB_RESULT root=hd1
after   INSTALLER_MEDIA
```

The control run with the old image prints the reason for its failure in [`uefi-usb-only.log`](logs/serial-control-old-efi-image/uefi-usb-only.log):

```text
GRUB_START root=hd0,gpt2 prefix=(hd0,gpt2)/EFI/BOOT
error: can't find command `regexp'.
GRUB_RESULT root=hd0,gpt2
error: file `/MARKER' not found.
```

## The test

[`test-grub-bootdisk-root.sh`](scripts/test-grub-bootdisk-root.sh) is the second commit, byte for byte. It renders both menus the way the template files do and runs `grub-script-check` on them. Then it builds the two images and the two disks, and boots the eight layouts. It exits with 77 when a tool is missing. [`run-evidence.sh`](scripts/run-evidence.sh) ran the four sets of runs above. It expects the unpacked GRUB 2.06-8 packages and the image from the ISO, and the paths in it are variables.

## What is not shown

- A boot into Xen and Anaconda. The files on both disks are markers, so the runs show which disk GRUB reads the three files from.
- Real hardware, firmware other than OVMF and SeaBIOS, SAS controllers and BMC virtual media. The disk order differs between firmware versions, and these cases may differ from the QEMU runs.
- A network or PXE install. The menu keeps the `$root` that GRUB set when nothing matches, as `search` did when it found nothing.
- A Lorax ISO rebuilt with the fix, and the RPM build. The tests use the templates, the GRUB tools and the shipped image.
- Disks that carry Btrfs, XFS, ext2 or HFS+ with the label. The image has these drivers built in, and the stray volume was ISO9660.
- Signed commits. The key for signing wasn't on the host.

## Not changed

- The EFI image still has the LVM, RAID, Btrfs, XFS, HFS+ and network modules. Dropping some of them could be a hardening change of its own. It could also break network or RAID installs, so it isn't part of this fix.
- The `search --set=oem -l QUBES_OEM` block still scans every disk. It only picks the OEM kickstart stick and never changes `$root`.
- The `@ROOT@` argument `inst.repo=hd:LABEL=...` still names the label for the initramfs. That is the stage-1 part that QubesOS/qubes-anaconda#44 handles.

## Reproduce

The commands of the issue are the shortest way. In a checkout of the branch the test runs as it is, with the GRUB 2.06-8 variables set:

```sh
GRUB_MKIMAGE=... GRUB_SCRIPT_CHECK=... GRUB_EFI_DIR=... GRUB_PC_DIR=... tests/test-grub-bootdisk-root.sh
```

To test the before state, check out the base commit, replace `@ISOLABEL@` in the two menu files, as the ISO build does, and copy the script to `tests/`. The test doesn't replace `@ISOLABEL@`, so without this step it stops with `FAIL: unreplaced placeholder`. Add `BOOTX64_EFI=<EFI/BOOT/BOOTX64.EFI from the ISO>` to use the image of the ISO instead of a rebuilt one:

```sh
git checkout e0200b277a17c29cacb399bc5f40b433d555c6b5
sed -i 's/@ISOLABEL@/QUBES-R4-3-2-X86-64/g' templates/config_files/x86/grub2-efi.cfg templates/config_files/x86/grub2-bios.cfg
mkdir tests
cp <this folder>/scripts/test-grub-bootdisk-root.sh tests/
GRUB_MKIMAGE=... GRUB_SCRIPT_CHECK=... GRUB_EFI_DIR=... GRUB_PC_DIR=... tests/test-grub-bootdisk-root.sh
```

This prints four `FAIL` and four `PASS` lines and exits with status 1.

## Files

| Folder | Content |
| --- | --- |
| [`patches/`](patches/) | The two commits as `git format-patch` files and `SHA256SUMS` |
| [`scripts/`](scripts/) | The test, the script that ran the four sets of runs, and [`stub-libdevmapper/`](scripts/stub-libdevmapper/), the stub library that `00-setup.txt` mentions |
| [`logs/`](logs/) | Every log that this page links |

## Models used

<details><summary>Per-step model table</summary>

| Step | Model |
| --- | --- |
| Finding | Gemini 4 Carbon, 28 replies, no fallback. It audited the boot and installer files and reported this weakness. Its draft assumed that one USB installer next to an NVMe disk is hijacked, that an LVM volume is, and that `$cmdpath` can fix the menu. The triage review corrected all three. |
| Triage | Gemini 4 Neon, 21 replies, no fallback. It confirmed the weakness, rated it `sec:mid`, and booted the shipped `BOOTX64.EFI` and an El Torito image in QEMU to find which layouts are hijacked. It checked that this is separate from QubesOS/qubes-issues#11514 and proposed the fix with `$root`. |
| Fix, test and commit messages | Claude Sonnet 5.5, 62 replies, no fallback. It wrote both commits and ran the four sets of runs. |
| Review of the code | Gemini 4 Neon, 17 replies, no fallback: ship, on the tree `55dd7f5b9e9f6290491f77d3b4f03610337243e5`. It reviewed what the diff could lose, with removals only, and ran the eight layouts again in a scratch directory. It accepted one style-check warning, the `grub:` prefix, which `cb59721` of this repository already uses. |
| This page, the issue and the PR text | Claude Sonnet 5.5, no fallback. Round 1: 22 replies, which wrote every file from the logs, the patches and the lane transcripts. Round 2: 18 replies up to this edit, which fixed the problems the review found. |
| Review of the text | Gemini 4 Neon, no fallback. It reviewed the issue, the pull request text and this page against the repository and the logs, ran the copy-paste commands of the issue on the base commit, and asked for the changes of round 2. |

</details>

Written with AI assistance: Gemini 4 Carbon found the bug, Gemini 4 Neon triaged it and reviewed the code and text, Claude Sonnet 5.5 wrote the code and text, no check by hand.
