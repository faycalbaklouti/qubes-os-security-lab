# linuxboot/heads#2280: QEMU `qemu-coreboot-fbwhiptail-tpm2` + `swtpm` firmware QA record

## Environment and versions

- Upstream base: `linuxboot/heads` commit `ca3541e7732ad35e13051deec83ab9b9541d0553` (`Heads-v0.2.1-3340-gca3541e`, Linux `6.1.8-Heads`, coreboot `26.09`, BusyBox `1.36.1`, Bash `5.1.16`).
- Build container: `docker.io/tlaurion/heads-dev-env@sha256:96f8f91c6464305c4a990d59f9ef93910c16c7fd0501a46b43b34a4600a368de` (`make BOARD=qemu-coreboot-fbwhiptail-tpm2`).
- Stock ROM: `heads-qemu-coreboot-fbwhiptail-tpm2-202612110819-v0.2.1-3340-gca3541e.rom` (SHA-256 `a77e2cf9b18d2b5b3028a14b4df56bcc9bf4c9c75a776057a8d0c92e19b13349`).
- Patched ROM (`patches/01-heads.patch` + `patches/02-heads.patch`): `heads-qemu-coreboot-fbwhiptail-tpm2-202612110819-v0.2.1-3340-gca3541e-dirty.rom` (SHA-256 `74a7db3bb4a938dd26e714dfe760321c7e5c34c83d34def03ddbbb122ed5dc37`).
- Emulator and TPM: QEMU `8.2.2` (`qemu-system-x86_64 -machine q35,accel=kvm:tcg -smp 2 -m 1024M -vga std -bios <rom> -device tpm-tis,tpmdev=tpm0 -device qemu-xhci -device usb-storage ...`) with `swtpm 0.7.3` (`--tpm2 --flags startup-clear`, `ownerAuthSet: 0` live in `tpm2 getcap properties-variable`).
- Host KSM state: enabled (`/sys/kernel/mm/ksm/run = 1`; functional boot-firmware tests only, no timing or memory-accounting claims).

## Stock vs patched QEMU matrix

| Scenario | Stock ROM (`ca3541e`) | Patched ROM (`01-heads.patch` + `02-heads.patch`) |
|---|---|---|
| Graphical `fbwhiptail` USB boot (`gui-init.sh` -> `Boot from USB` -> `media-scan.sh` -> `kexec-parse-boot.sh`) | Executes `$(id>/tmp/pwn_gui_usb_title;...)` and `$(id>/tmp/pwn_gui_usb_append)` as `uid=0(root)` while building the menu (`heads-stock-02-usb-scan.png`) | Zero execution (`/tmp/pwn_gui_*` absent); `fbwhiptail` displays the literal unexecuted `$(id>...)` title (`heads-patched-02-usb-scan.png`) |
| USB `grub.cfg` parser (`kexec-parse-boot.sh`, `SEC1_GRUB_EVAL`) | Executes `$(id>...)` in `menuentry` title and `linux` cmdline as `uid=0(root)` | Prints literal `Install OS $(id>...)|elf|...|append ... $(id>...)` (`EXIT=0`); markers absent |
| USB BLS parser (`kexec-parse-bls.sh`, `SEC2_BLS_EVAL_SED`) | `param@val` in `default_kernelopts` aborts `sed` (`bad option in substitution expression`); without `@`, executes `$(id>...)` in BLS `title` and `options` as `uid=0(root)` | Parses `@` in `default_kernelopts` and `$(id>...)` in BLS `title`/`options` literally (`EXIT=0`); markers absent |
| Renamed signed ISO (`Qubes$(id>pwn_iso_marker).iso` + `.sig`, `SEC3_RENAMED_SIGNED_ISO`) | Passes `gpgv.sh` (`GPGV_EXIT=0`), runs `eval kexec ...`, executes `id>pwn_iso_marker` as `uid=0(root)`, and strips quotes from `acpi_osi="!Windows 2020"` | Passes `gpgv.sh` (`GPGV_EXIT=0`), passes literal `iso-scan/filename=/Qubes$(id>pwn_iso_marker).iso` directly to `kexec -d -l` without `eval`, preserves `acpi_osi="!Windows 2020"`, marker absent |
| BusyBox 1.36.1 `cpio -i -d` traversal (`unpack_initramfs.sh` + `/bin/busybox cpio -i -d`, `SEC4_CPIO_TRAVERSAL`) | Overwrites live `/bin/lock_chip.sh` via `../../bin/lock_chip.sh` (SHA-256 `f95488c0...` -> `4ccd10db...`, `echo PWNED_BY_CPIO_TRAVERSAL`) | `unpack_initramfs.sh` aborts (`Refusing initramfs archive with '..' path traversal`, `UNPACK_RC=1`); direct `busybox cpio -i -d` strips `../../` into `$UNPACK_DIR2/bin/lock_chip.sh`; `/bin/lock_chip.sh` stays `f95488c0...` |
| Restricted Boot unsigned ISO (`CONFIG_RESTRICTED_BOOT=y`, `kexec-iso-init.sh`, `SEC5_RESTRICTED_BOOT_ISO`) | Prompts `UNSIGNED ISO WARNING` instead of refusing (`STILL_RUNNING_AT_PROMPT=yes`, `heads-stock-sec5.png`) | Exits immediately with `Unsigned ISO boot not allowed with Restricted Boot.` (`EXITED_IMMEDIATELY_RC=1`, `/boot` not mounted, `heads-patched-sec5.png`) |
| Normal-boot `kexec` regression (`clean-signed.iso` + `.sig`, `SEC6_NORMAL_KEXEC_REGRESSION`) | Verifies signature, unpacks `initrd.img`, finalizes TPM, and boots `Linux version 6.1.8-Heads` via `kexec -e` (quotes lost on `acpi_osi=!Windows 2020`) | Verifies signature, unpacks `initrd.img` (`ext4.ko`), finalizes TPM, and boots `Linux version 6.1.8-Heads` via `kexec -e` with `acpi_osi="!Windows 2020"` quotes preserved |

