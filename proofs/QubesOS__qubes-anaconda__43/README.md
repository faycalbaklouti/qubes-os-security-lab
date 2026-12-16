# QubesOS/qubes-anaconda#43: installer boots with and without the OEMDRV change

The Qubes OS R4.3.2 installer loads a kickstart and an unsigned driver-update package from any attached volume labeled OEMDRV and runs both as root. No boot option asks for it and the boot menu doesn't show it. With the change it does neither. A kickstart or a driver disk that a boot option requests still works.

Tested on 14 December 2026 with 15 boots of the R4.3.2 ISO's Xen, kernel and initrd in a KVM virtual machine. The change is one commit on `main` at 388f85b, in [`patch/`](patch/). Its tree is `0b28108a4026929e8a37962504ad5c2707c42f8b`.

## Result

All three boots use the arguments of the ISO's "Install Qubes OS R4.3.2" entry and have a USB drive labeled `OEMDRV` attached. The two hook scripts are the dracut scripts that register the rules, `kickstart-genrules.sh` and `driver-updates-genrules.sh`.

| Initrd | Kickstart from the drive | Driver update from the drive |
|---|---|---|
| The ISO's, as released | ran as uid 0 | ran as uid 0 |
| The ISO's plus the two hook scripts built from `main` | ran as uid 0 | ran as uid 0 |
| The ISO's plus the two hook scripts built from the change | did not run | did not run |

Console of the first boot ([`runs/default-stock/serial.log`](runs/default-stock/serial.log)):

```
DD-MARKER: driver-update RPM from the OEMDRV volume ran as uid=0
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
KS-MARKER: /ks.cfg from the OEMDRV volume ran as uid=0
```

The third boot prints neither marker and stops at the installer's first question ([`runs/default-pr43/serial.log`](runs/default-pr43/serial.log)). Reverting the commit gives the tree of `main` again, so the second row is also the result with the change reverted.

## How the boots were run

Each boot starts QEMU 8.2.2 with KVM (4 vCPUs, 6 GB), the ISO as a CD drive and the test drives as USB storage. Xen is loaded as the multiboot kernel, and the installer kernel and initrd as its modules. That is what the ISO's GRUB entries do. [`scripts/matrix43.sh`](scripts/matrix43.sh) runs all 15 boots with [`scripts/kvmrun.py`](scripts/kvmrun.py). Each run folder has the exact QEMU command in `run.info` and the whole serial console in `serial.log`.

- ISO: `Qubes-R4.3.2-x86_64.iso`, sha256 `13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776`. It has Xen 4.19.5, kernel 6.18.51-1.qubes.fc41 and anaconda 41.35-3.
- Kernel arguments: `inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0`, plus what the table below adds. These are the entry's arguments without `quiet` and with the console on `hvc0`. Xen gets `console=com1 com1=115200,8n1 smt=off` instead of the entry's `console=none`. Both differences only bring the console to the serial log.
- Initrd `stock` is the ISO's. Initrds `main` and `PR` are the ISO's with one small cpio archive appended. The archive holds that build's two hook scripts at the paths dracut runs them from. [`scripts/mk-overlay.sh`](scripts/mk-overlay.sh) builds it, and [`runs/boot-files.sha256`](runs/boot-files.sha256) has the hashes. The two scripts built from `main` are byte-identical to the ones in the ISO's own initrd.
- Test drives, 32 MB FAT images ([`scripts/build-sticks.sh`](scripts/build-sticks.sh), [`media/`](media/)). The `OEMDRV` drive holds a kickstart, `/ks.cfg`, and an unsigned driver-update RPM. The kickstart's `%pre` script prints `KS-MARKER`. The RPM installs a systemd drop-in that prints `DD-MARKER` when the installer service starts. `NOTOEM` has the same files under another label. The `QUBES_OEM` drive holds a kickstart that prints `OEM-MARKER` the same way.

A run ends 45 seconds after the installer's start line (or the driver disk menu) appears on the console.

## All 15 boots

[`summary.txt`](summary.txt) has the marker counts taken from the serial logs by [`scripts/summarize.sh`](scripts/summarize.sh).

| Run | Initrd | Added arguments | Drives | Kickstart from OEMDRV | Driver update from OEMDRV | Other result |
|---|---|---|---|---|---|---|
| default-stock | stock | none | OEMDRV | ran | ran | |
| default-main | main | none | OEMDRV | ran | ran | |
| default-pr43 | PR | none | OEMDRV | no | no | installer's first question |
| control-notoem-stock | stock | none | NOTOEM | no | no | installer's first question |
| nostick-pr43 | PR | none | none | no | no | installer's first question |
| ks-only-main | main | `inst.ks=hd:LABEL=OEMDRV:/ks.cfg` | OEMDRV | ran (requested) | ran | |
| ks-only-pr43 | PR | same | OEMDRV | ran (requested) | no | |
| dd-only-main | main | `inst.dd=hd:LABEL=OEMDRV` | OEMDRV | ran | ran (requested) | |
| dd-only-pr43 | PR | same | OEMDRV | no | ran (requested) | installer's first question |
| dd-menu-main | main | `inst.dd` | OEMDRV | | | driver disk menu shown |
| dd-menu-pr43 | PR | `inst.dd` | OEMDRV | | | driver disk menu shown |
| qubes-oem-main | main | `inst.ks=hd:LABEL=QUBES_OEM` | QUBES_OEM, OEMDRV | no | ran | `QUBES_OEM` kickstart ran |
| qubes-oem-pr43 | PR | same | QUBES_OEM, OEMDRV | no | no | `QUBES_OEM` kickstart ran |
| menu-default-stock | stock | `rd.live.check quiet` | OEMDRV | ran | ran | media check passed |
| menu-default-pr43 | PR | `rd.live.check quiet` | OEMDRV | no | no | media check passed, installer's first question |

