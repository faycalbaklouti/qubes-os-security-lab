# OpenBSD template, tester drop 1: `syspatch` lists no installed patch

The shipped template records no installed OpenBSD patch, and 35 are listed as missing. The template's update service installed all 35 in both runs that tried it. The logs here are the evidence behind the advisory [OpenBSD 8.0 template for Qubes OS, tester drops 1 and 2: the base system ships without OpenBSD's security patches](../../advisories/04-community-projects/01-MEDIUM-qubes-bsd-guests-openbsd-drop1-base-errata.md).

No exploit was written or run. The missing patches are OpenBSD's published errata for 8.0. Tester drop 2 has the same state in its image, which the [drop 2 check](../Nio692001__qubes-bsd-guests__openbsd-drop2-image-check/README.md) read without booting it.

## Setup

| | |
|---|---|
| Release | [`openbsd-drop1`](https://github.com/Nio692001/qubes-bsd-guests/releases/tag/openbsd-drop1), source commit `2394eb61` |
| Package | `qubes-template-openbsd-8-8.0.1-1`, full hash below |
| First run | Qubes OS 4.3.2 in a KVM virtual machine. dom0 has `qubes-core-dom0-4.3.53`, `qubes-core-admin-client-4.3.36`, Xen 4.19.6-7 and kernel 6.18.64-1. |
| Second run, virtualized | Qubes OS 4.3.2 in a KVM virtual machine with 10 CPUs and 24 GB of memory. Same Qubes packages, kernel 6.18.66-2. |
| Second run, bare metal | Qubes OS 4.3.2 on real hardware with 6 CPUs and 32 GB of memory. Same packages as the virtualized system. Qubes there have no network. |
| File comparison | GNU objdump 2.42 on an Ubuntu host |

```text
commit   2394eb61fc8ed344264e222c86eb3087f40e5c7c
sha256   5feb8e4c491346dbd261d2f4c8e7fa98def5fc6612b9ffdd3ed6732725e490e2  qubes-template-openbsd-8-8.0.1-1.noarch.rpm
```

KSM was on at the KVM hosts, so boot and update times from the two virtualized systems are not representative. The logs don't record that setting. KSM was off on bare metal (`ksm_run=0` in the log), where a boot of the template took 25 seconds.

A second run checked the first run's findings on other systems. Whether dom0 had the newest packages from the `security-testing` repository was not verified in either run.

## What each log shows

"Live" means a running Qubes OS system, and "image" the shipped root image read without booting.

| Claim | Log, and kind of observation |
|---|---|
| `/var/syspatch` is empty in the image, and all 785 files in the base program and library directories have a modification date of 2026-10-07. | [first-run-02-image-inspection.log](logs/first-run-02-image-inspection.log), section "base patches recorded in the image". Image. |
| The build record of the kernel package names 26 kernel errata, up to 035. | The same log, section "kernels". Image. The record is the project's own, and the audit did not check the kernel binary against it. |
| A fresh template has 0 patches installed and 35 missing. | [second-run-05-full-update.log](logs/second-run-05-full-update.log). Live, virtualized. |
| On bare metal, 0 installed patches and an empty `/var/syspatch`. | [second-run-04-bare-metal.log](logs/second-run-04-bare-metal.log), test 2. Live, bare metal. |
| The first run saw the same, 0 before and 35 after. | [first-run-16-update.log](logs/first-run-16-update.log). Live, virtualized. |
| OpenBSD labels seven of the nine patches outside the kernel "SECURITY FIX". | [openbsd-errata80.txt](logs/openbsd-errata80.txt). OpenBSD's errata list as fetched on 14 December 2026. |
| Erratum 015 changes one bound in the resolver function `unpack_dname()`. | [openbsd-erratum-015-patch.txt](logs/openbsd-erratum-015-patch.txt). OpenBSD's patch as published. |
| The shipped libc compares against `0x402` there, the libc in OpenBSD's archive against `0x100`. | [second-run-02-file-comparison.log](logs/second-run-02-file-comparison.log). File comparison. |
| The update service installed 35 patches, and `syspatch -c` listed none afterwards. | [second-run-05-full-update.log](logs/second-run-05-full-update.log). Live, virtualized. |
| After the update, libz, libXpm, libX11 and Xorg have the hashes of the files in OpenBSD's archives. | The two logs above. Live hashes beside file hashes. |
| Started right after boot, the update service failed with exit code 24. | [second-run-03-update-right-after-boot.log](logs/second-run-03-update-right-after-boot.log). Live, virtualized. |
| Three GUI helpers are static, and their hashes are the same before and after the update. | The file comparison log and the full update log. File inspection and live hashes. |
| Two of the helpers carry the resolver function with the `0x402` bound. | The file comparison log. File comparison. |
| A qube made from the updated template starts. | [first-run-20-qube-from-updated-template.log](logs/first-run-20-qube-from-updated-template.log). Live, virtualized. |
| dom0 had no `updates-available` flag for the template until the script ran the notify script by hand. | The full update log and the first run's update log. Live, virtualized. |
| The release key signed the checksum list, the repository metadata and the package. | [first-run-01-release-verify.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/logs/first-run-01-release-verify.log), with the full commands in [its script](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/scripts/first-run-verify-release.sh). [second-run-01-release-signatures.log](logs/second-run-01-release-signatures.log) repeats the signature checks without printing its commands. |

## How to reproduce

Download `qubes-template-openbsd-8-8.0.1-1.noarch.rpm` and the release key from the drop 1 release and check the package against the hash above. Then install it on a test system, in dom0, as the second run did on bare metal:

```sh
qvm-template --keyring RPM-GPG-KEY-qubes-bsd-guests install --name openbsd-8 qubes-template-openbsd-8-8.0.1-1.noarch.rpm
```

On its virtualized system the second run added `--skip-start`. It then set the memory and the maximum memory to 2048 MB, the start-up limit to 600 seconds and the `qrexec` feature to 1, and started the template with `qvm-start`. The first run installed from the project's repository with `qvm-template install openbsd-8` on 14 December 2026, before drop 2 existed. Start the template, and use the check in the [workaround of the advisory](../../advisories/04-community-projects/01-MEDIUM-qubes-bsd-guests-openbsd-drop1-base-errata.md#workaround) to wait until it has its updates proxy and the kernel relink is no longer running. Then, in dom0:

```sh
qvm-run -p -u root openbsd-8 'syspatch -l | wc -l; ls /var/syspatch | wc -l'
qvm-run -p -u root openbsd-8 '. /usr/local/libexec/qubes/qubes-update-env; syspatch -c'
qvm-run -p -u root openbsd-8 /etc/qubes-rpc/qubes.InstallUpdatesGUI
qvm-run -p -u root openbsd-8 'syspatch -l | wc -l'
qvm-run -p -u root openbsd-8 '. /usr/local/libexec/qubes/qubes-update-env; syspatch -c'
```

The scripts of both runs are kept as they ran on throwaway test systems. Don't run them on a system you use: they install, start and remove qubes with fixed names, `openbsd-8` among them. They are in the `scripts` directory of the [folder of checks that held](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/README.md):

- `first-run-inspect-image.sh` reads the image.
- `first-run-update.sh` is the first run's update.
- `second-run-full-update.sh` is the before and after run shown below.
- `second-run-update-right-after-boot.sh` is the attempt that failed.
- `second-run-bare-metal.sh` is the bare-metal run.

## Before and after

From the second run on the virtualized system. The update ran for 113 seconds and ended with exit code 0. `syspatch -l` lists the installed patches and `syspatch -c` the missing ones. OpenBSD records installed patches in `/var/syspatch`.

| Check | As shipped | After the update |
|---|---|---|
| installed patches | 0 | 35 |
| missing patches | 35 | 0 |
| update flag in dom0 | not set | cleared |

The flag was not set as shipped. The script then ran the template's notify script by hand, which set the flag to `1`, and the update cleared it. `/var/syspatch` held no entry as shipped, and the log does not list it after the update.

The file hashes as shipped:

```text
SHA256 (/usr/lib/libz.so.7.2) = 2e31a93681362b560f789a605bbc0e64a512ccccdfff0b28f7a8cf881d5b8b67
SHA256 (/usr/X11R6/lib/libXpm.so.10.0) = 3a7904185606cdb32a74240afcc6c6c5234523f83419c25b98c268c183c2d416
SHA256 (/usr/X11R6/lib/libX11.so.19.0) = 97a716400e2bf438d4ac8dff9df905bf3265a02706f4f6d733666434df3092a4
SHA256 (/usr/X11R6/bin/Xorg) = dc8edd6c700bd0a4bf1edd3c68bd6060513654494ad56ff16070e0a45033c0bf
SHA256 (/usr/local/libexec/qubes/qubes-img-rgba) = ec53fe3ef5f470f7d4b3e425238e271e39d6401af3a0a1ca09d9e95e23564446
SHA256 (/usr/local/libexec/qubes/qubes-set-monitor-layout) = ff659b9ca5a3ff6948d3098900ff65d55587c014f37eee074cb4f10cdbe3545d
SHA256 (/usr/local/libexec/qubes/qgui-xwin) = 464e2b037ac9f8c354f932fc2de4eea5fd4cc5ea5af5c981cbc63a9953dca7d1
```

And after the update:

```text
SHA256 (/usr/lib/libz.so.7.2) = 4ec3a37d702ad9907467659d27bce472c53ec41c6b43d5d129877d3d1e48faed
SHA256 (/usr/X11R6/lib/libXpm.so.10.0) = 5f74302e535b04302b65dcaff1e7cea46818cd46b1ddc0d21bb662d6de302aeb
SHA256 (/usr/X11R6/lib/libX11.so.19.0) = 7c36aea15c3055796ffa5b5876c1e981331b037d9b9fe48f6f74e71b6f32eecf
SHA256 (/usr/X11R6/bin/Xorg) = 26866ef0c6990b0ae8937388272604a1a30bdeee483edf22422fd40cdd021bd8
SHA256 (/usr/local/libexec/qubes/qubes-img-rgba) = ec53fe3ef5f470f7d4b3e425238e271e39d6401af3a0a1ca09d9e95e23564446
SHA256 (/usr/local/libexec/qubes/qubes-set-monitor-layout) = ff659b9ca5a3ff6948d3098900ff65d55587c014f37eee074cb4f10cdbe3545d
SHA256 (/usr/local/libexec/qubes/qgui-xwin) = 464e2b037ac9f8c354f932fc2de4eea5fd4cc5ea5af5c981cbc63a9953dca7d1
```

The first four lines changed. Their new hashes equal the hashes of the files in OpenBSD's patch archives for errata 011, 007 and 010 in the file comparison log. The three helpers did not change.

The resolver bound, shipped libc first, then the libc in OpenBSD's archive for erratum 015, then the two helpers:

```text
   a5397:	49 81 f8 02 04 00 00 	cmp    $0x402,%r8
   a5397:	49 81 f8 00 01 00 00 	cmp    $0x100,%r8
  1a76a7:	49 81 f8 02 04 00 00 	cmp    $0x402,%r8
  145f17:	49 81 f8 02 04 00 00 	cmp    $0x402,%r8
```

The same log compares two zlib functions. Before the call to `inflate_fast`, the patched library has a `ja` branch. The shipped library and the image converter both have `jb` there. The second function, `inflateSync`, is 48 bytes longer in the patched library than in the shipped library and in the image converter.

## What was not tested, and what the logs don't show

- No exploit for any erratum. What the resolver overflow allows was not analyzed.
- The last section of the file comparison log was meant to compare X library code in the helpers. All five of its count commands printed `0`, so it shows nothing. Whether the helpers contain unpatched X library code is open.
- The libc that the update installed was not disassembled. The check inside the qube returned no disassembly and printed its fallback line. The libc hash is no help either. OpenBSD relinks libc at every boot, so the logs show three different hashes for the shipped libc, beside the hash of the file in OpenBSD's archive.
- The file comparison log does not check the signatures of the patch archives it unpacked. In the live runs `syspatch` verifies each archive before it installs it (`Get/Verify`).
- The update did not run on bare metal, because qubes on that host have no network.
- The first run's `syspatch -c` listed 27 patches, not 35. It ran shortly after boot, and the process list in the same log shows the kernel relink still unpacking its files. The eight missing entries are kernel patches, so `syspatch` probably skips a patch when none of its files is on the system yet. That listing is in [first-run-12-template.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/logs/first-run-12-template.log).
- `second-run-01-release-signatures.log` prints no commands. It verified the clear-signed checksum list without comparing the signed text with the checksum file. Its checksum step could not open the repository metadata file, and it ends with `mmls: command not found`. That script stopped there, and the first run's script inspected the image.

## What was changed in the logs

Qube and host names in the logs are role names. [How the logs were prepared](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/README.md#how-the-logs-were-prepared) lists every change. Three logs here are parts of longer ones:

- `second-run-04-bare-metal.log` ends before the run's third test. The complete log is in the [folder of checks that held](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/README.md).
- `second-run-02-file-comparison.log` ends before the USB driver section, which is in the [USB driver folder](../Nio692001__qubes-bsd-guests__openbsd-drop1-usb-double-completion/README.md).
- `first-run-20-qube-from-updated-template.log` is the first 26 lines of the [net qube test log](../Nio692001__qubes-bsd-guests__openbsd-drop1-net-qube-role/logs/first-run-20-net-qube-test.log), with its heading reworded.

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Neon, drop 2 check by Claude Fable 5.1 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.
