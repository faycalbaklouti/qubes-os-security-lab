# Proof: the Qubes OS installer starts from any disk labeled like the ISO and skips the media check on it

Finding: the initramfs of the Qubes OS installer tries the devices that have the volume label of the install ISO. For each one it mounts the device and applies its update images before it runs the media check, and the check does nothing for a filesystem other than ISO9660 or UDF. So a Btrfs volume with the ISO's label can win over the install medium in the default "Test media and install" entry, without a message. In a KVM boot with the kernel and initrd of the official `Qubes-R4.3.2-x86_64.iso`, the init of the stage2 image on such a volume ran as PID 1. With the fix, the same boot ignores the volume and starts the media check on the ISO.

| Script | Upstream file |
| --- | --- |
| `anaconda-diskroot` | [`dracut/anaconda-diskroot`][diskroot] |
| `anaconda-lib.sh` | [`dracut/anaconda-lib.sh`][lib] |

Both files come from the tag `anaconda-41.35` of `rhinstaller/anaconda`. That tag is commit `4dff289f11d954babafc8895e2c643f22d841984`. None of the 47 patches in `qubes-anaconda` touches `dracut/`. The copies in the initrd of the 4.3.2 ISO are the upstream files apart from the shebang line ([log](logs/initrd-scripts-vs-upstream.txt)).

Security grounds: the attacker is a malicious qube with write access to a disk, or a compromised earlier system on one of the machine's disks. They control a volume with the label `QUBES-R4-3-2-X86-64`, on a filesystem with long labels such as Btrfs, that holds a stage2 image and update images. The boundary is the offline installer, which runs as root before dom0 is installed, against disks that Qubes OS treats as untrusted. The patch [`0019`](https://github.com/QubesOS/qubes-anaconda/blob/388f85b243a922c3f3efd08f9a3c0d64f351eedd/0019-Do-not-mount-pre-existing-partitions-and-do-not-dete.patch) stops the installer from mounting pre-existing partitions, because a compromised previous system "may try to exploit some of the parsing code (filesystem driver etc) to survive across re-installation". The initramfs mounts the volume before that code is reached. The precondition is a disk with such a volume that is attached when the installer boots and that the installer tries before the install medium. The stray disk came first in every run here, and which device comes first depends on the machine. The default entry is affected, so nobody has to change a boot argument. I showed this in KVM with the official ISO. I didn't run a full installation, so I haven't shown what the stage2 code could do to the installed dom0.

