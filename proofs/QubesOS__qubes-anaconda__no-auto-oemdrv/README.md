# End-to-End Proof: Disable Automatic `OEMDRV` Kickstart and Driver-Update Execution in Qubes Installer (`QubesOS/qubes-anaconda`)

## Environment and Versions

- Official ISO: `Qubes-R4.3.2-x86_64.iso` (`sha256: 13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776`)
- Hypervisor and installer kernel on ISO: Xen `4.19.5`, Linux `6.18.51-1.qubes.fc41.x86_64`
- Installer packages on ISO: `anaconda-41.35-3.fc41`, `dracut-103-4.fc41`
- Repository base tested: `QubesOS/qubes-anaconda` `main` at `388f85b243a922c3f3efd08f9a3c0d64f351eedd` (`anaconda-41.35-4`, `Patch0001`..`Patch0047` + new `Patch0048`)
- Build and unit-test container: Fedora 41 (`rpm-build-4.20.1`, `python3-kickstart`, `anaconda-41.35.tar.bz2` `sha512: 96093fec096c...8dc370`)
- Virtualization host: KVM nested virtualization (`-machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx`); KSM enabled on the KVM host (deterministic dracut/udev rule test; no timing or memory-accounting claim)

## Scenario Tested

1. Built the `QubesOS/qubes-anaconda` patch series (`0001`..`0048`) via `rpmbuild -bp --nodeps` (`patch -p1 --fuzz=0`) in Fedora 41 and ran the upstream Anaconda dracut kickstart unit test suite (`test_parse_kickstart.py`: 23/23 passed).
2. Attached a 32 MiB VFAT USB mass-storage device carrying:
   - `/ks.cfg` with a `%pre` script printing `EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=0 (root)`
   - `/rhdd3` and `/rpms/x86_64/oemdrv-dd-marker-1.0-1.x86_64.rpm` (unsigned RPM with `Provides: installer-enhancement = 19.0` installing an `anaconda.service.d` drop-in that prints `EXP-U9-OEMDRV-DD: unsigned driver-update RPM from OEMDRV executed as uid=0 (root)`)
3. Booted Xen + dom0 installer kernel + official `Qubes-R4.3.2-x86_64.iso` with the default GRUB menu entry arguments (`inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles`) across five runs:

| Run | Initrd | USB Volume Label | Extra Kernel Arguments | Unsigned `rhdd3` RPM Executed (`uid=0`) | `/ks.cfg` `%pre` Executed (`uid=0`) | Installer State |
|---|---|---|---|---|---|---|
| `1-before-stock-oemdrv` | Stock ISO `initrd.img` | `OEMDRV` | *(none)* | **Yes** (`EXP-U9-OEMDRV-DD`) | **Yes** (`EXP-U9-OEMDRV-KS`) | Silently switched to `automatedInstall` |
| `2-control-stock-notoem` | Stock ISO `initrd.img` | `NOTOEM` | *(none)* | No | No | Normal interactive startup |
| `3-after-patched-oemdrv` | Patched `initrd-patched.img` | `OEMDRV` | *(none)* | **No** | **No** | Normal interactive startup |
| `4-regression-patched-explicit` | Patched `initrd-patched.img` | `OEMDRV` | `inst.ks=hd:LABEL=OEMDRV:/ks.cfg inst.dd=hd:LABEL=OEMDRV` | **Yes** (explicitly requested) | **Yes** (explicitly requested) | Explicit kickstart and DD work |
| `5-after-patched-oemdrv-gui` | Patched `initrd-patched.img` | `OEMDRV` | `quiet` (exact default GRUB entry, no serial override) | **No** | **No** | Graphical `WELCOME TO QUBES OS R4.3.` screen (`installer-welcome-gui.png`) |

## Untested Scope

- Tested through stage-1 `dracut` device enumeration, `driver-updates`, kickstart `%pre`, and stage-2 Anaconda TUI/GUI Welcome screen startup under Xen in KVM.
- A full multi-gigabyte OS installation to disk with the patched initrd and physical bare-metal USB boot were not run.

## Rerun with the ISO Booted in UEFI Mode (14 December 2026)

The stock ISO was booted through OVMF and its own GRUB menu, once with an `OEMDRV` stick and once with a `NOTOEM` stick. The kickstart ran in the first case only: [uefi-iso-rerun/](uefi-iso-rerun/README.md).

## Files

- `oemdrv-e2e.log`: verbatim build and 4-run KVM execution summary
- `rpmbuild-f41.log`: Fedora 41 `rpmbuild -bp` (`--fuzz=0`) of all 48 `qubes-anaconda` patches + 23 dracut unit tests
- `1-before-stock-oemdrv-serial.log`: stock ISO default boot with `OEMDRV` stick attached
- `2-control-stock-notoem-serial.log`: stock ISO default boot with `NOTOEM` stick attached
- `3-after-patched-oemdrv-serial.log`: patched initrd default boot with `OEMDRV` stick attached
- `4-regression-patched-explicit-serial.log`: patched initrd with explicit `inst.ks=` and `inst.dd=`
- `5-after-patched-oemdrv-gui-serial.log` and `installer-welcome-gui.png`: full-screen graphical installer Welcome screen capture with `OEMDRV` stick attached and ignored
- `0001-dracut-do-not-autoload-kickstart-or-drivers-from-OEM.patch`: git commit against `QubesOS/qubes-anaconda` `main`

<!-- models: QubesOS/qubes-issues#11406 -->
## Models used for each step of QubesOS/qubes-issues#11406

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Fable 5.2 |
| verification | Gemini 4 Carbon |
| review | Claude Opus 5.5 |
| text | Claude Opus 5.5 (clean-context writer, prose_writer.py), cut-only edits and reader test by GPT 6.3 Astra (council rounds 2, 3 and 4, round 4 on the title and body), restorations and answers to the cuts by Claude Opus 5.5 (this lane); round 1 critics failed (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon), no text from them |
<!-- /models: QubesOS/qubes-issues#11406 -->