## Untested scope

- Tested on Heads `qemu-coreboot-fbwhiptail-tpm2` in QEMU `8.2.2` (`q35`, KVM) with `swtpm 0.7.3` (TPM 2.0) and emulated xHCI USB storage.
- Not tested on physical SPI-flash boards (ThinkPad, Librem, NovaCustom, MSI), hardware discrete/firmware TPM chips, or physical USB security tokens (Librem Key / Nitrokey HOTP or GPG smartcard key backup).

## Files

- `patches/01-heads.patch`, `patches/02-heads.patch`: tested patches applied on `ca3541e7732ad35e13051deec83ab9b9541d0553`.
- `build_heads_stock.log`, `build_heads_patched.log`: container build logs and ROM SHA-256 sums.
- `heads-e2e/build_media.py`, `heads-e2e/run_heads_gui_usb.py`, `heads-e2e/run_heads_matrix.py`: USB media generator and QEMU + `swtpm` harnesses.
- `heads-e2e/gui_usb_results.json`, `heads-e2e/gui-usb-rerun.log`, `heads-e2e/gui-usb-{stock,patched}/`: graphical `fbwhiptail` USB boot traces and `1024x768` framebuffer screenshots (`heads-{stock,patched}-01-menu.png`, `heads-{stock,patched}-02-usb-scan.png`).
- `heads-e2e/matrix_results.json`, `heads-e2e/matrix-rerun.log`, `heads-e2e/matrix-{stock,patched}/`: full 6-section QEMU serial logs and `1024x768` framebuffer screenshots (`heads-{stock,patched}-gui.png`, `heads-{stock,patched}-sec5.png`).

<!-- models: linuxboot/heads#2280 -->
## Models used for each step of linuxboot/heads#2280

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB attribution-v1.json: found in the 9-12 Dec expansion passes, no lane or judge-queue record names the session; DEEP-ATTRIB.md adds nothing for this item) |
| verification | Claude Opus 5.5 (TR-issues, proofs/linuxboot__heads__issue-2280); Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5 (B2D, QEMU ROM runs in proofs/linuxboot__heads__2280); Claude Opus 5.5 (this lane, 18 Dec: code facts re-read on Heads master 159aefd, no new test run) |
| patch | unknown for the two RFC patches (attribution-v1.json has no patch step for this issue; they were made in lane B2D, which ran Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5) |
| review | Claude Opus 5.5 (judge JQ14-B2D, 12 Dec, before the live body was applied), GPT 6.3 Astra (this lane: plan round 1, prose rounds 2 and 3 with cuts and reader tests) |
| text | original title and body: unknown (unrecorded session); 12 Dec edit: Gemini 4 Carbon, Kimi K3.1 Pro and Claude Opus 5.5 (B2D-pub), Claude Opus 5.5 (TR-issues, JQ14-B2D); this edit: Claude Opus 5.5 (prose_writer.py in a clean context wrote the new lead, pointer and disclosure; this lane, also Claude Opus 5.5, added 'cross that boundary' and 'QEMU tests showed that' and split the first sentence before round 2, replaced the stale take-over sentence, and restored the two grounds phrases after round 2's cuts) |
| kind judgement | sec:high as tagged; the original judgement is unknown; checked again by the judge of HEADS-2280-PTR-20261217 (Claude Opus 5.5, 17 Dec) and by this lane (Claude Opus 5.5, 18 Dec) against the four grounds |
<!-- /models: linuxboot/heads#2280 -->
