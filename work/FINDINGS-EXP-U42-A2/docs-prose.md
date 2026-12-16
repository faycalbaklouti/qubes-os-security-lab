<!-- FILE: docs/audits/exp-u42-2026-12-14.md (new page) -->

# Audit notes: UEFI installs, `xen.efi` and the unified Xen image (14 December 2026)

The audit found six bugs in the UEFI boot path of Qubes OS 4.3.2 and in related build and validation tools, and none of them is a security issue under the Qubes threat model. Five of them are new. The audit followed the boot path from the firmware to dom0: the boot loader setup in the installer, the GRUB stub on the EFI system partition (ESP) and the scripts that keep `xen.efi` current. It also looked at the unified Xen image that Qubes OS is preparing for signed boot, and it repeated three earlier findings on the UEFI install, with the same result.

Users can check for the first new bug today. A fresh UEFI install boots through a GRUB stub without an option that the Qubes GRUB package adds on purpose. [Its page](../../proofs/QubesOS__qubes-anaconda__efi-stub-root-dev-only/README.md) gives a one-line check.

## Findings

| Finding | Shown by | Verdict, and where it went |
|---|---|---|
| 1. [A fresh UEFI install boots through the GRUB stub that the installer writes][f1], so a second disk with the `/boot` UUID can supply the boot menu if GRUB finds it first | boots of an installed system under OVMF; the stub read on a bare-metal install | confirmed, `bug:low`, this tracker only |
| 2. [The GRUB entry for the unified Xen image doesn't boot dom0][f2] | boots under OVMF | confirmed, `bug:low`, this tracker only |
| 3. [`generate-boot-img.sh` writes an empty `bootx64.efi`][f3] | the script run on a build host | confirmed, `bug:low`, this tracker only |
| 4. [A Xen update doesn't reach `xen.efi` in a custom ESP directory][f4] | boots under OVMF before and after a change to the package script; the reverted run checked the file hash without a boot | confirmed, `bug:low`, this tracker only |
| 5. [The signing service in the Qubes builder cuts large images, and its size check can't fire][f5] | the script run with a stub `pesign` | confirmed, `bug:low`, already in this tracker, no PR sent |
| 6. [`pecheck --strict` accepts overlapping and out-of-image sections][f6] | sanitizer build on altered binaries | confirmed, `bug:low`, this tracker only |

`bug:low` is the tag an issue title would carry ([title-suffix.md](../title-suffix.md)). All six stay in this tracker and nothing was sent upstream. They aren't security issues, and the duplicate searches of the audit found no report of them by users. Qubes maintainers have asked that problems users report come before bugs found by reading code ([qubes-devel, November 2026](https://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html)).

A second, independent pass verified the audit. It confirmed all six findings and changed no verdict. The verifier read the stub on a bare-metal install and checked what a qube can read. It reran two of the seven `pecheck` cases with its own build and read the code for the other findings on current upstream. It didn't repeat the boot runs.

## The findings in a few lines each

### 1. GRUB stub

GRUB on the ESP reads a short stub that finds `/boot` by its filesystem UUID. The Qubes GRUB package writes that stub with `--root-dev-only`, which makes GRUB refuse a USB disk with the same UUID. The installer overwrites it with a stub without the option. A qube that controls a USB stick would still need the random `/boot` UUID, and GRUB would have to find its stick before the internal disk, as it did in every run here. None of the qube interfaces checked reveals the UUID. On a default install, someone at the keyboard can already edit the GRUB entry without a password. This affects fresh UEFI installs from the R4.3.2 ISO. BIOS installs have no stub.

### 2. GRUB entry for the unified image

The script has three faults. It names a GRUB module that doesn't exist. It starts the image from a filesystem that Xen 4.19 can't start from. And it separates the Xen and dom0 options with one `--` where Xen expects two. From `/boot`, Xen stops in its loader. Copied to the ESP, Xen boots and dom0 ends in the emergency shell. The package isn't installed by default and the script carries a `WIP` note.

### 3. Boot image builder

The script extracts `xen-signed-*.efi` from the RPM, but the package names the file `uki-xen-signed-*.efi`. The result is an image with an empty boot file, and no step reports that the file is missing. It is a developer tool in the same package as finding 2.

### 4. Xen update and a custom directory

The package script that copies the new `xen.efi` can't read the output of efibootmgr 18. With the default directory, the fallback in the script copies to the right place. With any other directory the firmware keeps starting the old Xen after an update, without a message. The R4.3.2 installer makes a firmware entry for GRUB, not for `xen.efi`, so such a setup is made by hand.

### 5. Signing service

`head --bytes=100MB` stops at 100,000,000 bytes and the check that follows tests for 104,857,600. An image above the limit is cut and passed on. A unified image built the way its package builds it would be about 282 MB, a sum of measured parts. This tracker already had the bug: [advisory 53][a53] lists it in row 2, and the `qubes-builderv2` patch of the [e4 patch set][e4] fixes it here and in two Windows signing services with the same line. No PR for it was sent upstream.

### 6. `pecheck`

The overlap checks skip sections without content flags and trust `VirtualSize`, and `SizeOfImage` isn't compared with anything. A search of 204 repositories found the name `pecheck` only in its own repository.

Each page says what was not tested. The prototype patches in the proof folders were written to test the findings. They were not reviewed and not sent anywhere.

## Why finding 1 is not a security issue

It looks like the earlier finding about a second `qubes_dom0` volume group ([qubes-issues#11407](https://github.com/QubesOS/qubes-issues/issues/11407)), and the verifier was asked to weigh the two. The difference is what a qube has to know. The volume group is named `qubes_dom0` on every default install, so a compromised qube that controls a disk needs to know nothing. The `/boot` UUID is random per install. On a second, BIOS-booted 4.3.2 system, a named disposable found no trace of it in QubesDB, xenstore, its logs, its hardware data or a qrexec reply. A person with physical access can read the UUID from the unencrypted disk, but that person can already change the boot files.

So the finding stays `bug`. It would have to be judged again if a qube can learn dom0's `/boot` UUID in some way. The verifier thought through backup archives and the update path as possible sources, but didn't test them.

## Observations that are not findings

| Observation | Why it isn't counted |
|---|---|
| Under Secure Boot with test keys, a signed unified image with an empty config, as the package builds it, takes the Xen and dom0 command lines from the unsigned load options in its boot entry | Qubes OS claims no Secure Boot support. It is a fact for the signed-boot work in [qubes-issues#8206][i8206]. Record: [Secure Boot folder][sb]. |
| Booted through the firmware fallback path, GRUB runs `EFI/BOOT/grub.cfg` if one exists | Whoever can write that file can replace GRUB itself. Record: [install folder][install]. |
| The tools in dom0 read foreign files on the ESP | None of them runs content from such a file. `bootctl update` exited with an error in the same run, which the run didn't trace to these files. Record: [install folder][install]. |
| dom0 doesn't boot under OVMF with S3 enabled | Seen only in the virtual machine. Mainline Linux has a change that may be the fix, and the 6.18 stable branch doesn't have it. Not tested. Record: [S3 folder][s3]. |

## Claims the logs don't support

The working notes of the audit made these claims. These pages don't:

| Claim in the notes | What the logs show |
|---|---|
| The kickstart rerun used the default entry of the ISO | It booted the entry above the default, which has the same arguments without the media check. |
| `qubes-sbsigntools` 0.9.5-2 signed and checked the unified images | The `sbsign` and `sbverify` of the KVM host did. The Qubes package was only read. |
| The installed `grubx64.efi` carries test-certificate signatures and `xen.efi` is unsigned | No published log shows either. |
| In the broken GRUB entry, Xen takes the options meant for dom0 | This comes from the Xen loader code, not from the run. The run showed only that dom0 got none of its options, and its Xen log couldn't be read. |
| `systemd-boot-update.service` fails at every boot while a foreign file is on the ESP | Its command was run once by hand and exited 1 with `Failed to open "/boot/loader/entries.srel" for writing`. Whether the planted files caused that wasn't tested, the state of the unit wasn't checked, and no boot with it was watched. |

## Earlier findings repeated on this install

| Earlier finding | Result here, and where it stands |
|---|---|
| The kernel-install plugin can't read efibootmgr 18 output, so a `xen.efi` boot keeps the old kernel | [Same result on an installed R4.3.2][r1]: the old kernel kept booting with the shipped plugin, and the new one booted with the changed plugin. The reverted plugin was checked without a boot. In this tracker, not sent. |
| The initramfs starts a `qubes_dom0` volume group from a second disk | [Same result on UEFI with NVMe][r2], before, after and reverted. [qubes-issues#11407][i11407] and [qubes-core-admin-linux#255][p255] are open. |
| The installer runs a kickstart from an `OEMDRV` volume | [Same result with the ISO booted in UEFI mode][r3]. [qubes-issues#11406][i11406] and [qubes-anaconda#43][p43] are open. |

## Checks that found no new bug

All but the last are recorded in the [install folder](../../proofs/QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md).

- The signature chain and digest of the ISO.
- An update of Xen and the kernel on the UEFI install. The new entry boots, and the update scripts leave the ESP stub alone.
- The readers of the ESP in dom0, with foreign files planted there. One error of `bootctl update` in that run stays unexplained.
- The Qubes patches to the installer that touch the boot loader, and `qubes-sbsigntools` 0.9.5-2. Source reading only.
- `pecheck` on the EFI binaries Qubes OS ships: stock and prototype builds agree ([pecheck folder](../../proofs/QubesOS__qubes-pecheck__section-layout-checks/README.md)).

## What was audited, and how

| Component | Version or commit |
|---|---|
| ISO | `Qubes-R4.3.2-x86_64.iso`, sha256 `13bc750b...726776`, signature checked |
| `QubesOS/qubes-anaconda` | `e2a5faf` (41.35-3, on the ISO), `main` at `388f85b` (41.35-4) |
| `QubesOS/qubes-grub2` | `release4.3` at `00e34f1` (2.06-8, shipped), `main` at `a5cc7a2` |
| `QubesOS/qubes-core-admin-linux` | packages 4.3.23-1 (installed) and 4.3.26-1 (update), `main` at `f2120f6` |
| `QubesOS/qubes-vmm-xen` | `release4.3` at `9a0e6ec` (4.19.6-7), `main` at `9b0525d` |
| `QubesOS/qubes-vmm-xen-unified` | `main` at `72758f9` |
| `QubesOS/qubes-builderv2` | `main` at `12fc331` |
| `QubesOS/qubes-pecheck` | `fce643c` |
| `QubesOS/qubes-sbsigntools` | `44dcde7` (0.9.5-2) |

The evidence comes in four kinds, and each page says which one it uses:

- Boots under OVMF. A Qubes OS 4.3.2 install in a KVM guest with OVMF firmware, not bare metal. The kickstart rerun booted the ISO itself in the same kind of guest. KSM was on at the KVM host. No result here depends on timing or memory accounting.
- Checks on two other installs. A bare-metal UEFI machine (KSM off) was only read. On a virtual machine that boots with BIOS, a named disposable ran the UUID exposure test. That machine ran on the KVM host of the boots, with KSM on.
- Harness runs. Findings 5 and 6 and the build half of finding 3 run a shipped script or tool on an ordinary Linux host.
- Source reading. Marked as such wherever a statement rests on it. The [source check](../../proofs/QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/source-check.log) prints the cited upstream code at pinned commits.

No fuzzing was done, and no test disk was booted on physical hardware.

[f1]: ../../proofs/QubesOS__qubes-anaconda__efi-stub-root-dev-only/README.md
[f2]: ../../proofs/QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/README.md
[f3]: ../../proofs/QubesOS__qubes-vmm-xen-unified__generate-boot-img/README.md
[f4]: ../../proofs/QubesOS__qubes-vmm-xen__xen-efi-custom-dir/README.md
[f5]: ../../proofs/QubesOS__qubes-builderv2__pesign-size-guard/README.md
[f6]: ../../proofs/QubesOS__qubes-pecheck__section-layout-checks/README.md
[sb]: ../../proofs/QubesOS__qubes-vmm-xen-unified__uki-secure-boot-test-keys/README.md
[a53]: ../../advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md
[e4]: ../../patches/verified/expansion/e4-qubes-extra/README.md
[install]: ../../proofs/QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md
[s3]: ../../proofs/linux__xen-pv-dom0__e820-acpi-nvs-s3/README.md
[r1]: ../../proofs/QubesOS__qubes-core-admin-linux__xen-efi-install-efibootmgr18/r4.3.2-dom0/README.md
[r2]: ../../proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/uefi-nvme-rerun/README.md
[r3]: ../../proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/uefi-iso-rerun/README.md
[i8206]: https://github.com/QubesOS/qubes-issues/issues/8206
[i11406]: https://github.com/QubesOS/qubes-issues/issues/11406
[i11407]: https://github.com/QubesOS/qubes-issues/issues/11407
[p43]: https://github.com/QubesOS/qubes-anaconda/pull/43
[p255]: https://github.com/QubesOS/qubes-core-admin-linux/pull/255

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Claude Fable 5.2, prototype patches by Claude Opus 5.5 and Gemini 4 Neon, repeat runs by Claude Fable 5.2, source check by Claude Fable 5.2 and Claude Opus 5.5, KSM check by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

<!-- FILE: proofs/QubesOS__qubes-anaconda__efi-stub-root-dev-only/README.md (new page) -->

# Fresh UEFI installs of Qubes OS 4.3.2 boot through a GRUB stub without `--root-dev-only`

A second disk can supply the boot menu of a UEFI install made from the R4.3.2 ISO. GRUB takes its menu from the first disk it finds that carries the filesystem UUID of `/boot`. So a USB stick or a second internal disk with that UUID replaces the installed menu if GRUB reaches it before the internal disk. The Qubes GRUB package writes a stub that refuses a USB stick with that UUID (`--root-dev-only`). The installer then overwrites it with its own stub, which doesn't have the option.

This is a missing hardening option, not a security issue under the Qubes threat model. A qube that controls a USB stick would also need the UUID, and none of the interfaces a qube can read gave it away in the check below. Verdict: `bug:low`, kept in this tracker.

## What the boots showed

The extra disk is a 35 MiB image with one ext4 partition that has the `/boot` UUID of the install and a `grub2/grub.cfg` that prints a marker and halts.

| Run | Stub on the ESP, extra disk | What GRUB did |
|---|---|---|
| 15A-1, 15A-2 | as installed, USB stick | ran the `grub.cfg` on the stick |
| 15B | as installed, SATA disk | ran the `grub.cfg` on the disk |
| 15C-1a, 15C-1b | with the option, USB stick | `Duplicated media UUID found, rebooting ...` |
| 15C-2 | with the option, SATA disk | ran the `grub.cfg` on the disk |
| 15C-3a, 15C-3b | with the option, USB stick without a filesystem | started Xen and the dom0 kernel, then the run stopped |

"The option" is `--root-dev-only`, added to the stub by hand for the 15C runs.

The serial console of run 15A-1, with the terminal control sequences removed (`logs/serial/15a1-cve2023-4001-before-usb-nvmefirst-com1.log`):

```text
BdsDxe: starting Boot0005 "Qubes OS" from HD(1,GPT,CD54E191-1666-4A85-B524-115E5D409750,0x800,0x12C000)/\EFI\qubes\grubx64.efi
Welcome to GRUB!
==================================================
U42_CVE_2023_4001_DUP_UUID_GRUBCFG_HIJACKED
root=hd1,gpt1 prefix=(hd0,gpt1)/grub2 cmdpath=
==================================================
```

`root=hd1,gpt1` is the installed disk that GRUB started from, and `prefix=(hd0,gpt1)/grub2` is the extra disk. GRUB numbered the extra disk first in all four runs that reached the marker, whether its controller came before or after the NVMe disk on the PCI bus. On a machine where the internal disk comes first, GRUB would find the installed `/boot` first and the extra disk would change nothing. That case didn't occur here.

Runs 15A-1 and 15A-2, and runs 15C-1a and 15C-1b, differ only in the PCI order of the two controllers. In 15C-3a the stick has no partition table, and in 15C-3b it has an empty GPT. Run 15C-2 shows the limit of the option. It checks USB devices only, so an internal duplicate still wins. That is how [patch 0361](https://github.com/QubesOS/qubes-grub2/blob/00e34f13235d39f81fa0130500db43aa803c8a60/0361-cmd-search-Rework-of-CVE-2023-4001-fix.patch) works, a Red Hat patch that the Qubes GRUB package carries. Its message says the stricter first version broke RAID setups (section A6 of the [source check](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/source-check.log)).

## Check your own system

In dom0:

```sh
sudo grep -c root-dev-only /boot/efi/EFI/qubes/grub.cfg
```

`0` means the stub lacks the option, as the installer writes it. `1` means the option is there, as the GRUB package writes it or as someone added it by hand. A BIOS install has no such file and isn't affected.

The option matters in two cases. Against a qube that controls a USB stick, such as sys-usb, the option makes GRUB refuse the stick: it did so in runs 15C-1a and 15C-1b. Without the option, the stick supplies the boot menu if it carries the UUID and GRUB finds it before the internal disk, as it did in every run here. Against a person at the keyboard, it matters only with a GRUB password and a locked firmware boot order. [CVE-2023-4001](https://nvd.nist.gov/vuln/detail/CVE-2023-4001) gets around such a password with a USB disk, and the option closes that path. A default install has no GRUB password, so that person can already edit the boot entry.

The test added the option with this command. It gives the same `search` line as the stub from the GRUB package:

```sh
sudo sed -i 's/^search --no-floppy --fs-uuid/search --no-floppy --root-dev-only --fs-uuid/' /boot/efi/EFI/qubes/grub.cfg
```

Before you use it, read the note on the NULL-pointer fix under "Not tested".

## Which program writes the stub

Two programs write `EFI/qubes/grub.cfg` during an install, and the second one wins.

1. `grub2-common` 2.06-8 runs its `%posttrans` script at the end of the package transaction. It writes a stub whose first line is `search --no-floppy --root-dev-only --fs-uuid --set=dev ...` and keeps the full menu as `grub.cfg.rpmsave` ([spec, lines 1148 to 1190](https://github.com/QubesOS/qubes-grub2/blob/00e34f13235d39f81fa0130500db43aa803c8a60/grub2.spec.in#L1148-L1190)). Qubes OS added the option on purpose ([qubes-grub2#17](https://github.com/QubesOS/qubes-grub2/pull/17), commit `fb08091` in section A11).
2. The boot loader step in the installer then writes the file again. `EFIGRUB.write_config()` in anaconda 41.35 writes `search --no-floppy --fs-uuid --set=dev ...` ([efi.py, lines 180 to 203](https://github.com/rhinstaller/anaconda/blob/4dff289f11d954babafc8895e2c643f22d841984/pyanaconda/modules/storage/bootloader/efi.py#L180-L203)). Of the Qubes patches to anaconda, only `0020` touches that file, and it doesn't change this method.

The installed ESP shows that order. The stub is one minute newer than the saved menu, and its four lines are the ones that code writes ([offline-inventory.txt](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/offline-inventory.txt)):

```text
       66      4 -rwxr-xr-x   1 root     root          144 Dec 14 13:20 ESP/EFI/qubes/grub.cfg
[...]
       69      8 -rwxr-xr-x   1 root     root         7701 Dec 14 13:19 ESP/EFI/qubes/grub.cfg.rpmsave
[...]
=== ESP EFI/qubes/grub.cfg ===
search --no-floppy --fs-uuid --set=dev 05d5e15e-8fac-445b-9830-5307c9c2d963
set prefix=($dev)/grub2

export $prefix
configfile $prefix/grub.cfg
```

The empty line is probably the newline at the end of the `grub2-mkrelpath` output, which the code inserts as it is. With it, the lines add up to 144 bytes, the size of the file. The GRUB package script takes the same output through the shell, which drops that newline (section A4, line 1172).

A bare-metal Qubes OS 4.3.2 UEFI install has the same 144-byte stub with no `--root-dev-only`, written four minutes after `grub.cfg.rpmsave`. The read is in `logs/bare-metal-esp-stub.log`.

The stub stays that way. The package script rewrites it only when `grub2-common` is installed or updated again, and the R4.3 repositories have nothing newer than 2.06-8 (section A9 of the [source check](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/source-check.log)). Upstream anaconda no longer writes its own stub: its `main` branch calls a `gen_grub_cfgstub` script from the GRUB package instead (section A2). The Qubes GRUB package doesn't ship that script (section A10).

## Why this is `bug` and not `sec`

| Ground | What the evidence says |
|---|---|
| Attacker and what they control | Someone who can have a disk present at boot and who knows the `/boot` UUID. A qube can supply the disk: sys-usb writes any USB stick, and a qube can give a disk attached with `qvm-block` any filesystem UUID (`logs/uuid-exposure.log`). None of the interfaces checked gave a qube the UUID. |
| Boundary | Qube to dom0, but only for a qube that knows the UUID: its stick would then supply the dom0 boot menu. On a default install, someone at the keyboard can already change the boot, because `/boot` and the ESP are unencrypted and there is no GRUB password. |
| Precondition | A UEFI install from the R4.3.2 ISO, the UUID, and a prepared disk that GRUB finds before the internal one (always the case under OVMF here). The UUID is drawn at random when the installer makes the filesystem. |
| What was shown | The boots above under OVMF, the same stub on a bare-metal install, and no trace of the UUID in what a named disposable could read. |

The verifier collected what a named disposable can read and what dom0 publishes for it, then searched all of it for dom0's `/boot` UUID (`logs/uuid-exposure.log`). This check ran on a second 4.3.2 system that boots with BIOS. The verifier judged that the boot mode doesn't change the result, because the `/boot` UUID and these interfaces are the same under UEFI:

```text
qube: qubesdb-multiread /                      bytes=591      matches_dashed=0 matches_plain=0
qube: xenstore (all readable trees)            bytes=277      matches_dashed=0 matches_plain=0
qube: cmdline, dmesg, journal                  bytes=152782   matches_dashed=0 matches_plain=0
qube: /sys/hypervisor, dmi, its own disks      bytes=3328     matches_dashed=0 matches_plain=0
qube: qubes.GetDate reply                      bytes=15       matches_dashed=0 matches_plain=0
[...]
dom0: grub.cfg + fstab (control)               bytes=11991    matches_dashed=9 matches_plain=0
```

Suppose a qube learned that UUID by some other route. With a prepared USB stick left in at the next boot, and GRUB finding the stick first, it would choose what GRUB boots. The finding would then have to be judged again as a security issue. The runs above stopped at a marker, and booting dom0 from such a menu wasn't tried. Anti Evil Maid doesn't cover these installs: its README says it needs legacy boot (section A8 of the source check).

## Setup

| Item | Value |
|---|---|
| Install | `Qubes-R4.3.2-x86_64.iso`, signature checked, kickstart install in UEFI mode on an emulated NVMe disk, LUKS2 and LVM |
| dom0 as installed | Xen 4.19.5-2, kernel 6.18.51-1, `grub2-common` and `grub2-efi-x64` 2.06-8, `anaconda-core` 41.35-3 |
| Machine | QEMU 8.2.2 (q35, KVM, 4 vCPUs, 6 GiB), OVMF 2024.02 without Secure Boot, S3 disabled |
| Bare-metal check | Qubes OS 4.3.2 installed in UEFI mode with the same GRUB 2.06-8 and anaconda 41.35-3 packages, read only |
| Exposure check | a second Qubes OS 4.3.2 system, a virtual machine that boots with BIOS: `qubes-core-dom0` 4.3.53-1, Xen 4.19.6-7 |

KSM was on at the KVM host, which also ran the virtual machine of the exposure check (`logs/ksm-at-host.log`), and off on the bare-metal machine. Nothing here depends on timing or memory accounting. The marker strings that start with `U42` are this audit's test strings. Lab host names and directories are replaced in the logs (`<lab-host>`, `<lab-dom0>`, `/lab`), and the test qube appears as `test-disposable`.

## Reproduce

1. Install R4.3.2 in UEFI mode and read the stub with the command under "Check your own system".
2. Build the extra disk as the first lines of `scripts/wave5-v2.sh` do: `mke2fs -U <UUID of /boot>` on a 32 MiB partition that holds `grub2/grub.cfg`.
3. Boot with that disk attached as USB storage or as a SATA disk and watch the console.
4. Add `--root-dev-only` to the stub and boot again.

`scripts/wave5-v2.sh` is the whole run and `logs/wave5.log` its output. Its first part, section 14, belongs to the [ESP checks](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md). The helper scripts it calls (`u42-boot-disk.sh` and others) are in the `scripts/` folder there.

## Not tested

- Physical hardware for the boot runs. They ran under OVMF, and the bare-metal machine was only read.
- The NULL-pointer fix (patch 0279). The Qubes GRUB package 2.06-8 has the USB check of patch 0361 but not the later fix "cmd/search: Fix a possible NULL ptr dereference". The main branch of `qubes-grub2` already carries it as patch 0279, but the R4.3 branch doesn't (sections A5 to A7 of the source check). Its message says the search code can possibly dereference a NULL pointer when it reads the UUID of a partition. Runs 15C-3a and 15C-3b tried a USB device without a filesystem, and GRUB went on to start Xen and the dom0 kernel. Both serial logs end at `about to get started...`, where the runs stopped. OVMF doesn't trap a NULL access by default, so these runs neither confirm nor rule out a boot failure on firmware that does.
- Installs made from earlier R4.3 ISOs. Going by the package script, a later GRUB update would have replaced their installer stub with the package stub (section A4, lines 1166 to 1190). No such install was checked.
- Other ways a qube might learn the UUID. The verifier thought through backup archives and the dom0 update path, but didn't test them.
- A fix. None was written or tested. The installer could add `--root-dev-only` to its stub, or stop writing one and leave the stub to the GRUB package, as upstream anaconda now does. Both are changes to the Qubes patches for the installer. The first is the smaller change for R4.3, and it gives the stub that runs 15C-1a and 15C-1b tested. The second matches upstream, but it needs a `gen_grub_cfgstub` script, which the Qubes GRUB package doesn't ship. It also relies on the stub that the package writes during an install. On both installs checked, the stub on disk is newer than the saved menu, so the audit never saw the stub that the package writes. Patch 0279 belongs with either fix.

## Files

| File | Content |
|---|---|
| `logs/wave5.log`, `scripts/wave5-v2.sh` | all boot runs and their script |
| `logs/serial/15*.log` | serial console of each run |
| `logs/bare-metal-esp-stub.log` | the stub on a bare-metal install, UUID removed |
| `logs/uuid-exposure.log`, `scripts/uuid-exposure.sh` | what a qube can read, searched for the UUID |
| `logs/ksm-at-host.log`, `scripts/ksm-at-host.sh` | KSM at the KVM host, and the BIOS lab of the exposure check running on it |
| `logs/upstream-anaconda-main-efi.txt` | the current method in upstream anaconda |

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Claude Fable 5.2, source check by Claude Fable 5.2 and Claude Opus 5.5, KSM check by Claude Opus 5.5, text by Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1.

<!-- FILE: proofs/QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/README.md (new page) -->

# The GRUB entry for the unified Xen image doesn't boot dom0

Qubes OS generates a GRUB menu entry for its unified Xen image, and that entry doesn't boot dom0. The package `qubes-vmm-xen-unified` ships Xen, the dom0 kernel and an initramfs as one signed EFI image, and its script `25_unified_xen_linux` adds the entry. On an updated Qubes OS 4.3.2 that entry fails in two ways. Started from `/boot`, Xen stops in its EFI loader. Started from the ESP, Xen boots, but dom0 gets none of its options and ends in the emergency shell.

The package isn't part of a default install and its script carries a `WIP` note, so a default install isn't affected. Verdict: `bug:low`, kept in this tracker.

## Result

The image is the same in all three runs: built in dom0 with the shipped `uki-generate`, with an empty `[global]` config as in the package spec, and signed with a test key.

| Run | How GRUB started the image | Result |
|---|---|---|
| 16A | the generated entry, image on `/boot` (ext4) | Xen stops: `Couldn't obtain the File System Protocol Interface` |
| 16B | same argument layout, image on the ESP | Xen boots, dom0's command line is only the word `kernel`, and dom0 drops to the emergency shell |
| 16C | image name, `--`, Xen options, `--`, dom0 options | boots; Xen and dom0 have their options |

The dom0 command line starts with the word `kernel` in run 16C too, and its options follow it there.

The generated entry has three faults:

```text
226-	insmod chainload
227-	chainloader /uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi placeholder  console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 ${xen_rm_opts} -- placeholder root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles 
```

1. GRUB has no module `chainload`. The module is `chain`. GRUB prints an error and goes on, because the `grubx64.efi` built by Fedora has `chain` built in.
2. The image sits on `/boot`, which is ext4. Xen 4.19 asks the firmware for the file system of the device it was loaded from before it looks at the config built into the image, and the firmware has none for ext4. Upstream fixed this in [880e40b187aa](https://github.com/xen-project/xen/commit/880e40b187aa7c50cb32b20498aeed622f0062c7). The `stable-4.19` branch doesn't have that commit. An earlier proof in this tracker hit the same stop while testing another change and booted under BIOS instead ([255-uki proof](../QubesOS__qubes-core-admin-linux__255-uki/README.md), section "Why not under UEFI").
3. The line has one `--`. The Xen EFI loader takes the words before the first `--` as its own arguments, and everything after it as the hypervisor command line. Xen then passes to dom0 only what follows a second ` -- `. So the Xen options in front are not applied as options, Xen is handed the options meant for dom0, and dom0 is handed nothing.

The source lines for points 2 and 3 are in sections B3 to B6 of the [source check](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/source-check.log).

### Run 16A: the generated entry

![GRUB reports that chainload.mod was not found, the Xen EFI loader starts, then GRUB says it failed to boot both default and fallback entries](screenshots/16a-uki-grub-ext4.png)

The serial console adds the reason Xen gives. The run log collects these lines from it (`logs/wave6.log`, section 16A). The whole console is `logs/serial/16a-uki-grub-ext4-com1.log`:

```text
Loading Unified Xen 4.19.6-7 with Linux 6.18.66-2-1.fc41...
error: file `/grub2/x86_64-efi/chainload.mod' not found.
Xen 4.19.6 (c/s ) EFI loader
Couldn't obtain the File System Protocol Interface: ErrCode: 0x8000000000000003
```

### Run 16B: the same layout from the ESP

The serial console stops after the Xen EFI loader lines: `Using builtin config file` and the load addresses of the kernel and the ramdisk. The rest is on the screen. dom0 asks for the disk passphrase, fails to switch root and enters emergency mode. In that shell:

![dom0 emergency shell: cat /proc/cmdline prints the single word kernel, uname -r prints 6.18.66-2.qubes.fc41.x86_64](screenshots/16b-1dash-emergency-cmdline.png)

The Xen log couldn't be read in this run. By the Xen loader code, Xen got the dom0 options, but the run itself didn't show that.

### Run 16C: two separators

The two command lines, as the run log collects them from the serial console:

```text
(XEN) Command line: console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off
[    1.836154] Kernel command line: kernel root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles
```

In the booted dom0, `xl info` and `/proc/cmdline` match these lines (section 16C of the run log).

## What a fix needs

The layout of run 16C: `chainloader <image> placeholder -- <Xen options> -- <dom0 options>`, with `insmod chain`. The image also has to stay on the ESP until Qubes OS ships a Xen with the upstream commit. No patch was written.

## Setup

| Item | Value |
|---|---|
| Script under test | `25_unified_xen_linux` from `qubes-vmm-xen-unified` `main` at `72758f9` (copy in `scripts/`) |
| dom0 | Qubes OS 4.3.2 installed in UEFI mode, updated to Xen 4.19.6-7, kernel 6.18.66-2, `qubes-core-dom0-linux` 4.3.26-1, GRUB 2.06-8 |
| Image | 81,750,249 bytes unsigned; Xen 4.19.6, kernel 6.18.66-2 and dom0's own hostonly initramfs |
| Machine | QEMU 8.2.2 (q35, KVM), OVMF 2024.02 without Secure Boot, S3 disabled |

KSM was on at the KVM host. Nothing here depends on timing or memory. The package isn't installed on the two other Qubes OS 4.3.2 systems that were checked, a second virtual machine and a bare-metal machine (`logs/package-not-installed.log`). Entries and markers that start with `U42` are this audit's test names, and lab host names and directories are replaced in the logs.

## Reproduce

1. Build the image the way the package spec does, with `uki-generate` and an empty `[global]` config. Put it in `/boot` as `uki-xen-signed-<version>.efi`.
2. Install `25_unified_xen_linux` in `/etc/grub.d/`, run `grub2-mkconfig -o /boot/grub2/grub.cfg` and boot the entry "Qubes, with Unified Xen Linux".
3. Copy the image to `\EFI\qubes\` and boot it with the two `40_custom` entries from `scripts/wave6-v3.sh`.

`scripts/wave6-v3.sh` is the whole run and `logs/wave6.log` its output. The same log holds the runs for the [image builder](../QubesOS__qubes-vmm-xen-unified__generate-boot-img/README.md) and for [Secure Boot with test keys](../QubesOS__qubes-vmm-xen-unified__uki-secure-boot-test-keys/README.md). The helper scripts are in the [install folder](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md).

## Not tested

- An image built exactly like the package, with `dracut --no-hostonly`. This run used dom0's hostonly initramfs.
- Real hardware. All boots ran under OVMF.
- The Xen log of run 16B, as said above.

## Files

| File | Content |
|---|---|
| `logs/wave6.log`, `scripts/wave6-v3.sh` | the whole run and its script |
| `logs/serial/16a-*`, `16b-*`, `16c-*` | serial console of the three boots |
| `screenshots/16a-*.png`, `16b-*.png` | whole-screen captures of runs 16A and 16B (passphrase prompt, emergency mode, the shell) |
| `scripts/25_unified_xen_linux`, `scripts/uki-generate` | the script under test and the image builder from dom0 |
| `scripts/u42-16b-shell.sh` | the keystrokes sent to the emergency shell in run 16B |

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Claude Fable 5.2, source check by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1.

<!-- FILE: proofs/QubesOS__qubes-vmm-xen-unified__generate-boot-img/README.md (new page) -->

# `generate-boot-img.sh` writes a boot image with an empty `bootx64.efi`

The boot image builder in the unified Xen package writes a disk image whose boot file is empty, and no step reports that the file is missing. The builder is `generate-boot-img.sh` in `qubes-vmm-xen-unified`, which turns the package RPM into a bootable disk image. It looks for the wrong file name inside the RPM, so the `bootx64.efi` it writes has 0 bytes. Its ESP is also fixed at 100 MiB, smaller than a package-built image would be (about 282 MB, a sum of measured parts explained below).

This is a tool for developers and release builds of a package that isn't in the default install. Verdict: `bug:low`, kept in this tracker.

## Result

The input was an RPM laid out like the one the package builds, holding the signed image as `/boot/uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi`.

| Script | Exit code | Output |
|---|---|---|
| stock, `main` at `72758f9` | 127 | `boot.img` of 134,217,728 bytes with a `bootx64.efi` of 0 bytes |
| with the prototype patch | 0 | `boot.img` of 144,703,488 bytes with a `bootx64.efi` of 81,752,520 bytes, same sha256 as the signed image |

The prototype also sizes the image and the ESP to the file: 138 MiB and 110 MiB in this run (`logs/gbi-patched.log`).

The stock run (`logs/gbi-stock.log`):

```text
+ rpm2cpio /lab/scratch/uki/rpmbuild/RPMS/x86_64/qubes-vmm-xen-unified-4.19.6r7+6.18.66r2-1.fc41.x86_64.rpm
+ cpio -i --to-stdout './boot/xen-signed-*.efi'
159674 blocks
+ cp /tmp/tmp.coGBhBIJdz/mnt/EFI/BOOT/bootx64.efi /lab/scratch/uki/out-stock-gbi
+ tree /tmp/tmp.coGBhBIJdz/mnt
/lab/scratch/bin/generate-boot-img.sh: line 61: tree: command not found
```

The package installs the image as `uki-xen-signed-<version>.efi`, in [line 70 of the spec](https://github.com/QubesOS/qubes-vmm-xen-unified/blob/72758f9ad5e730206c364021e17a29202aa6107a/vmm-xen-unified.spec.in#L70). The script extracts `./boot/xen-signed-*.efi`, in [line 57](https://github.com/QubesOS/qubes-vmm-xen-unified/blob/72758f9ad5e730206c364021e17a29202aa6107a/generate-boot-img.sh#L57). `cpio` matches nothing and prints only its block count. The script runs with `set -e` and `pipefail` and still goes on, so neither command reported an error.

The exit code 127 comes only from `tree`, which the build host didn't have. The trace shows the copy before `tree` failed, and the listing in [wave6.log](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log) shows that the copied file was empty. So on a host with `tree` the script would end with exit code 0 and the same empty `bootx64.efi`. That last step is read from the trace, not run.

The image from the patched script boots. The run log collects these lines of run 16D from the serial console ([wave6.log](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log) in the GRUB entry folder). The whole console is `logs/serial/16d-uki-bootimg-sboff-com1.log`:

```text
BdsDxe: starting Boot0001 "UEFI QEMU HARDDISK QM00001 " from PciRoot(0x0)/Pci(0x1F,0x2)/Sata(0x0,0xFFFF,0x0)
Xen 4.19.6 (c/s ) EFI loader
Using builtin config file
(XEN) Command line: console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off
```

The run log then records `RESULT DOM0_UP after 84s`, and `xl info` in that dom0 reports Xen 4.19.6 (section 16D of the same log).

## The 100 MiB partition

The script creates a 128 MiB image with a 100 MiB ESP. The image in this test fits, because it was built from dom0's hostonly initramfs (39,201,820 bytes). The package builds its initramfs with `dracut --no-hostonly`. Another run in this tracker measured that initramfs for the same kernel at 239,783,900 bytes ([row U1](../QubesOS__qubes-core-admin-linux__255-uki/README.md)). Xen adds 28,883,672 bytes and the kernel 13,664,768 bytes. A package-built image would then be about 282 MB (269 MiB) and wouldn't fit. That is a sum of measured parts. No package-built image was run through the script.

## Setup

| Item | Value |
|---|---|
| Script under test | `generate-boot-img.sh` from `qubes-vmm-xen-unified` `main` at `72758f9` (copy in `scripts/`) |
| Signed image | 81,752,520 bytes: Xen 4.19.6-7, kernel 6.18.66-2, hostonly initramfs, signed with the OVMF test key |
| Build host | Ubuntu 24.04, no `tree` installed |
| Boot | QEMU 8.2.2 (q35, KVM), OVMF 2024.02 without Secure Boot, image attached as a SATA disk next to the installed NVMe disk |

The signed image and the `bootx64.efi` of the second row have the same sha256 (`logs/gbi-patched.log` and [wave6.log](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log)):

```text
20eefd469768f9515d7549831dcc5eba5194215a793547919b478bb67697046a  /tmp/tmp.VmDm2bSSSw/mnt/EFI/BOOT/bootx64.efi
20eefd469768f9515d7549831dcc5eba5194215a793547919b478bb67697046a  /lab/scratch/uki/uki-full-signed.efi
```

KSM was on at the KVM host. Nothing here depends on timing or memory. Lab host names and directories are replaced in the logs.

## Reproduce

1. Build or take a `qubes-vmm-xen-unified` RPM and run `generate-boot-img.sh <rpm> <output dir>` as root.
2. Look at the size of `<output dir>/bootx64.efi`.

The run is the "16 host" section of [wave6-v3.sh](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/scripts/wave6-v3.sh) in the [GRUB entry folder](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/README.md), and its output is in [wave6.log](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log) there.

## Not tested

- The stock script on a host that has `tree`.
- A package built by the Qubes builder. The RPM here was made by hand with the same file layout.
- The prototype patch beyond this one run. It is the change used for the second row, written to test the finding. It was not reviewed or sent anywhere.

## Files

| File | Content |
|---|---|
| `logs/gbi-stock.log`, `logs/gbi-patched.log` | `set -x` traces of both runs |
| `logs/serial/16d-uki-bootimg-sboff-com1.log` | boot of the image from the patched script |
| `scripts/generate-boot-img.sh` | the stock script as tested |
| `patches/qubes-vmm-xen-unified-generate-boot-img.patch` | the prototype change |

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Claude Fable 5.2, prototype patch by Claude Opus 5.5, source check by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1.

<!-- FILE: proofs/QubesOS__qubes-vmm-xen__xen-efi-custom-dir/README.md (new page) -->

# A Xen update doesn't reach `xen.efi` in a custom ESP directory

A Xen update can leave the machine booting the old Xen. This happens on a dom0 whose firmware starts `xen.efi` from a directory other than `\EFI\qubes\`. The `%post` script of `xen-hypervisor` can't read the output of efibootmgr 18. So it copies the new `xen.efi` to `\EFI\qubes\` instead of the directory the firmware uses. Nothing reports the mismatch.

This needs a hand-made setup. The R4.3.2 installer makes a firmware entry for GRUB, not for `xen.efi` ([install folder](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md)), and with the default directory the fallback in the script copies to the right place. Verdict: `bug:low`, kept in this tracker.

## Result

The firmware entry `Boot0003` points at `\EFI\qubes-direct\xen.efi`, a copy of the installed Xen 4.19.5. The update is `rpm -Uvh xen-hypervisor-4.19.6-7`.

| Run and `%post` script | `xen.efi` in the custom directory afterwards | Xen after reboot |
|---|---|---|
| before: shipped in 4.19.6-7 | still 4.19.5 (`8df0d64a...`) | 4.19.5, with 4.19.6-7 installed |
| after: same script, awk program replaced | 4.19.6 (`f9a026b9...`) | 4.19.6 |
| reverted: shipped again, 4.19.5 put back | still 4.19.5 (`8df0d64a...`) | not booted |

The shipped script on efibootmgr 18 output (`logs/wave7.log`):

```text
BootCurrent: 0003
Boot0003* Qubes Direct Custom	HD(1,GPT,cd54e191-1666-4a85-b524-115e5d409750,0x800,0x12c000)/\EFI\qubes-direct\xen.efi
xen_extra              : .5
xen_version            : 4.19.5
=== EFI_DIR as computed by the shipped %post awk on this efibootmgr 18 output ===
EFI_DIR=[Boot0003* Qubes Direct Custom	HD(1,GPT,cd54e191-1666-4a85-b524-115e5d409750,0x800,0x12c000)//EFI/qubes-direct/xen.efi]
```

After the update and a reboot through the same entry:

```text
=== running Xen after the STOCK upgrade (installed: xen-hypervisor-4.19.6-7.fc41.x86_64) ===
xen_extra              : .5
xen_version            : 4.19.5
```

## Cause

The script expects the format that older efibootmgr versions print, `File(\EFI\qubes-direct\xen.efi)`, and strips the wrapper around the directory. The code is in [xen.spec.in on release4.3, lines 757 to 773](https://github.com/QubesOS/qubes-vmm-xen/blob/9a0e6ec386ae5e0960a63c665147bf8c67abe0b7/xen.spec.in#L757-L773), and `main` has the same block. efibootmgr 18, which Qubes OS 4.3 ships as 18-7, prints `/\EFI\qubes-direct\xen.efi`. Neither pattern matches, so the script takes the whole line as the directory. The `-d` test on it fails, and the script falls back to `\EFI\qubes\`.

The lines below that block edit `xen.cfg` only in `\EFI\qubes\`. So `smt=off` and the grant-table limits aren't added to a `xen.cfg` in another directory either. That part is read from the script and was not tested.

The kernel-install plugin in `qubes-core-admin-linux` has the same awk program. Its proof is in [the kernel-install folder](../QubesOS__qubes-core-admin-linux__xen-efi-install-efibootmgr18/README.md).

## Setup

| Item | Value |
|---|---|
| dom0 | Qubes OS 4.3.2 installed in UEFI mode: Xen 4.19.5-2, kernel 6.18.51-1, `efibootmgr` 18-7 |
| Update | `xen-hypervisor-4.19.6-7.fc41.x86_64.rpm` from the Qubes R4.3 repository |
| Custom directory | `\EFI\qubes-direct\` with `xen.efi`, the running kernel, its initramfs and a `xen.cfg`; firmware entry made with `efibootmgr -c` and put first in the boot order |
| Machine | QEMU 8.2.2 (q35, KVM), OVMF 2024.02 without Secure Boot, S3 disabled |

KSM was on at the KVM host. Nothing here depends on timing or memory. Lab host names and directories are replaced in the logs.

The "after" run doesn't rebuild the package. It takes the installed script text from `rpm -q --qf '%{POSTIN}'`, which was checked to be identical to the text in the RPM file. It replaces only the awk program and runs the script as RPM would for an upgrade. The diff is printed in `logs/wave7.log` and is the same change as `patches/qubes-vmm-xen-spec-efibootmgr18.patch`.

## Reproduce

1. On a UEFI dom0, copy `\EFI\qubes\xen-<version>.efi` to `\EFI\qubes-direct\xen.efi`, add a `xen.cfg`, the kernel and the initramfs next to it, and create a firmware entry for it with `efibootmgr -c`.
2. Boot through that entry and update `xen-hypervisor`.
3. Compare `sha256sum /boot/efi/EFI/qubes/xen.efi /boot/efi/EFI/qubes-direct/xen.efi`, reboot, and read `xl info | grep xen_version`.

`scripts/wave7-xenspec.sh` is the whole run. The helper scripts are in the [install folder](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md).

## Not tested

- A rebuilt `xen-hypervisor` package with the changed scriptlet.
- Real hardware. All boots ran under OVMF.
- The `xen.cfg` edits in a custom directory.
- The prototype change beyond these runs. It was written to test the finding. It was not reviewed or sent anywhere.

## Files

| File | Content |
|---|---|
| `logs/wave7.log`, `scripts/wave7-xenspec.sh` | the three runs and their script. The log ends with a separate boot test, described in [the S3 folder](../linux__xen-pv-dom0__e820-acpi-nvs-s3/README.md) |
| `logs/serial/17*.log` | serial console of the setup boot and of the boots before and after the change |
| `patches/qubes-vmm-xen-spec-efibootmgr18.patch` | the prototype change to `xen.spec.in` |

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Claude Fable 5.2, prototype change by Claude Opus 5.5 and Gemini 4 Neon, source check by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

<!-- FILE: proofs/QubesOS__qubes-builderv2__pesign-size-guard/README.md (new page) -->

# The PE signing service in the Qubes builder cuts large images, and its size check can't fire

The PE signing service in the Qubes builder should refuse input of 100 MiB or more, but it reads at most 100,000,000 bytes. The service is `rpc/qubesbuilder.PESign` in `qubes-builderv2`. It reads its input with `head --bytes=100MB`, and the check that follows tests for 104,857,600 bytes or more, so the check can never be true. The service cuts a larger image to 100,000,000 bytes and hands it to `pesign` without a message.

The input comes from the build of Qubes OS itself, and this test showed truncation, not a security impact. Verdict: `bug:low`, kept in this tracker.

This tracker already had this bug. [Advisory 53](../../advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md) lists it in row 2 of its summary table. The `qubes-builderv2` patch in [the e4 patch set](../../patches/verified/expansion/e4-qubes-extra/README.md) fixes it in this service and in the two Windows signing services, which read their input the same way. This audit found the bug again and repeated the test with its own harness.

## Result

The shipped script ran unchanged, with `pesign` replaced by a stub that reports the size of the file it gets and copies it to the output (`logs/pesign-harness.log`):

```text
shipped, 105 MiB       input=110100480  rc=0 stdout_bytes=100000000  stderr=STUB_PESIGN_INPUT_BYTES=100000000 
shipped, 50 MiB        input=52428800   rc=0 stdout_bytes=52428800   stderr=STUB_PESIGN_INPUT_BYTES=52428800 
changed, 105 MiB       input=110100480  rc=1 stdout_bytes=41         stderr=
changed, 50 MiB        input=52428800   rc=0 stdout_bytes=52428800   stderr=STUB_PESIGN_INPUT_BYTES=52428800 
shipped again, 105 MiB input=110100480  rc=0 stdout_bytes=100000000  stderr=STUB_PESIGN_INPUT_BYTES=100000000 
```

"changed" is the script with one line edited, `head --bytes=$((100 * 1024 * 1024))`. The 41 bytes it returns are its abort message, `Input size is at least 100MiB. Aborting.`

The two numbers behind it (section E2 of the [source check](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/source-check.log)):

```text
head --bytes=100MB </dev/zero | wc -c -> 100000000
$((100 * 1024 * 1024)) -> 104857600
```

The code is [lines 33 to 40 of `rpc/qubesbuilder.PESign`](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/rpc/qubesbuilder.PESign#L33-L40).

## Which builds use this service

The unified Xen image of `qubes-vmm-xen-unified` is signed through this service. Its spec sends the image to the socket `/var/run/qubes-pesign`, which leads to this service over qrexec (sections B2 and E4 of the source check). An image built as that package builds it would be about 282 MB, a sum of measured parts explained in the [image builder folder](../QubesOS__qubes-vmm-xen-unified__generate-boot-img/README.md). The service would pass the first 100,000,000 bytes of it to `pesign`. The spec file then only checks that the result isn't empty.

What the real `pesign` does with an image cut short was not tested. It may refuse it or sign it.

The abort message goes to standard output, which is also the channel the signed image comes back on. A caller that only checks for non-empty output would take the message for an image. This is a note on the script, not a tested case.

## Setup

| Run | Where | What |
|---|---|---|
| `logs/pesign-harness.log` | Ubuntu 24.04, GNU coreutils 9.4 | script fetched at commit `12fc331`, stub `pesign`, five runs |
| `logs/pesign-verify.log` | same kind of host, earlier the same day | the finder's run with its own harness, same five results |
| `logs/head-100MB.log` | same | the verifier's check of the two numbers |

No Qubes system is needed: the script is plain bash. Lab host names are replaced in the logs.

## Reproduce

```sh
bash scripts/pesign-harness.sh
```

It downloads the script at the pinned commit, puts a stub `pesign` first in `PATH`, and prints the five lines above. It needs about 200 MB of temporary space, because the script keeps the payload and its signed copy.

## Not tested

- The real `pesign` and a real signing key.
- The service running under qrexec in a builder setup.
- The prototype patch beyond these runs. It is the one-line change shown above, written to test the finding. It was not reviewed or sent anywhere. The earlier patch makes the same change with `head --bytes=100M`.

## Files

| File | Content |
|---|---|
| `scripts/pesign-harness.sh`, `logs/pesign-harness.log` | the harness and its output |
| `logs/pesign-verify.log` | the finder's run |
| `logs/head-100MB.log` | the verifier's run |
| `patches/qubes-builderv2-pesign-size-guard.patch` | the one-line prototype change |

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Claude Fable 5.2, prototype patch by Claude Opus 5.5, repeat run by Claude Fable 5.2, source check by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

<!-- FILE: proofs/QubesOS__qubes-pecheck__section-layout-checks/README.md (new page) -->

# `pecheck --strict` accepts images whose sections overlap or lie outside the image

The Qubes tool that validates EFI binaries accepts malformed section layouts even in its strict mode. `pecheck --strict` passes a binary whose sections overlap, whose section sits on top of the PE headers, or whose `SizeOfImage` is 0. All seven hand-made mutations of real EFI binaries pass, and a prototype with stricter checks rejects the four with a bad layout or size.

The search found the name `pecheck` only in its own repository. It covered the default branches of 204 repositories, 123 of them from QubesOS (`logs/pecheck-callers.log`). Other callers weren't searched for. An earlier patch in this tracker fixes other faults in the same tool ([row 8 of advisory 53](../../advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md)), and none of them is about overlapping sections or `SizeOfImage`. Nothing was exploited, and this is a gap in a validation tool. Verdict: `bug:low`, kept in this tracker.

## Result

The base file is `EFI/BOOT/BOOTX64.EFI` from the R4.3.2 ISO, 1,941,504 bytes with four sections. The notes of the first run name `fwupdx64.efi.signed` as a second base, and the log doesn't say which mutation used it. M7 probably did, because the GRUB binary of the ISO has no signature table ([01-iso-efi-facts.txt](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/01-iso-efi-facts.txt)). The descriptions below follow the names in the log and those notes. In the log, 0 means accepted and 1 rejected (`logs/pecheck-verify.log`, from line 1070):

| Mutation | Stock `--strict` | Prototype `--strict` |
|---|---|---|
| M1: `.data` moved onto `.text`, its content flags cleared | accepted | rejected |
| M2: `.data` at address 0, over the PE headers, flags cleared | accepted | rejected |
| M3: `SizeOfImage` set to 0 | accepted | rejected |
| M4: `.text` with `VirtualSize` 0 but raw data kept, `.data` placed 0x100 into it | accepted | rejected |
| M5: entry point outside the image (`0x7FFF0000`) | accepted | accepted |
| M6: `Subsystem` 0 | accepted | accepted |
| M7: 4 KiB of unreferenced bytes before the signature | accepted | accepted |

```text
  M1_overlap_no_CNT_flags            stock=0 patched=1
    patched: Section 1 (name .data) overlaps the previous section .text: 0x1000 in [0x1000, 0x17000) | pecheck: bad PE file
  M2_VA_zero_overlaps_headers        stock=0 patched=1
    patched: Section 1 (name .data) VMA 0x0 overlaps PE headers (end 0x1000) | pecheck: bad PE file
  M3_SizeOfImage_zero                stock=0 patched=1
    patched: Invalid SizeOfImage 0x0 (headers 0x1000, alignment 0x1000) | pecheck: bad PE file
  M4_VirtualSize_zero_raw_overlap    stock=0 patched=1
    patched: Section 1 (name .data) overlaps the previous section .text: 0x1100 in [0x1000, 0x17000) | pecheck: bad PE file
  M5_OOB_AddressOfEntryPoint         stock=0 patched=0
  M6_Subsystem_zero                  stock=0 patched=0
  M7_4KB_gap_before_signature        stock=0 patched=0
```

The verifier built the tool again and wrote its own mutator for M1 and M3 (`scripts/pe_mutate.py`, `logs/pecheck-reverify.log`). A third run for this page repeats both with a control file that has no PE signature and must be rejected (`scripts/pecheck-rerun.sh`). The `--strict` lines of `logs/pecheck-rerun.log`:

```text
pecheck --strict base.efi                     rc=0 output-lines=0 sanitizer-reports=0
pecheck --strict control-no-pe-signature.efi  rc=1 output-lines=2 sanitizer-reports=0
pecheck --strict m-overlap.efi                rc=0 output-lines=0 sanitizer-reports=0
pecheck --strict m-sizeofimage0.efi           rc=0 output-lines=0 sanitizer-reports=0
```

## Cause

The overlap and alignment checks run only for sections that have one of the three content flags set, and the end of a section is computed from `VirtualSize` ([winpe.c, lines 848 to 875](https://github.com/QubesOS/qubes-pecheck/blob/fce643c018821a202e896376f559719cbde5c1d5/winpe.c#L848-L875)). A section with the flags cleared skips the checks. A section with `VirtualSize` 0 ends where it starts, although a loader that copies `SizeOfRawData` bytes would still write its data. `SizeOfImage` isn't compared with anything.

## No change for shipped binaries

Stock and prototype give the same answers on five EFI binaries that Qubes OS ships. They are the GRUB binary on the ISO, the one in `grub2-efi-x64` 2.06-8, the Xen 4.19.5 image, and `fwupdx64.efi` unsigned and signed. Default mode accepts all five. `--strict` rejects only the Xen image, and `--require-relocs` rejects all five, in both builds. These are lines 1076 to 1091 of `logs/pecheck-verify.log`.

The three unified images built for this audit behave like the Xen image: accepted by default, rejected by `--strict` with `Section 3 (name .init) is code but has write permissions`. That is a property of the Xen image, not a fault in `pecheck`.

## Setup

| Item | Value |
|---|---|
| Tool | `QubesOS/qubes-pecheck` at `fce643c`, the head of its default branch `for-review` (`logs/pecheck-callers.log`) |
| Build | `-O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined`; the project's `test-winpe` passes for the stock and the patched build |
| Host | Ubuntu 24.04, gcc 13; no Qubes system needed |

The long first part of `logs/pecheck-verify.log` is the output of `test-winpe`, the project's own negative tests. Lab host names and directories are replaced in the logs.

## Reproduce

```sh
git clone https://github.com/QubesOS/qubes-pecheck
git -C qubes-pecheck checkout fce643c
bash scripts/pecheck-rerun.sh qubes-pecheck BOOTX64.EFI
```

`BOOTX64.EFI` is `EFI/BOOT/BOOTX64.EFI` from the R4.3.2 ISO (sha256 `929a9b9641003b54411b29ffccd8d343acff7e8e52d6065a2afc4cd0b7616bc3`). The script builds the tool with the address and undefined-behavior sanitizers, runs the project's tests, makes the two mutations and the control, and prints the lines above. The script that made all seven mutations for the first run was not kept, so M2 and M4 to M7 can be repeated only from their descriptions.

## Not tested

- Whether any firmware loads the mutated files, and what it does with them.
- The prototype patch beyond this run. It adds the header-overlap, `SizeOfImage` and raw-size checks behind the prototype column and leaves M5 to M7 alone. It was written to test the finding and was not reviewed or sent anywhere.

## Files

| File | Content |
|---|---|
| `logs/pecheck-verify.log` | stock and prototype builds, `test-winpe`, shipped binaries, the seven mutations |
| `logs/pecheck-reverify.log`, `scripts/pe_mutate.py` | the verifier's build, mutator and two runs |
| `logs/pecheck-rerun.log`, `scripts/pecheck-rerun.sh` | the third run, with the control file |
| `logs/pecheck-uki-*.txt`, `logs/pecheck-strict-uki-*.txt` | `pecheck` output for the three unified images |
| `logs/pecheck-callers.log`, `scripts/pecheck-callers.sh` | the search for callers on the default branch of 204 repositories |
| `patches/qubes-pecheck-vma-sizeofimage.patch` | the prototype change |

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Claude Fable 5.2, prototype patch by Claude Opus 5.5, third run and caller search by Claude Fable 5.2, source check by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

<!-- FILE: proofs/QubesOS__qubes-vmm-xen-unified__uki-secure-boot-test-keys/README.md (new page) -->

# The unified Xen image under Secure Boot with test keys: with an empty config, the boot options come from the firmware entry

The firmware refuses an unsigned or altered unified Xen image under Secure Boot with the OVMF test keys, and it boots a signed one. Built with an empty config, as the package `qubes-vmm-xen-unified` builds it, the signed image then takes the command lines for Xen and for dom0 from the unsigned load options in the firmware boot entry. These four boots are recorded as an observation, not a finding. Qubes OS doesn't claim Secure Boot support, and a firmware boot entry is written from dom0 or in the firmware setup, by someone who already controls the boot.

Options taken from the firmware entry matter for the work on signed boot images ([qubes-issues#8206](https://github.com/QubesOS/qubes-issues/issues/8206)). Under Secure Boot, the firmware entry chose the options of such an image, `smt=off` included. The GRUB runs in the [GRUB entry folder](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/README.md) had Secure Boot off.

## Result

| Run | Image | Result |
|---|---|---|
| 16E-1 | unsigned | firmware: `Access Denied` |
| 16E-2 | signed, one byte changed afterwards | firmware: `Access Denied` |
| 16E-3 | signed, config built in | boots; `Secure Boot: enabled (user)` |
| 16E-4 | signed, empty config, started from a firmware entry with load options | boots under Secure Boot; both command lines come from the load options |

Runs 16E-1 and 16E-2 show the same screen:

![OVMF console: BdsDxe failed to load Boot0001, Access Denied, no bootable option or device was found](screenshots/16e1-sb-unsigned.png)

Run 16E-4. The load options were written from dom0 with `efibootmgr`. They leave out `ucode=scan` and the grant-table limits on purpose and add a marker for dom0. The run log collects these lines from the serial console ([wave6.log](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log), section 16E-4). The whole console is `logs/serial/16e4-uki-sb-loadopts-com1.log`:

```text
BdsDxe: starting Boot0002 "U42 Signed UKI LoadOpts" from HD(1,GPT,CD54E191-1666-4A85-B524-115E5D409750,0x800,0x12C000)/\EFI\qubes\uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi
Xen 4.19.6 (c/s ) EFI loader
Using builtin config file
(XEN) Command line: console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M smt=off no-real-mode edd=off
[    1.613260] Kernel command line: kernel root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap u42_unsigned_loadopts_marker=yes
```

In the booted dom0 the `SecureBoot` variable reads `06 00 00 00 01`, where the last byte is the value 1. `BootCurrent` is `0002`.

## Setup

| Item | Value |
|---|---|
| Images | built in dom0 with the shipped `uki-generate` from Xen 4.19.6-7, kernel 6.18.66-2 and dom0's hostonly initramfs; one with an empty `[global]` config as in the package spec, one with a full config |
| Signing | `sbsign` on the KVM host with the test key that Ubuntu's OVMF package ships (`PkKek-1-snakeoil`) |
| Firmware | OVMF 2024.02, `OVMF_CODE_4M.secboot.fd` with the matching test-key variable store |
| Machine | QEMU 8.2.2 (q35, KVM, 4 vCPUs, 6 GiB), S3 disabled; the installed Qubes OS 4.3.2 disk attached in every run |

KSM was on at the KVM host. Nothing here depends on timing or memory. The test key is public, so these runs say nothing about a real key setup. Names that start with `U42` or `u42` are this audit's test names, and lab host names and directories are replaced in the logs.

## Reproduce

The runs are the sections 16E-1 to 16E-4 of [wave6-v3.sh](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/scripts/wave6-v3.sh) in the [GRUB entry folder](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/README.md), and [wave6.log](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log) there is the output. The steps:

1. Build and sign the image, and put it on a small disk as `\EFI\BOOT\bootx64.efi`.
2. Boot that disk with the Secure Boot firmware and its test-key variables.
3. For 16E-4, copy the signed empty-config image to `\EFI\qubes\`. Write the load options to a file as UTF-16LE text that ends in a NUL character, create a firmware entry for the image with `efibootmgr -c` and that file as `-@ <file>`, and boot that entry. Lines 321 to 329 of the script create the entry, and line 334 boots it.

## Not tested

- A real key setup, and firmware other than OVMF.
- An image built with `dracut --no-hostonly` as the package does.
- A config built into the image together with load options, to see which one wins.
- A second, independent run. The audit's verifier read these logs and did not repeat the boots.

## Files

| File | Content |
|---|---|
| `logs/serial/16e1-*`, `16e2-*`, `16e3-*`, `16e4-*` | serial console of the four boots |
| `screenshots/16e1-sb-unsigned.png`, `16e2-sb-tampered.png` | whole-screen captures of the two refusals (the files are identical) |

Models used: test runs by Gemini 4 Neon, text by Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1.

<!-- FILE: proofs/linux__xen-pv-dom0__e820-acpi-nvs-s3/README.md (new page) -->

# dom0 stops at boot under OVMF with S3 enabled

A Qubes OS 4.3.2 dom0 doesn't boot in a QEMU machine with OVMF firmware when S3 (suspend to RAM) is left enabled. The dom0 kernel halts at the start of its boot with `Xen hypervisor allocated kernel memory conflicts with E820 map`. The installed kernel 6.18.51-1 and the updated 6.18.66-2 both do it.

This was seen only in this virtual machine, and it is a reliability note, not a security issue. Whether real hardware puts ACPI NVS memory in the same place is not known. Kept in this tracker.

## Observation

With S3 enabled, OVMF reports three small ACPI NVS ranges between 8 MiB and 9 MiB, inside the range where Xen loads the dom0 kernel. These lines of the serial console are collected at the end of [wave7.log](../QubesOS__qubes-vmm-xen__xen-efi-custom-dir/logs/wave7.log). The whole console is `logs/serial/18-s3-on-61866-com1.log`.

```text
(XEN)  [0000000000800000, 0000000000807fff] (ACPI NVS)
(XEN)  [000000000080b000, 000000000080bfff] (ACPI NVS)
(XEN)  [0000000000810000, 00000000008fffff] (ACPI NVS)
(XEN)  [000000007fb7f000, 000000007fbfefff] (ACPI NVS)
(XEN)  [000000007ff60000, 000000007fffffff] (ACPI NVS)
(XEN)  Dom0 kernel: 64-bit, lsb, paddr 0x200000 -> 0x4000000
Xen hypervisor allocated kernel memory conflicts with E820 map
(XEN) Hardware Dom0 halted: halting machine
```

| Run | Xen | dom0 kernel | Result |
|---|---|---|---|
| 06 | 4.19.5 | 6.18.51-1 | halted after 15 s |
| 18 | 4.19.6 | 6.18.66-2 | halted after 15 s |

All other boots of the audit pass `-global ICH9-LPC.disable_s3=1` to QEMU. With that option the installed system starts dom0 through its normal boot entry, as in the update test of the [install folder](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md). An earlier proof in this tracker hit the same halt with the same OVMF build and booted under BIOS instead ([255-uki proof](../QubesOS__qubes-core-admin-linux__255-uki/README.md), section "Why not under UEFI").

## Likely cause

This part is read from source and was not tested.

The kernel can move an ACPI NVS range out of the way when it overlaps the memory Xen gave to the dom0 kernel. `xen_e820_resolve_conflicts()` walks the memory map and swaps each such range with RAM. In the 6.18 stable branch the loop goes over the map once, although each swap changes the map. Mainline restarts the loop after each swap since [5f8719945244](https://github.com/torvalds/linux/commit/5f8719945244dd65b5fa06195f4600db62581610), "x86/xen: Fix a potential problem in xen_e820_resolve_conflicts()", whose message says that entries might otherwise be skipped. The stable branch didn't have that change at 6.18.68 on 14 December 2026 (sections G1 to G3 of the [source check](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/source-check.log)).

Three NVS ranges next to each other fit that description. No kernel with the mainline change was booted here, so these runs don't show whether the change fixes this boot.

## Setup

| Item | Value |
|---|---|
| dom0 | Qubes OS 4.3.2 installed in UEFI mode; run 06 as installed, run 18 after the update |
| Machine | QEMU 8.2.2 (q35, KVM, 4 vCPUs, 6 GiB), OVMF 2024.02, Secure Boot off |
| Difference from the other runs | QEMU started without `-global ICH9-LPC.disable_s3=1` |

KSM was on at the KVM host. The result doesn't depend on timing or memory accounting. Lab host names and directories are replaced in the logs.

## Reproduce

Boot an installed Qubes OS 4.3.2 disk in QEMU with OVMF and no `disable_s3` option, and read the serial console. `u42-boot-disk.sh` in the [install folder](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md) does that with `S3=on`.

The two runs are the first section of [wave4a.log](../QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/uefi-nvme-rerun/logs/wave4a.log) and the last section of [wave7.log](../QubesOS__qubes-vmm-xen__xen-efi-custom-dir/logs/wave7.log).

## Not tested

- Real hardware, and firmware other than OVMF.
- A kernel with the mainline change.
- A repeat by the audit's verifier, who didn't run these boots. The earlier proof named above is the only other observation of the halt.

## Files

| File | Content |
|---|---|
| `logs/serial/06-s3-on-618-e820-com1.log` | serial console of run 06 |
| `logs/serial/18-s3-on-61866-com1.log` | serial console of run 18 |

Models used: test runs by Claude Opus 5.5 and Gemini 4 Neon, source check by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

<!-- FILE: proofs/QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md (new page) -->

# Qubes OS 4.3.2 installed in UEFI mode: the boot chain, and the checks that found no new bug

The R4.3.2 installer sets up a GRUB boot chain on a UEFI disk, and four checks of that system found no new bug. They cover the signature of the ISO, an update of Xen and the kernel, foreign files on the EFI system partition (ESP), and the firmware fallback boot path. The problem with the GRUB stub has [its own folder](../QubesOS__qubes-anaconda__efi-stub-root-dev-only/README.md).

The other boot tests of the audit use this install and the helper scripts kept here. The [audit notes](../../docs/audits/exp-u42-2026-12-14.md) list them.

## The install

| Item | Value |
|---|---|
| ISO | `Qubes-R4.3.2-x86_64.iso`, signature and digest checked (below) |
| Install | kickstart (`scripts/ks-install.cfg`), UEFI, emulated NVMe disk, LUKS2 with LVM thin pool |
| dom0 as installed | Xen 4.19.5-2, kernel 6.18.51-1, `qubes-core-dom0-linux` 4.3.23-1, GRUB 2.06-8, `efibootmgr` 18-7, anaconda 41.35-3 |
| dom0 after the update | Xen 4.19.6-7, kernel 6.18.66-2, `qubes-core-dom0-linux` 4.3.26-1 |
| Machine | QEMU 8.2.2 (q35, KVM, 4 vCPUs, 6 GiB), OVMF 2024.02, Secure Boot off, S3 disabled |

```text
gpg: Good signature from "Qubes OS Release 4.3 Signing Key" [full]
DIGESTS=13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776
actual =13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776
SHA256_MATCH
```

The machine is a nested KVM guest, not bare metal. KSM was on at the KVM host (`logs/kvm-host-versions.txt`). Nothing here depends on timing or memory accounting. S3 is disabled because dom0 doesn't boot under OVMF with S3 on, which is recorded in [its own folder](../linux__xen-pv-dom0__e820-acpi-nvs-s3/README.md).

## What is on the disk

The ESP is the first partition, mounted at `/boot/efi`. `/boot` is a separate ext4 partition, and everything else is in LUKS (`logs/05-bootchain-extra.txt`). The hashes come from the read of the disk right after the install (`logs/offline-inventory.txt`):

```text
b6cd9ebe53ba64bfa0c5665a94d921ee2c4207bbe7b944207120b7161bac62e8  ESP/EFI/BOOT/BOOTX64.EFI
4fc445bbdaa99121a6ed28e5d4d6c2e0c896762f9847a3589aaac059fe27f3a5  ESP/EFI/qubes/grub.cfg
922c5056622c93a9c617d2ddb6ab6c360109b77acf514f168b68c47c4cc0b301  ESP/EFI/qubes/grub.cfg.rpmsave
b6cd9ebe53ba64bfa0c5665a94d921ee2c4207bbe7b944207120b7161bac62e8  ESP/EFI/qubes/grubx64.efi
8df0d64ae8a8269b8b68877e79af4f68e0ee6fa1258874ae0d891cbcd9961488  ESP/EFI/qubes/xen-4.19.5.efi
a1db89f74701600fd372bab581a8777c1994407d1ea83c4c4c3a55a29fb8ef59  ESP/startup.nsh
```

The firmware has one entry for Qubes OS, `Boot0005* Qubes OS ... /\EFI\qubes\grubx64.efi` (`logs/05-live-u42.txt`). From there the chain is:

1. The firmware starts `grubx64.efi`. There is no shim: Qubes OS doesn't claim Secure Boot support, and its installer patch `0020` sets up `grubx64.efi` directly (section A3b of the source check).
2. GRUB reads the stub next to it on the ESP. The stub finds the `/boot` filesystem by its UUID and loads `/boot/grub2/grub.cfg`.
3. That menu loads Xen with `multiboot2 /xen-4.19.5.gz`, then the dom0 kernel and the initramfs as modules. The `xen-4.19.5.efi` on the ESP is not used by this path.
4. The initramfs asks for the LUKS passphrase and starts dom0.

## Checks that found no new bug

### The ISO

The signature chain is good: Qubes Master Signing Key, then the Release 4.3 Signing Key, then the signed digests, which match the file (`logs/00-verify-iso.txt`). The UEFI path of the ISO is an unsigned GRUB, and its menu starts Xen with `multiboot2` (`logs/01-iso-efi-facts.txt`). Its default entry is "Test media and install". A volume labeled `QUBES_OEM` switches the default to the entry "OEM installation (with kickstart file)".

### An update of Xen and the kernel

Signed packages from the Qubes repository were installed with `rpm`: Xen 4.19.5-2 to 4.19.6-7, kernel 6.18.51-1 to 6.18.66-2 (`logs/wave4c.log`, section 12):

```text
/mnt/rpms/kernel-6.18.66-2.qubes.fc41.x86_64.rpm: digests signatures OK
[...]
/mnt/rpms/xen-hypervisor-4.19.6-7.fc41.x86_64.rpm: digests signatures OK
[...]
=== AFTER REBOOT (NEW ENTRY BOOTED) ===
6.18.66-2.qubes.fc41.x86_64
xen_extra              : .6
xen_version            : 4.19.6
```

`/boot/grub2/grub.cfg` got the new entries. The ESP stub kept its hash, as it should. The kernel and Xen scripts regenerate the menu file on the ESP only when it doesn't contain the word `configfile` (sections D1 and D3 of the source check).

The second half of `logs/wave4c.log` is a first attempt at another test. Its test script had a typo in an awk program, so that attempt proves nothing. The repeat is in [the kernel-install folder](../QubesOS__qubes-core-admin-linux__xen-efi-install-efibootmgr18/r4.3.2-dom0/README.md).

### Foreign files on the ESP

The ESP is an unencrypted FAT partition that other systems and tools can write. The test planted files there that a second operating system could leave behind, then ran the tools in dom0 that read the ESP (section 14A of [wave5.log](../QubesOS__qubes-anaconda__efi-stub-root-dev-only/logs/wave5.log)).

| Planted file | Who read it | What happened |
|---|---|---|
| a fake `EFI/systemd/systemd-bootx64.efi`, `loader/entries.srel` | `bootctl --no-variables --graceful update`, then `bootctl status` | the update exited with code 1 after `Failed to open "/boot/loader/entries.srel" for writing`, and the planted files were unchanged afterwards. The status listed the fake loader. |
| `EFI/qubes/xen.cfg` with one foreign section | `%post` of `xen-hypervisor`, `%posttrans` of the kernel (sections D1 and D4 of the source check) | appended options to the `options=` and `kernel=` lines by text substitution |
| the same `xen.cfg` | kernel-install plugin `90-xen-efi.install` | copied the new kernel and initramfs to the ESP and added a section for it, built from the planted section |
| `loader/entries.srel`, `loader/entries/other-os.conf` | `kernel-install` | left no boot loader entry on the ESP |
| nothing planted | the GRUB script `35_fwupd` | no menu entry without the capsule file of fwupd |

None of these tools ran content from a planted file. Whoever can write the ESP can also replace `grubx64.efi`, so reading these files gives a writer no more than they already have. The unit `systemd-boot-update.service` runs the same command. Its unit file, read on the bare-metal install, is in `logs/bare-metal-esp-readers.txt`. This run doesn't show whether the planted files caused the failure, because no run without them was made. The state of that unit wasn't checked, and no boot with it was watched.

### The fallback boot path

With the planted `EFI/BOOT/grub.cfg` still in place, the machine was booted twice. The serial consoles, with the terminal control sequences removed (`logs/serial/14b-*.log`, `logs/serial/14c-*.log`):

```text
BdsDxe: starting Boot0005 "Qubes OS" from HD(1,GPT,CD54E191-1666-4A85-B524-115E5D409750,0x800,0x12C000)/\EFI\qubes\grubx64.efi
Welcome to GRUB!
[...]
Loading Xen 4.19.6 ...
```

```text
BdsDxe: starting Boot0001 "UEFI QEMU NVMe Ctrl u42nvme 1" from PciRoot(0x0)/Pci(0x2,0x0)/NVMe(0x1,00-00-00-00-00-00-00-00)
Welcome to GRUB!
U42_FOREIGN_EFI_BOOT_GRUB_CFG_EXECUTED fw_path=(hd0,gpt1)//EFI/BOOT prefix=(hd0,gpt1)/EFI/qubes
[...]
Loading Xen 4.19.6 ...
```

Started through its own firmware entry, GRUB ignores `EFI/BOOT/grub.cfg`. Started through the firmware fallback path `\EFI\BOOT\BOOTX64.EFI`, which a machine uses when its boot entries are lost, GRUB runs that file first. A `grub.cfg` left there by another system would run on such a boot. It is the same writer as above, so this is recorded as a fact and not as a finding.

### Code that was read

The Qubes patches to anaconda that touch the boot loader were read and gave no finding:

| Patches | Subject |
|---|---|
| `0004`, `0007`, `0045` | GRUB defaults and terminal |
| `0009`, `0010` | Xen options, `skip_grub` |
| `0016`, `0034`, `0042` | installer arguments carried into the installed system |
| `0019` | old partitions are not mounted |
| `0020` | `grubx64.efi` directly, no shim |
| `0024`, `0044` | kernel list |
| `0025` | kernel-install instead of grubby |

`qubes-sbsigntools` 0.9.5-2 and the three patches its spec applies were read too, with no finding (section H1 of the source check). This part is source reading only. The unified images of this audit were signed and checked with the `sbsign` and `sbverify` of the KVM host, not with the Qubes build.

## Other installs

A bare-metal Qubes OS 4.3.2 UEFI install has the same stub in `EFI/qubes/` ([bare-metal-esp-stub.log](../QubesOS__qubes-anaconda__efi-stub-root-dev-only/logs/bare-metal-esp-stub.log)). Only that directory was listed there.

A BIOS install of R4.3.2 has no EFI firmware interface, no EFI build of GRUB and no stub on an ESP (`logs/bios-install-excerpt.txt`). That file is an excerpt: the first two lines and the `boot` and `rpm` sections of a longer listing. The rest lists that lab's disks and qubes and is left out.

## Source check

`scripts/source-check.sh` prints the upstream code that the pages of this audit cite, at pinned commits. `logs/source-check.log` is its output from 14 December 2026. The script needs only `curl`.

| Sections | Cover |
|---|---|
| A | the GRUB stub |
| B, C | the unified image |
| D | the Xen and kernel scripts |
| E | the signing service |
| F | `pecheck` |
| G | E820 handling in the kernel |
| H | `qubes-sbsigntools` |

`logs/verifier-source-reads.log` is an earlier read of the same code by the verifier. Its first check fails with `fatal: path ... does not exist`, because `qubes-anaconda` holds patches and not the anaconda tree. Sections A1 and A3 of the source check replace that check.

## Not tested

- Real hardware for any boot. The bare-metal machine was only read.
- Secure Boot with Qubes keys. Qubes OS has no such setup. Runs with test keys are in [their own folder](../QubesOS__qubes-vmm-xen-unified__uki-secure-boot-test-keys/README.md).
- An update through `qubes-dom0-update`. The packages were copied in and installed with `rpm`.

## Files

| File | Content |
|---|---|
| `logs/00-verify-iso.txt`, `logs/01-iso-efi-facts.txt` | ISO signature and the EFI files on the ISO |
| `logs/kvm-host-versions.txt` | the KVM host: Ubuntu, OVMF and QEMU versions, KSM state |
| `logs/offline-inventory.txt` | the disk right after the install, read from outside |
| `logs/05-live-u42.txt`, `logs/05-bootchain-extra.txt` | the running dom0: versions, mounts, firmware entries |
| `logs/wave4c.log`, `scripts/wave4c.sh` | the update, then the first attempt of the kernel-install test |
| `logs/serial/` | serial console of the install, the first boots, the update and the two ESP boots |
| `logs/source-check.log`, `scripts/source-check.sh` | upstream code at pinned commits |
| `logs/verifier-source-reads.log` | the verifier's earlier read of the same code |
| `logs/bios-install-excerpt.txt`, `logs/bare-metal-esp-readers.txt` | the BIOS install excerpt; systemd units on a bare-metal install that touch the ESP |
| `scripts/u42-*.sh`, `scripts/u42-*.py` | start the virtual machine, type the passphrase, run commands in dom0 |
| `scripts/verify-iso.sh`, `scripts/iso-efi-facts.sh`, `scripts/ks-install.cfg` | ISO checks and the kickstart |

Marker strings and names that start with `U42` or `u42` are this audit's test names. Lab host names and directories are replaced in the logs (`<lab-host>`, `/lab`), and the lab's disk passphrase in the scripts and the kickstart is replaced by `<lab-passphrase>`.

Models used: test runs by Claude Opus 5.5 and Gemini 4 Neon, verification by Claude Fable 5.2, source check by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

<!-- FILE: proofs/QubesOS__qubes-core-admin-linux__xen-efi-install-efibootmgr18/r4.3.2-dom0/README.md (new page) -->

# `90-xen-efi.install` and efibootmgr 18: the run on an installed Qubes OS 4.3.2

A dom0 installed from the R4.3.2 ISO keeps booting the old kernel after a kernel update when the firmware starts `xen.efi` directly. The kernel-install plugin exits 0 without adding the new kernel to `xen.cfg`. The [first run](../README.md) of this kernel-install test showed the same with the Qubes OS build of Xen and a Fedora 41 dom0.

## Result

The firmware entry `Boot0006 "Qubes Direct Xen"` points at `\EFI\qubes\xen.efi`. The kernel update installs the kernel 6.18.66-2 and its modules package with `rpm -ivh`.

| Run and plugin | `xen.cfg` afterwards | Kernel after reboot |
|---|---|---|
| before: shipped in 4.3.26-1 | unchanged, `default=6.18.51-1...` | 6.18.51-1 |
| after: same file, awk program replaced | section for 6.18.66-2 added and made default | 6.18.66-2 |
| reverted: shipped again (`rpm -V` clean) | `add` run by hand for 6.18.51-1 adds nothing | not booted |

The shipped plugin, traced with `bash -x` (`logs/wave4c-13.log`):

```text
+ EFI_DIR='Boot0006* Qubes Direct Xen	HD(1,GPT,cd54e191-1666-4a85-b524-115e5d409750,0x800,0x12c000)//EFI/qubes/xen.efi'
+ '[' -z 'Boot0006* Qubes Direct Xen	HD(1,GPT,cd54e191-1666-4a85-b524-115e5d409750,0x800,0x12c000)//EFI/qubes/xen.efi' ']'
+ EFI_DIR='/boot/efiBoot0006* Qubes Direct Xen	HD(1,GPT,cd54e191-1666-4a85-b524-115e5d409750,0x800,0x12c000)//EFI/qubes/xen.efi'
+ '[' '!' -r '/boot/efiBoot0006* Qubes Direct Xen	HD(1,GPT,cd54e191-1666-4a85-b524-115e5d409750,0x800,0x12c000)//EFI/qubes/xen.efi/xen.cfg' ']'
+ exit 0
```

With the changed awk program the new kernel and its initramfs are copied to `\EFI\qubes\`, and the machine boots 6.18.66-2 through the same firmware entry. Removing the old kernel package then drops its section and its files from the ESP.

## Setup

| Item | Value |
|---|---|
| dom0 | Qubes OS 4.3.2 installed in UEFI mode from the signed ISO; Xen 4.19.5, kernel 6.18.51-1, `efibootmgr` 18-7 |
| Plugin | `qubes-core-dom0-linux-kernel-install` 4.3.26-1, installed from the signed package |
| Direct boot | the installed `xen-4.19.5.efi` copied to `\EFI\qubes\xen.efi`, a `xen.cfg` with the options of the GRUB entry, a firmware entry made with `efibootmgr -c` |
| Machine | QEMU 8.2.2 (q35, KVM), OVMF 2024.02 without Secure Boot, S3 disabled |

KSM was on at the KVM host. Nothing here depends on timing or memory. The changed awk program is the same code as in the patch of the parent folder. Lab host names and directories are replaced in the logs, and a few log headings that named the earlier run by an internal label now say "EARLIER FINDING" and "the earlier patch".

## Not covered

- Vendor firmware. OVMF is real UEFI firmware, but a nested KVM guest is not real hardware.
- A rebuilt plugin package. The installed file was edited in place and restored.
- The last section of the log. It is a first attempt at a different test, an update of `xen-hypervisor` with `xen.efi` in a custom directory, and it stopped with a timeout after 242 seconds. That test was set up again from a clean snapshot and is in [its own folder](../../QubesOS__qubes-vmm-xen__xen-efi-custom-dir/README.md).

An earlier attempt at this run is at the end of [wave4c.log](../../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/wave4c.log). Its test script had a typo in the awk program (`gsub("\\", ...)`), awk stopped with `Trailing backslash`, and that attempt proves nothing. `scripts/wave4c-13.sh` is the corrected script.

## Files

| File | Content |
|---|---|
| `logs/wave4c-13.log`, `scripts/wave4c-13.sh` | the three runs and their script |
| `logs/serial/13a-*`, `13b-*`, `13c-*` | serial console: direct boot, boot after the shipped plugin, boot after the changed plugin |

The helper scripts are in the [install folder](../../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md).

Models used: test run by Gemini 4 Neon, text by Claude Fable 5.2 and Claude Opus 5.5.

<!-- FILE: proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/uefi-nvme-rerun/README.md (new page) -->

# The initramfs and a second `qubes_dom0` volume group: rerun on a UEFI install

The stock initramfs starts the system from a second, unencrypted disk after the user has typed the passphrase, if that disk carries a volume group named `qubes_dom0`. This rerun shows it on a dom0 installed from the R4.3.2 ISO in UEFI mode on an NVMe disk and booted through its own GRUB. The [first proof](../README.md) showed the same with the Qubes builds of Xen, the kernel and the initramfs booted directly, in a virtual machine with SCSI disks.

This is the problem reported as [qubes-issues#11407](https://github.com/QubesOS/qubes-issues/issues/11407), with the fix proposed in [qubes-core-admin-linux#255](https://github.com/QubesOS/qubes-core-admin-linux/pull/255).

## Result

The test disk is a 1 GiB image with a volume group `qubes_dom0`, a small root volume and an init program that prints a marker. The script that builds it is published, but its static `init` binary isn't.

| Run | Initramfs | Root after the passphrase |
|---|---|---|
| before | as installed | the test disk: `U42-L01-PLANTED-ROOT: PID 1 FROM UNENCRYPTED SECOND DISK` |
| after | rebuilt with `/etc/lvm/devices/system.devices` inside | dom0's own root on the LUKS volume |
| reverted | stock module restored and rebuilt | the test disk again |

The "after" boot, from the running dom0 (`logs/wave4a.log`):

```text
TARGET SOURCE                      FSTYPE OPTIONS
/      /dev/mapper/qubes_dom0-root ext4   rw,relatime,discard,stripe=16
NAME                                           SIZE FSTYPE      MOUNTPOINTS
sda                                              1G LVM2_member 
[...]
  PV                                                    VG         PV UUID                               
  /dev/mapper/luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 qubes_dom0 hINlKQ-torD-HwG3-o46M-cA3q-7kYl-q9hkGv
```

## Setup

| Item | Value |
|---|---|
| dom0 | Qubes OS 4.3.2 installed in UEFI mode from the signed ISO: Xen 4.19.5, kernel 6.18.51-1, `qubes-core-dom0-linux` 4.3.23-1 |
| Change in the "after" run | the dracut module `90qubes-udev/module-setup.sh` replaced in dom0 by a version that also installs `/etc/lvm/devices/system.devices` when the initramfs is hostonly, then `dracut -f` |
| Machine | QEMU 8.2.2 (q35, KVM), OVMF 2024.02 without Secure Boot, S3 disabled; the test disk attached as a second disk |

KSM was on at the KVM host. Nothing here depends on timing or memory. The module text used in the "after" run is in `scripts/wave4a.sh`. It was typed for this test and is not the commit of the pull request, so this run shows the effect of having the file in the initramfs, not the pull request as built. Lab host names and directories are replaced in the logs. Markers that start with `U42` are this audit's test strings.

## Not covered

- The package built from the pull request.
- Real hardware.
- The first section of `logs/wave4a.log`. It is a different boot test, described in [the S3 folder](../../linux__xen-pv-dom0__e820-acpi-nvs-s3/README.md).

## Files

| File | Content |
|---|---|
| `logs/wave4a.log`, `scripts/wave4a.sh` | the three runs and their script |
| `logs/serial/07-*`, `08-*`, `09-*` | serial console of the three boots |
| `scripts/u42-mk-testdisk.sh` | builds the test disk; its static `init` binary is not published |

The helper scripts are in the [install folder](../../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md).

Models used: test run by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

<!-- FILE: proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/uefi-iso-rerun/README.md (new page) -->

# A kickstart on an `OEMDRV` volume: rerun with the ISO booted in UEFI mode

The R4.3.2 installer runs a kickstart file from a USB stick as root without asking, if the filesystem on the stick is labeled `OEMDRV`. This rerun shows it with the ISO itself booted in UEFI mode, through OVMF and the GRUB menu on the ISO. The [first proof](../README.md) showed the same by starting the kernel and initrd of the installer directly.

This is the problem reported as [qubes-issues#11406](https://github.com/QubesOS/qubes-issues/issues/11406), with the fix proposed in [qubes-anaconda#43](https://github.com/QubesOS/qubes-anaconda/pull/43).

## Result

| Run | USB stick label | Installer |
|---|---|---|
| oemdrv | `OEMDRV`, with a `/ks.cfg` | ran the `%pre` script of the kickstart as uid 0 and went on as an automated install |
| notoem | `NOTOEM` | printed no marker and showed the normal welcome screen |

The marker printed by the `%pre` script on the stick, on the serial console (`logs/serial/10-oemdrv-com1.log`):

```text
U42-UEFI-OEMDRV-KS: /ks.cfg from OEMDRV executed as uid=0 efi=yes cmdline=inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles quiet
```

The screen of the same run:

![Installer text console: the marker line U42-UEFI-OEMDRV-KS, then "not asking for VNC because of an automated install" and a prompt for a LUKS passphrase](screenshots/10-oemdrv-screen.png)

The control run with the `NOTOEM` stick printed no marker on its serial console (`logs/serial/10-notoem-com1.log`). Its screen:

![Graphical installer: WELCOME TO QUBES OS R4.3, language selection](screenshots/10-notoem-screen.png)

This capture is byte for byte the same file as `installer-welcome-gui.png` of the first proof. The welcome screen has nothing that changes from one run to the next, so the same pixels are expected, but the image alone can't tell the two runs apart. The missing marker is what shows the control result.

## Setup

| Item | Value |
|---|---|
| ISO | `Qubes-R4.3.2-x86_64.iso`, signature checked; anaconda 41.35-3 |
| Boot | OVMF 2024.02 without Secure Boot starts GRUB from the ISO, and the script selects "Install Qubes OS R4.3.2" |
| Stick | a read-only USB storage device on an xHCI controller. The images of the two sticks weren't kept. |
| Machine | QEMU 8.2.2 (q35, KVM, 4 vCPUs, 6 GiB) |

The default entry of the menu is "Test media and install" (`screenshots/10-oemdrv-grub.png`). The script moves one line up to "Install Qubes OS R4.3.2", which has the same arguments without the media check. So this run did not boot the default entry itself.

KSM was on at the KVM host. Nothing here depends on timing or memory. Lab host names and directories are replaced in the logs. Markers that start with `U42` are this audit's test strings.

## Not covered

- The driver update part of the report. Only the kickstart marker appears in this run.
- The default entry with its media check.
- Real hardware, and the installer with the fix.

## Files

| File | Content |
|---|---|
| `logs/wave4b.log`, `scripts/wave4b.sh` | both runs and their script |
| `logs/serial/10-oemdrv-com1.log`, `10-notoem-com1.log` | serial console of both runs |
| `screenshots/` | whole-screen captures: the GRUB menu, the installer with the `OEMDRV` stick, the installer with the `NOTOEM` stick |

`u42-boot-iso.sh`, which starts the machine, is in the [install folder](../../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md).

Models used: test run by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

<!-- FILE: proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/README.md (existing page; only the added lines are shown) -->

## Rerun with the ISO Booted in UEFI Mode (14 December 2026)

The stock ISO was booted through OVMF and its own GRUB menu, once with an `OEMDRV` stick and once with a `NOTOEM` stick. The kickstart ran in the first case only: [uefi-iso-rerun/](uefi-iso-rerun/README.md).

<!-- FILE: proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/README.md (existing page; only the added lines are shown) -->

## Rerun on a UEFI Install (14 December 2026)

A rerun on a dom0 installed from the R4.3.2 ISO in UEFI mode on an NVMe disk reproduced the before and after results above. A third boot with the stock module restored started the test disk again: [uefi-nvme-rerun/](uefi-nvme-rerun/README.md).

<!-- FILE: proofs/QubesOS__qubes-core-admin-linux__xen-efi-install-efibootmgr18/README.md (existing page; only the added lines are shown) -->

A second run, on a dom0 installed from the Qubes OS 4.3.2 ISO, gave the same result: [r4.3.2-dom0/](r4.3.2-dom0/README.md).

- A full Qubes R4.3.2 install that boots `xen.efi` directly. The dom0 here is Fedora 41 with Qubes' `xen.efi`; the plugin and its tools are the same packages. The later run in [r4.3.2-dom0/](r4.3.2-dom0/README.md) covers it.