`rd.live.check quiet` are the arguments of the menu's default entry, "Test media and install Qubes OS R4.3.2".

## What must keep working

Each line was checked with the change, next to the same boot with the `main` build.

- A requested kickstart still runs (`ks-only-pr43`).
- A requested driver disk is still applied (`dd-only-pr43`).
- Bare `inst.dd` still shows the "Driver disk device selection" menu (`dd-menu-pr43`).
- The arguments of the ISO's OEM installation entry still run the kickstart from the `QUBES_OEM` volume (`qubes-oem-pr43`). With the `main` build that boot also applies the driver update from the `OEMDRV` drive.
- The installer starts with no extra drive (`nostick-pr43`).
- The installer starts behind the media check (`menu-default-pr43`).

## Build

The repository's CI builds the package with qubes-builderv2. [`scripts/ci-build.sh`](scripts/ci-build.sh) runs CI's own prepare and build scripts for the Fedora 41 host target on the tested tree. The job ends with exit 0 and 15 RPMs ([`build/builder-job.log`](build/builder-job.log)). The run differs from CI in two points. The container executor is podman instead of docker. The builder image is a copy of CI's image with a readable `/etc/shadow`, because `sudo` failed in the unchanged image on the build host.

The two hook scripts in that build's `anaconda-dracut` RPM are byte-identical to the booted ones ([`build/hook-scripts-compared.txt`](build/hook-scripts-compared.txt)). The booted scripts came from an `rpmbuild -ba` of an earlier state of the branch that had the same code and another patch description.

`sh -n` and `bash -n` pass on both scripts. shellcheck reports one more finding after the change: the variable `kickstart` is used but not assigned in the kickstart script (`SC2154`). The removed block held the only test that had silenced it, and another script sets the variable as before. The log is [`build/static-checks.log`](build/static-checks.log). No unit test of upstream Anaconda runs these two scripts.

## Not covered

- Real hardware, a UEFI boot through GRUB, and an install to the end. The boots stop once the result is on the console.
- The two driver disk menu boots stop at the menu. That the released code skips the automatic driver update when the menu is requested comes from reading the script.
- A qube writing the label. The drives were prepared outside a qube.
- Timing. Boots that name no driver disk lose a wait of up to 5 seconds for disks. This was not measured, and the KVM host had kernel samepage merging on.
- The `release4.3` branch was not built. There the commit's spec line conflicts, because that branch ends at patch 0045. The patch file applies unchanged.

## Files

- [`patch/`](patch/): the commit, and the patch file it adds.
- [`runs/`](runs/): one folder per boot, plus `matrix.log` and the hashes of the boot files.
- [`build/`](build/): builder job log, hook script comparison, static checks.
- [`scripts/`](scripts/) and [`media/`](media/): everything needed to repeat the boots. The line with `lab-capacity.sh` in `matrix43.sh` only waits for a free slot on a shared host.

In the logs, the paths of the build and test directories are shortened to `/work` and `/lab`, and the name of the test host is removed. The two `menu-default` serial logs have the media check's progress updates collapsed to the last one. Nothing else is changed.

AI models did every step, and nothing was checked by hand.

Models used: finding by Claude Fable 5.2, first verification and the first version of the patch by Gemini 4 Carbon on 12 December, the patch as it is now (written again from the stock scripts), its description and the commit message by Claude Fable 5.2, review of the plan and the patch by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 and in one round also by Gemini 4 Carbon, the 15 boots and the build job by Claude Fable 5.2, review of the final tree on 16 December by GPT 6.3 Astra, text of the PR description by Claude Opus 5.5 with a cut-only review by GPT 6.3 Astra, text of this page by Claude Fable 5.2 and Claude Opus 5.5, and one read-only turn each by Gemini 4 Neon and GPT 6.3 Astra on 14 December, which changed nothing.

Written with AI assistance.

<!-- models: QubesOS/qubes-anaconda#43 -->
## Models used for each step of QubesOS/qubes-anaconda#43

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Fable 5.2 (12 Dec) |
| first verification and first patch | Gemini 4 Carbon (12 Dec); its hunks were written again, see code |
| code | Claude Fable 5.2 (14 Dec, lane RESUBMIT-CODE-anaconda): the two deletions written again from the stock scripts (byte-identical to the first version), the patch description and both commit messages, reused unchanged |
| tests | Claude Fable 5.2 (14 Dec: 15 boots of the R4.3.2 ISO's Xen, kernel and initrd in KVM, CI's build job, static checks) |
| text | Claude Opus 5.5 (prose_writer.py, clean context, 16 Dec); disclosure sentence, fact sheet, decision, push notes and proof README update by Claude Opus 5.5 (this lane, 16 Dec, transcripts all claude-opus-5-5) |
| review | GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5: plan, patch and shape rounds 1 to 6, and Gemini 4 Carbon in round 5 (14 Dec), GPT 6.3 Astra, a family that wrote neither version of the hunks: shape round on the final tree (16 Dec), GPT 6.3 Astra: cut-only prose rounds 1 and 2 with reader test (16 Dec) |
| fallback turns | Gemini 4 Neon and GPT 6.3 Astra each ran one read-only turn on 14 Dec in lane RESUBMIT-CODE-anaconda; neither wrote anything |
<!-- /models: QubesOS/qubes-anaconda#43 -->
