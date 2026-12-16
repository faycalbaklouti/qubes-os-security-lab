# Fresh UEFI installs of Qubes OS 4.3.2 boot through a GRUB stub without `--root-dev-only`

A second disk can supply the boot menu of a UEFI install made from the R4.3.2 ISO. GRUB takes its menu from the first disk it finds with the filesystem UUID of `/boot`, even a USB stick or a second internal disk. The Qubes GRUB package writes a stub that refuses a USB stick with that UUID (`--root-dev-only`). The installer then overwrites it with its own stub, which doesn't have the option.

This is a missing hardening option, not a security issue under the Qubes threat model. A qube controlling a USB stick would also need the UUID. None of the interfaces checked below revealed it. Verdict: `bug:low`, kept in this tracker.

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

`root=hd1,gpt1` is the installed disk that GRUB started from, and `prefix=(hd0,gpt1)/grub2` is the extra disk. GRUB numbered the extra disk first in all four runs that reached the marker, whether its controller came before or after the NVMe disk on the PCI bus. If GRUB found the installed `/boot` first, the extra disk would have no effect. That didn't happen here.

Runs 15A-1 and 15A-2, and runs 15C-1a and 15C-1b, differ only in the PCI order of the two controllers. In 15C-3a the stick has no partition table, and in 15C-3b it has an empty GPT. In run 15C-2 an internal duplicate still won, because the option checks USB devices only. That is how [patch 0361](https://github.com/QubesOS/qubes-grub2/blob/00e34f13235d39f81fa0130500db43aa803c8a60/0361-cmd-search-Rework-of-CVE-2023-4001-fix.patch) works, a Red Hat patch that the Qubes GRUB package carries. Its message says the stricter first version broke RAID setups (section A6 of the [source check](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/source-check.log)).

## Check your own system

In dom0:

```sh
sudo grep -c root-dev-only /boot/efi/EFI/qubes/grub.cfg
```

`0` means the stub lacks the option, as the installer writes it. `1` means the option is there, as the GRUB package writes it or as someone added it by hand. A BIOS install has no such file and isn't affected.

Against a qube that controls a USB stick, such as sys-usb, the option makes GRUB refuse the stick: it did so in runs 15C-1a and 15C-1b. Without the option, the stick supplies the boot menu if it carries the UUID and GRUB finds it before the internal disk, as it did in every run here. Against a person at the keyboard, it matters only with a GRUB password and a locked firmware boot order. [CVE-2023-4001](https://nvd.nist.gov/vuln/detail/CVE-2023-4001) gets around such a password with a USB disk, and the option closes that path. A default install has no GRUB password, so that person can already edit the boot entry.

The test used the command below, which gives the same `search` line as the stub of the GRUB package. It is not a tested fix, so read the note on the NULL-pointer fix under "Not tested" before you use it:

```sh
sudo sed -i 's/^search --no-floppy --fs-uuid/search --no-floppy --root-dev-only --fs-uuid/' /boot/efi/EFI/qubes/grub.cfg
```

## Which program writes the stub

Two programs write `EFI/qubes/grub.cfg` during an install.

1. `grub2-common` 2.06-8 runs its `%posttrans` script at the end of the package transaction. It writes a stub whose first line is `search --no-floppy --root-dev-only --fs-uuid --set=dev ...` and keeps the full menu as `grub.cfg.rpmsave` ([spec, lines 1148 to 1190](https://github.com/QubesOS/qubes-grub2/blob/00e34f13235d39f81fa0130500db43aa803c8a60/grub2.spec.in#L1148-L1190)). Qubes OS added the option on purpose ([qubes-grub2#17](https://github.com/QubesOS/qubes-grub2/pull/17), commit `fb08091` in section A11).
2. The boot loader step in the installer then writes the file again. `EFIGRUB.write_config()` in anaconda 41.35 writes `search --no-floppy --fs-uuid --set=dev ...` ([efi.py, lines 180 to 203](https://github.com/rhinstaller/anaconda/blob/4dff289f11d954babafc8895e2c643f22d841984/pyanaconda/modules/storage/bootloader/efi.py#L180-L203)). Of the Qubes patches to anaconda, only `0020` touches that file, and it doesn't change this method.

The stub is one minute newer than the saved menu, and its four lines are the ones that code writes ([offline-inventory.txt](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/offline-inventory.txt)):

```text
       66 4 -rwxr-xr-x 1 root root 144 Dec 14 13:20 ESP/EFI/qubes/grub.cfg
[...]
       69 8 -rwxr-xr-x 1 root root 7701 Dec 14 13:19 ESP/EFI/qubes/grub.cfg.rpmsave
[...]
=== ESP EFI/qubes/grub.cfg ===
search --no-floppy --fs-uuid --set=dev 05d5e15e-8fac-445b-9830-5307c9c2d963
set prefix=($dev)/grub2

export $prefix
configfile $prefix/grub.cfg
```

The empty line probably comes from the trailing newline in `grub2-mkrelpath` output. The installer keeps it and the GRUB package script drops it (section A4, line 1172). With that newline, the lines add up to the 144 bytes of the file.

A bare-metal Qubes OS 4.3.2 UEFI install has the same 144-byte stub with no `--root-dev-only`, written four minutes after `grub.cfg.rpmsave`. The read is in `logs/bare-metal-esp-stub.log`.

The package script rewrites the stub only when `grub2-common` is installed or updated again, and the R4.3 repositories have nothing newer than 2.06-8 (section A9 of the [source check](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/source-check.log)). Upstream anaconda no longer writes its own stub: its `main` branch calls a `gen_grub_cfgstub` script from the GRUB package instead (section A2). The Qubes GRUB package doesn't ship that script (section A10).

## Why this is `bug` and not `sec`

| Ground | What the evidence says |
|---|---|
| Attacker and what they control | Someone who can have a disk present at boot and who knows the `/boot` UUID. A qube can supply the disk: sys-usb writes any USB stick, and a qube can give a disk attached with `qvm-block` any filesystem UUID (`logs/uuid-exposure.log`). None of the interfaces checked gave a qube the UUID. |
| Boundary | Qube to dom0, but only for a qube that knows the UUID: its stick would then supply the dom0 boot menu. On a default install, someone at the keyboard can already change the boot, because `/boot` and the ESP are unencrypted and there is no GRUB password. |
| Precondition | A UEFI install from the R4.3.2 ISO, the UUID, and a prepared disk that GRUB finds before the internal one (always the case under OVMF here). The UUID is drawn at random when the installer makes the filesystem. |
| What was shown | The boots above under OVMF, the same stub on a bare-metal install, and no trace of the UUID in what a named disposable could read. |

The verifier collected what a named disposable can read and what dom0 publishes for it, then searched all of it for dom0's `/boot` UUID (`logs/uuid-exposure.log`). This check ran on a second 4.3.2 system that boots with BIOS. The verifier judged the result applicable to UEFI because the `/boot` UUID and these interfaces are the same:

```text
qube: qubesdb-multiread / bytes=591 matches_dashed=0 matches_plain=0
qube: xenstore (all readable trees) bytes=277 matches_dashed=0 matches_plain=0
qube: cmdline, dmesg, journal bytes=152782 matches_dashed=0 matches_plain=0
qube: /sys/hypervisor, dmi, its own disks bytes=3328 matches_dashed=0 matches_plain=0
qube: qubes.GetDate reply bytes=15 matches_dashed=0 matches_plain=0
[...]
dom0: grub.cfg + fstab (control) bytes=11991 matches_dashed=9 matches_plain=0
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
- The NULL-pointer fix (patch 0279). The Qubes GRUB package 2.06-8 has the USB check of patch 0361 but not the later fix "cmd/search: Fix a possible NULL ptr dereference". The main branch of `qubes-grub2` already carries it as patch 0279, but the R4.3 branch doesn't (sections A5 to A7 of the source check). The patch message says the search code may dereference a NULL pointer when reading a partition's UUID. Runs 15C-3a and 15C-3b tried a USB device without a filesystem, and GRUB went on to start Xen and the dom0 kernel. Both serial logs end at `about to get started...`, where the runs stopped. OVMF doesn't trap a NULL access by default, so these runs neither confirm nor rule out a boot failure on firmware that does.
- Installs made from earlier R4.3 ISOs. Going by the package script, a later GRUB update would have replaced their installer stub with the package stub (section A4, lines 1166 to 1190).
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
