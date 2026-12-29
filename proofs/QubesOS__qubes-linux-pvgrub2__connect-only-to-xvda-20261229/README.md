# Proof: pvgrub2 boots from a block device assigned from another qube

Finding: the Xen GRUB that Qubes OS ships for in-qube kernels connects to every virtual disk of the qube and searches all of them for the boot configuration. A block device that another qube provides shows up as `xvdi`. If it holds a `/boot/grub/grub.cfg`, GRUB reads and runs it instead of the file on the qube's own disk, also when the device is read-only. On Qubes OS 4.3.2 the stock `pvgrub2-pvh` did this. With the fix, the patched binary ignored the device and booted the qube's own kernel.

Links: [QubesOS/qubes-issues#ISSUE_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_NUM) and the fix [QubesOS/qubes-linux-pvgrub2#PR_NUM](https://github.com/QubesOS/qubes-linux-pvgrub2/pull/PR_NUM).

Security grounds: the attacker is a malicious qube that provides a block device, such as the USB qube. They control the contents of the device. The boundary is the one between that backend qube and the qube that receives the device. GRUB starts before the kernel and treats the device like the qube's own disk. The precondition is a qube that boots with `pvgrub2` or `pvgrub2-pvh` from the optional dom0 package. The device must be assigned with `--required` or `--persistent`. I showed on Qubes OS 4.3.2 that GRUB read and ran the `grub.cfg` of the device. I didn't boot a kernel from it.

| Item | Value |
| --- | --- |
| Base | `b39598f0530ec1d2d956f61e12eb8a68b259d067`, the tip of `main` on 29 December ([log](logs/duplicate-search.log)) |
| The PR, one commit | `f1da8d9d581a2c9a0e1f26a14342333bd9c65c29`: the queue patch `0301-kern-xen-Connect-only-to-xvda.patch` (new) and one added line in `grub2-xen.spec`, unsigned |
| Tree of the PR | `41155361a4c736a7103cfd2fc02b61f1b896c05e` |

The patch is [0001](patches/0001-Connect-pvgrub2-only-to-xvda.patch), and its sum is in [SHA256SUMS](patches/SHA256SUMS). Applying it with `git am` to a clean checkout of the base gives the tree above ([log](logs/build-verification.log)). The builds used the patch and the spec line on top of the unchanged package. Signing the commit changes its hash and leaves the tree as it is.

The layout script [`scripts/emu-search.sh`](scripts/emu-search.sh) is not in the PR. A first version of the PR carried it as a second commit. The review of the code found that it can't fail without the fix, so I dropped it, and it stays here as supporting proof.

## What the patch does

Qubes OS attaches the qube's own disk as `xvda`, and assigned devices start at `xvdi`. The fix skips every virtual disk except `xvda` (device ID 51712) when the Xen disk driver of GRUB lists them. GRUB then never grants pages to the other backends and reads nothing from them. `grub-xen.cfg` is unchanged. GRUB no longer sees `xvdb` and `xvdc` either.

## Live runs on Qubes OS 4.3.2

Both runs used the same setup. A Fedora 44 qube, `victim` here, booted with the kernel set to `pvgrub2-pvh`. A second qube, `usb-backend` here, provided a loop device backed by a disk image, and that device was assigned to the first qube. I didn't keep the commands that built the setup, so the logs hold the output only. The logs don't print the assignment options, so the read-only setting rests on my setup notes.

Versions and state, from the start of [`live-before-qubes-4.3.2.log`](logs/live-before-qubes-4.3.2.log):

```text
=== ENVIRONMENT ===
Qubes release 4.3.2 (R4.3)
grub2-xen-pvh-2.12-4.fc41.x86_64
qubes-core-dom0-4.3.51-1.fc41.noarch
xen-hypervisor-4.19.5-2.fc41.x86_64
```

Page merging between qubes was off in dom0 for both runs, as recorded in each log's environment block. The block of the first log goes on with the loop device `/dev/loop1` that `usb-backend` provided.

Before, with the stock `pvgrub2-pvh`, the decisive lines of the console log:

```text
[2026-12-29 00:05:27] /boot/xen/pvboot-x86_64.elf.
[2026-12-29 00:05:27] Reading (xen/xvdi/boot/grub/grub.cfg
[2026-12-29 00:05:27] .[H.[J.[1;1H.[1;42H      [ grub.cfg  60B  100%  1.27B/s ].[1;1HLIVE_PVGRUB2_XVDI_HIJACK_BEFORE root=xen/xvdi
[2026-12-29 00:05:27] (memdisk) (proc) (xen/xvda) (xen/xvda,gpt3) (xen/xvda,gpt2) (xen/xvda,gpt1) (xe
[2026-12-29 00:05:27] n/xvdb) (xen/xvdc) (xen/xvdi) 
```

After, with the `grub-i386-xen_pvh` binary of the patched build, the decisive lines of [`live-after-qubes-4.3.2.log`](logs/live-after-qubes-4.3.2.log). The binary has the sha256 `7fddfebb6ed563015152563f1f89547d4ac798f98267726533ec14dc4f3e7adf`, the same as the built artifact below:

```text
[2026-12-29 00:10:40] error: ../../grub-core/commands/search.c:472:no such device:
[2026-12-29 00:10:40] /boot/grub/grub.cfg.
[2026-12-29 00:10:40] Reading (xen/xvda,gpt3/boot/grub2/grub.cfg
[2026-12-29 00:10:40] .[5;33H      [ grub.cfg  13.15KiB  100%  218.95KiB/s ].[5;1H.[H.[J.[1;1H  Booting `Fedora Linux 44 (Forty Four)'
[2026-12-29 00:10:40] Loading Linux 7.2.5-200.fc44.x86_64 ...
[2026-12-29 00:10:59] [    0.000000] Command line: BOOT_IMAGE=/boot/vmlinuz-7.2.5-200.fc44.x86_64 root=/dev/mapper/dmroot ro root=/dev/mapper/dmroot console=tty0 console=hvc0 swiotlb=8192 noresume clocksource=tsc xen_privcmd.unrestricted
[2026-12-29 00:10:59] [    6.186166] Booting paravirtualized kernel on Xen PVH
```

Both runs end with `Cannot connect to qrexec agent for 20 seconds`. The test qube has no qrexec agent, so I read this as unrelated to the patch.

## What each piece of evidence shows

| Evidence | Shows | Does not show |
| --- | --- | --- |
| Live boot, stock binary: [log](logs/live-before-qubes-4.3.2.log) | GRUB lists `(xen/xvdi)` and runs the `grub.cfg` of the assigned device. | A kernel loaded from the device, or a qube other than Fedora 44. |
| Live boot, patched binary: [log](logs/live-after-qubes-4.3.2.log) | GRUB reads the `grub.cfg` on the third partition of `xvda` and boots Linux 7.2.5-200.fc44. This is also the regression check. | The boot to the end, because the log stops early in the start of the kernel. |
| `grub2-emu` layout script, in the proof folder only: [log](logs/test-before-after.log) | `grub-xen.cfg` boots from five layouts of `xvda` on both trees. | A difference between the trees, because `grub2-emu` doesn't model the Xen disk driver. |
| Built binaries: [log](logs/build-verification.log) | The debug string `ignoring virtual disk` is in both patched binaries and in neither unpatched one. | Behaviour of the `pvgrub2` binary in PV mode. |
| `rpmbuild -bp`: [log](logs/rpmbuild-bp.log) | The queue applies, `0301` included, with `patch --fuzz=0`. | An installed package, or a Qubes Builder run. |
| Duplicate search: [log](logs/duplicate-search.log) | No issue about a block device from another qube among the first 30 hits for `pvgrub2` and for `pvgrub` in qubes-issues. The only open pull request of the package is about `grub-mkconfig_lib`. | Hits past the first 30, or the mailing lists. |

## Caveats

- Only the `pvgrub2-pvh` binary was booted. The `pvgrub2` binary for PV mode was built and checked for the new string.
- LVM and RAID on `xvda` were not tested. The commit message says they work as before, from reading the GRUB sources.
- The `grub2-emu` layout script does not fail without the fix, so the PR doesn't carry it. It checks that the five supported layouts still boot, and the live run and the string check tell the trees apart.
- The setup commands of the live runs were not saved. The commands in the issue are the standard forms and were not re-run as typed.
- From reading `qubes-core-admin`, a device assigned without `--required` is attached after the qube has started. I expect it doesn't reach GRUB and didn't test it.
- The shipped GRUB 2.12-4 build also lacks the 2025 filesystem fixes in `qubes-grub2` (patches 0289 to 0362). This fix doesn't address them.

## Artifacts

```text
fd11d4027fc204a9c8a5548a4af29e1aa96ec2613bb6c9cf7a4b35c2074f7909  grub-i386-xen_pvh-before.bin
7fddfebb6ed563015152563f1f89547d4ac798f98267726533ec14dc4f3e7adf  grub-i386-xen_pvh-after.bin
662f8c3580885b706d6063adf98f696891f7199fca07573e24e28c5fab3aad7f  grub-x86_64-xen-before.bin
4dd15838845540c1580dddf2f49b6453aecac564def0ec0e0464c6841b820f83  grub-x86_64-xen-after.bin
1457e964222c536ddafafc9bd2ce8f758d734934b64263b6e6a41661eb315fc4  scripts/emu-search.sh
a7e16d758980c65359a4577a6cd873ea9c6ac09e0ed41d012b6d91c838f47a00  patches/0001-Connect-pvgrub2-only-to-xvda.patch
```

The four binaries came from `rpmbuild -bb` of `grub2-xen.spec` in a Fedora 41 container, before and after the patch. This page doesn't host them.

## Reproduce the layout script

The script needs `grub2-emu` 2.12 or newer and the e2fsprogs, util-linux and tar packages. It reads `grub-xen.cfg` from two directories above its own, so copy it into a checkout of the package first:

```sh
mkdir -p tests/xvda-only
cp scripts/emu-search.sh tests/xvda-only/
bash tests/xvda-only/emu-search.sh
```

## Files

| Folder | Content |
| --- | --- |
| [`patches/`](patches/) | The commit of the PR as a `git format-patch` file, and `SHA256SUMS` |
| [`scripts/`](scripts/) | The layout script, which is not part of the PR |
| [`logs/`](logs/) | Every log that this page links |

## Models used

<details><summary>Per-step model table</summary>

| Step | Model |
| --- | --- |
| Finding | Gemini 4 Carbon, no fallback. It audited the boot and installer code of several repositories and reported this weakness among its candidates. It had only run a script check and a model of the search order. |
| Triage | Gemini 4 Neon, no fallback. It checked the finding against the sources, rated it `sec:mid`, and asked for a live Xen boot before anything was filed. |
| Fix and commit message | Claude Sonnet 5.5 wrote both, in two rounds. The first round wrote the patch and built the binaries. The second ran the layout script on both trees and added it as a second commit, which the review later removed. |
| Review of the code | Gemini 4 Neon reviewed the two-commit tree, found the patch and spec line right, and asked to drop the second commit, the layout script, because it can't fail without the fix. I dropped it. A final removal-only shape sign-off by Gemini 4 Neon on the tree `41155361a4c736a7103cfd2fc02b61f1b896c05e` of the single commit followed. |
| The two live runs | Not run by any session in this table. Their logs came from a separate run, and no transcript here has the commands. No model is credited for them. |
| This page, the issue and the PR text | Claude Sonnet 5.5 read the logs, the sources and the lane transcripts, ran the duplicate search and wrote every file. |
| Review of the text | Gemini 4 Neon reviews the issue, the pull request text and this page against the repository, the logs and the lane transcripts. |

</details>

Written with AI assistance: Gemini 4 Carbon found the bug, Gemini 4 Neon triaged it and reviewed the code and text, Claude Sonnet 5.5 wrote the code and text, no check by hand.