Fix: [QubesOS/qubes-anaconda#PR_NUM](https://github.com/QubesOS/qubes-anaconda/pull/PR_NUM), for [QubesOS/qubes-issues#ISSUE_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_NUM). A GitHub search on 28 December found no earlier issue or pull request about the label. The only open pull request of qubes-anaconda is the one for `OEMDRV`, [QubesOS/qubes-anaconda#43](https://github.com/QubesOS/qubes-anaconda/pull/43). The four issues that mention `checkisomd5` don't name the label or the update images in their descriptions ([search log](logs/duplicate-search.log)).

| Item | Value |
| --- | --- |
| Base | `388f85b243a922c3f3efd08f9a3c0d64f351eedd`, the tip of `main` on 7 December 2026 and still the tip on 28 December ([log](logs/duplicate-search.log)) |
| Commit 1, the fix | `0ef76324811141245309505a62852793d0dfcb93`: the queue patch `0049-Check-the-install-medium-before-using-it.patch` (new) and one added line in `anaconda.spec.in` |
| Commit 2, the test | `a43cde01ee4bdae9276ecad35773526cb59992e0`: `tests/test-anaconda-diskroot.sh` (new, 156 lines) |
| Reviewed tree | `7687b457112df14e1465025fcea74e25ceaadca1`, both commits, unsigned |
| Change in upstream files | 4 lines added and 19 removed: 4 added and 1 removed in `anaconda-diskroot`, 18 removed in `anaconda-lib.sh` |

The patches are [0001](patches/0001-Check-the-install-medium-before-using-it.patch), [0002](patches/0002-Test-anaconda-diskroot-with-fake-devices.patch) and the queue patch [0049](patches/0049-Check-the-install-medium-before-using-it.patch). Their sha256 sums are in [SHA256SUMS](patches/SHA256SUMS). Applying 0001 and 0002 with `git am` to a clean checkout of the base gives the reviewed tree ([log](logs/patch-export-roundtrip.txt)). The tree is what was tested and reviewed. Signing the commits changes their hashes and leaves the tree as it is.

## What each piece of evidence shows

| Evidence | Shows | Does not show |
| --- | --- | --- |
| KVM boot, unpatched: [log](logs/live-kvm-before-qubes-4.3.2.log) | The initrd of the ISO mounts the Btrfs disk at 17.0 s and runs no media check. The init of the stage2 image on that disk prints its marker at 24.5 s. | A complete installation, or what the code could do to the installed system. |
| KVM boot, patched: [log](logs/live-kvm-after-qubes-4.3.2.log) | The same boot with the patched scripts warns about the Btrfs disk at 15.3 s, never mounts it, and starts `checkisomd5` on the ISO. | The end of the check. An outside timeout stopped the run at 33.4%. |
| QEMU boots: [unpatched](logs/qemu-tcg-before-unpatched.txt), [patched](logs/qemu-tcg-after-patched.txt), [no check](logs/qemu-tcg-after-patched-no-live-check.txt) | With the real `install.img` on the stray disk, the unpatched initrd applies its updates and the patched one doesn't ([details](#the-three-qemu-boots)). | Anything after the pre-pivot shell. |
| The initrd scripts: [provenance](logs/initrd-provenance.txt), [against upstream](logs/initrd-scripts-vs-upstream.txt) | The two scripts in the patched initrd are the original ones plus the queue patch. The original ones are the upstream files. | The initrd of the KVM patched boot, which its log doesn't hash. |
| Chroot test: [output](logs/chroot-test.txt), [broken variants](logs/chroot-test-mutations.txt) | 17 of 17 assertions pass. Without the fix patch the 7 about the fixed behavior fail and nothing else does. Each of 12 broken variants of the patch fails the test. | Real devices, or a real initramfs. |
| Apply and syntax checks: [log](logs/apply-and-shell-checks.txt) | The queue applies with `patch --fuzz=0` and `rpmbuild -bp`, and the new code has no new shellcheck finding. | An RPM build on Fedora, or a rebuilt ISO. |
| Next to QubesOS/qubes-anaconda#43: [log](logs/open-pr-43-coexistence.txt) | The two changes apply together in either order, and only two spec lines conflict. | A merge by the maintainers. |
| Label length: [log](logs/label-length-limits.txt) | The 19-byte label fits Btrfs and not ext4, XFS or FAT. | Other filesystems with long labels. |
| ISO contents: [log](logs/iso-contents-and-update-images.txt) | The ISO has none of `RHupdates`, `updates.img` and `product.img`, and no Qubes build step makes them. Its default entry is "Test media and install", with `rd.live.check`. | Older ISOs. |
| Duplicate search: [log](logs/duplicate-search.log) | No earlier issue or pull request about the label. | Mailing lists and forum posts. |

## The two KVM boots

Both logs are the serial console of a QEMU guest with KVM acceleration: the guest prints `Hypervisor detected: KVM`. The kernel is `6.18.51-1.qubes.fc41.x86_64`, and its arguments are `inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 rd.live.check console=ttyS0,115200n8 rd.shell=0`. These are the `inst.repo=` and `rd.live.check` of the default entry, plus a serial console and no shell. GRUB wasn't part of the run.

| | Unpatched | Patched |
| --- | --- | --- |
| Initrd | Official | Official, two scripts patched |
| `/dev/vda` | 160 MiB Btrfs disk, ISO label | Same disk |
| `/dev/sr0` | Official ISO | Same ISO |
| Btrfs mount of `/dev/vda` | At 17.0 s | None |
| Warning about `/dev/vda` | None | At 15.3 s (the text is in the log) |
| Media check | No `checkisomd5` line in the log | Starts on `/dev/sr0`, cut off at 33.4% |
| Stage2 | The init on `/dev/vda` prints its markers at 24.5 s and powers the guest off at 25.6 s | Not reached |

The warning in the patched log is `Warning: Ignoring /dev/vda: the media check (rd.live.check) only works on ISO9660 and UDF media`.

- The `/dev/sr0` of the patched boot is the official ISO. The log shows the checksum that is embedded in the ISO, and it, the fragment sums and the fragment count equal the values in the header of the official ISO ([log](logs/iso-contents-and-update-images.txt)).
- The stage2 image on `/dev/vda` is a small image, not the installer. The loop device that the initrd sets up for it has 2856 sectors, about 1.4 MiB, and its init prints marker lines. The first marker says that the init ran as PID 1. The log shows the switch to the new root just before it and a power-off just after it. The third marker line contains the word `EXT4`. That text is a string inside the test image. The mount lines of the log show the filesystem, Btrfs, and the label doesn't fit ext4. The same marker also says that update images were unpacked. That claim comes from the test image, and the QEMU boots below are the evidence for it.
- The outside timeout shows in the last line of the patched log, `terminating on signal 15 ... (timeout)`. The log doesn't give the time limit.
- The script that built the stray disk and its stage2 image isn't on this page, and neither is the QEMU command line. The setup above comes from the logs and from the notes that came with them. Those notes say the patched initrd is the official `initrd.img` with the queue patch applied to its two scripts. The log can't show that, but the warning text in it exists only in the patched script.

## The three QEMU boots

The script [`make-stray-btrfs.sh`](scripts/make-stray-btrfs.sh) builds a 1.5 GB Btrfs disk with the label `QUBES-R4-3-2-X86-64`. It holds the stage2 image of the ISO and one marker file for each of the three update sources. The script [`live-boot.py`](scripts/live-boot.py) boots the kernel and an initrd in QEMU 8.2.2 with software emulation, with the stray disk as an NVMe disk and the ISO as a USB stick. It stops at `rd.break=pre-pivot` and writes the state of the initramfs. The kernel, both initrds, the disk image and the ISO have the same sha256 before and after the runs ([hashes](logs/qemu-tcg-assets.sha256)), and the guests run with `-snapshot`.

- Unpatched initrd, with `rd.live.check`: stage2 comes from the stray disk, and `/updates` holds three markers. There is no boot error report, and the media check doesn't run.
- Patched initrd, with `rd.live.check`: stage2 comes from the ISO, and `/updates` is absent. The boot error report names the ignored NVMe disk, and the media check runs to the end.
- Patched initrd, without `rd.live.check`: stage2 comes from the stray disk, and `/updates` is absent. There is neither a boot error report nor a media check.

The patched initrd was made by unpacking the ISO's initrd, applying the queue patch to its two scripts and packing it again. No script for that step is on this page. The [provenance log](logs/initrd-provenance.txt) shows that the two scripts in it are the original ones plus the queue patch, and that nothing else in the initrd differs.

## The test

The script [`test-anaconda-diskroot.sh`](scripts/test-anaconda-diskroot.sh) is the second commit. It unpacks the `anaconda-41.35` tarball and applies the patches of the queue to a scratch tree. Then it runs the real `anaconda-diskroot` and [`fetch-updates-disk`](https://github.com/rhinstaller/anaconda/blob/4dff289f11d954babafc8895e2c643f22d841984/dracut/fetch-updates-disk) in a chroot, with stand-ins for the device tools and for dracut's library. It needs root, and a run takes about 1.6 seconds.

| Scenario | Before the patch | After the patch |
| --- | --- | --- |
| A Btrfs partition with the ISO's label is tried first, with `rd.live.check` | Its stage2 is used and its updates are unpacked, without a media check. The real medium is turned away. | The partition isn't mounted and nothing is unpacked. The boot error report says why. The medium is checked first and used. |
| A medium that fails the media check, with `rd.live.check` | Not run | The check starts, fails, and stops the boot before anything is mounted. |
| The same partition, without `rd.live.check` | Its updates are unpacked. | The partition is still used, and nothing is unpacked from it. |
| An explicit disk fetch of updates | The named `updates.img` is unpacked. | The same. |

Ten runs give the same output. Without the fix patch in the queue, the 7 assertions that need the fix fail and nothing else does. Each of 12 broken variants of the patch fails the test, and each of the 11 `after:` assertions fails under at least one of them ([log](logs/chroot-test-mutations.txt)). The last section of the [test log](logs/chroot-test.txt) runs an earlier version of the test on the same tree. That version aborted in its setup, which is why the test now saves its copy of the unpatched scripts when the fix patch isn't in the queue.

## Next to QubesOS/qubes-anaconda#43

[QubesOS/qubes-anaconda#43](https://github.com/QubesOS/qubes-anaconda/pull/43) adds `0048`. It changes [`driver-updates-genrules.sh`](https://github.com/rhinstaller/anaconda/blob/4dff289f11d954babafc8895e2c643f22d841984/dracut/driver-updates-genrules.sh) and [`kickstart-genrules.sh`](https://github.com/rhinstaller/anaconda/blob/4dff289f11d954babafc8895e2c643f22d841984/dracut/kickstart-genrules.sh), and the fix changes two other scripts, so the two apply together in either order. Both add one line after `Patch0047:` in `anaconda.spec.in`, so the second merge conflicts there. Keeping both lines gives the same tree in both orders. Then `rpmspec` parses the spec, `rpmbuild -bp` applies 49 patches, and the test passes with the patch of QubesOS/qubes-anaconda#43 in the queue ([log](logs/open-pr-43-coexistence.txt)). The fix is `0049` because `rpmspec` refuses two lines with the same patch number. If it merges first, the queue has a gap between `0047` and `0049`, which rpm accepts. The maintainers can rename on merge, as they did for [QubesOS/qubes-anaconda#41](https://github.com/QubesOS/qubes-anaconda/pull/41), whose merge commit says "Merge note: renamed patch to 0047."

## What is not shown

- A complete installation, and what the stage2 code could do to the installed dom0.
- Real hardware, and a boot through GRUB or UEFI. The guests load the kernel and the initrd directly.
- The end of the media check in the patched KVM boot. The patched QEMU boot ran it to the end.
- An RPM built on Fedora and a rebuilt ISO. `rpmbuild -bp`, which only runs `%prep`, ran on an Ubuntu host with rpm 4.18.2.
- The script and the stage2 test image of the KVM boots, and the hash of the initrd of the patched KVM boot.
- A volume on a partition of the disk that is being reinstalled. The runs used separate disks.
- A volume with its own implanted checksum. The limit of `checkisomd5` is stated, not run.

## Not changed

- The entries without `rd.live.check` check nothing: "Install Qubes OS", Troubleshooting, Rescue, kernel-latest and the OEM entries. The first labeled volume that holds a stage2 image wins, as the third QEMU arm shows.
- `checkisomd5` isn't authentication, because it compares a volume with a checksum stored in the same volume. Closing this needs a hash of `images/install.img` inside the initrd. The build can add it between the `iso-installer-lorax` and `iso-installer-mkisofs` steps of qubes-builderv2. The 4.3.2 initrd has no `sha256sum` or other tool to check it ([log](logs/initrd-tools-and-lorax-order.txt)).
- Line 22 of the `grub.cfg` on the ISO runs `search --no-floppy --set=root -l 'QUBES-R4-3-2-X86-64'` before any entry, so GRUB can pick another labeled disk before Linux starts ([log](logs/not-covered-locations.txt)). This wasn't exercised.
- A volume labeled `QUBES_OEM` makes the OEM entry the default GRUB entry, and that entry has no `rd.live.check`. The maintainers called that entry intentional on [QubesOS/qubes-issues#11406](https://github.com/QubesOS/qubes-issues/issues/11406).
- The installer installs packages and templates without signature checks: anaconda 41.35 sets `base.conf.gpgcheck = False`, and the Qubes addon installs templates with `--nogpgcheck` ([log](logs/not-covered-locations.txt)).
- A failed media check still waits 12 hours, and the service for the check treats exit status 2, an aborted check, as success. Both are upstream behavior.
- HTTP, HTTPS and FTP sources still fetch their own update images, and `inst.updates=` is unchanged.

## Reproduce

The test needs root and the tarball. From a checkout of the branch:

```sh
make get-sources FETCH_CMD='curl -fsSLo'
sudo tests/test-anaconda-diskroot.sh -v
```

The QEMU boots need the ISO and its `vmlinuz` and `initrd.img`. These commands build the stray disk and run the unpatched boot:

```sh
bash make-stray-btrfs.sh Qubes-R4.3.2-x86_64.iso stray-btrfs.img
python3 live-boot.py before initrd.img
```

The patched boots use the same script with a patched initrd, as in `python3 live-boot.py after initrd-patched.img`. The arm without `rd.live.check` adds `--no-check`. This page has no script that builds the patched initrd, and the [provenance log](logs/initrd-provenance.txt) describes it. The script looks for the kernel, the initrds, the stray disk and the ISO in its own directory, and writes the dumps there, such as `before.dump.txt`. The ISO is about 8.5 GB.

## Files

| Folder | Content |
| --- | --- |
| [`patches/`](patches/) | The two commits as `git format-patch` files, the queue patch, and `SHA256SUMS` |
| [`scripts/`](scripts/) | The test, the stray-disk builder and the QEMU boot script |
| [`logs/`](logs/) | Every log that this page links |

## Models used

<details><summary>Per-step model table</summary>

| Step | Model |
| --- | --- |
| Finding | Gemini 4 Neon, 33 replies, no fallback. It audited four repositories (qubes-builder-rpm, qubes-builder-archlinux, qubes-anaconda and qubes-core-vchan-socket) and reported this weakness among its candidates. It named ext4 or vfat for the stray volume, which can't carry a 19-byte label. |
| Triage | Gemini 4 Carbon, 28 replies, no fallback. It confirmed the weakness, rated it `sec:mid`, and removed a claim about the `QUBES_OEM` entry that the maintainers had called intentional. It asked for a review by another model family and a live KVM boot before anything was filed. It repeated the ext4 or vfat error. |
| Patch, test and commit messages, first round | Claude Sonnet 5.5 wrote all of it, in 189 replies. Claude Sonnet 5.6 opened the run with one reply, a plan and the first reads. Its next attempts ended with a provider error (HTTP 503), one on each route. |
| Review of the patch, four rounds | GPT 6.3 Astra: shrink, shrink, ship, ship, on four trees of the first round. Its first run, with a brief that told the attack story in its own words, ended with a content-policy refusal after 23 tool calls and counts as no review. The brief was rewritten in neutral terms for the four rounds. |
| Attempts that produced nothing | A reviewer agent that resolved to Claude Opus 5.6 failed with a provider error (HTTP 503) before any tool call. A review task that resolved to Claude Fable 5.2 was started by mistake and cancelled. It wrote no file, and nothing from it was used. |
| Review of the first round, another family | Gemini 4 Neon, 16 replies, no fallback: revise. The queue number collided with open QubesOS/qubes-anaconda#43, and the test aborted in its setup when the fix patch wasn't in the queue. |
| Second round of the fix | Claude Sonnet 5.5 made both changes, in 51 replies. Claude Sonnet 5.6 was tried first and ended twice with a provider error (HTTP 503), one on each route, before it sent a reply. |
| Review of the second round | Gemini 4 Neon, 13 replies, no fallback: ship, on the tree `7687b457112df14e1465025fcea74e25ceaadca1`. GPT 6.3 Astra reviewed the queue patch, whose bytes didn't change, and hasn't seen the final tree. That tree differs by the rename, one spec line and three lines in the test. |
| The two KVM boots | Not run by any of the sessions in this table. Their logs appeared in the working directory after the first round of the fix, and no transcript here contains the commands, the script or the stage2 test image. No model is credited for them. |
| This page, the issue and the PR text | Claude Sonnet 5.6 wrote the opening reply, a plan and the first reads of the writing guides. Provider errors (HTTP 503) ended its next attempts. Claude Sonnet 5.5 did the rest of the run: it read the artifacts, re-ran the chroot test, checked the upstream lines against GitHub, ran the duplicate search and wrote every file. |
| Review of the text | Gemini 4 Neon reviewed the issue, the pull request text and this page against the repository, the logs and the lane transcripts. It asked for a revision (`REVISE`): remove the pull request number placeholder from the issue and credit the text review. Claude Sonnet 5.5 applied both in a second round. |

</details>

[diskroot]: https://github.com/rhinstaller/anaconda/blob/4dff289f11d954babafc8895e2c643f22d841984/dracut/anaconda-diskroot
[lib]: https://github.com/rhinstaller/anaconda/blob/4dff289f11d954babafc8895e2c643f22d841984/dracut/anaconda-lib.sh

Written with AI assistance: Gemini 4 Neon found the bug, Gemini 4 Carbon triaged it, Claude Sonnet 5.5 wrote the code and text, no check by hand. GPT 6.3 Astra and Gemini 4 Neon reviewed the code, and Gemini 4 Neon reviewed the text.
