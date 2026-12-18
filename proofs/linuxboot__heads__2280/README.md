# linuxboot/heads#2280: QEMU firmware tests of the stock and patched Heads ROM

Whoever prepares a USB stick, or renames a validly signed ISO, can run commands as root in the Heads initrd when the user selects that media to boot from. Heads treats boot media as untrusted, yet these commands cross that boundary before `lock_chip.sh` locks the flash and before `tpmr.sh kexec_finalize` runs. QEMU tests showed this for a menu title in the stick's `grub.cfg`, for BLS entries and for the file name of a renamed signed ISO.

In the same tests, an ISO's initramfs replaced the live `/bin/lock_chip.sh`, and Restricted Boot still offered to boot an unsigned ISO. The two patches in [`patches/`](patches/) blocked all these cases and still allowed a normal signed ISO to boot. The tests ran in QEMU with an emulated TPM, not on a physical board.

[linuxboot/heads#2280](https://github.com/linuxboot/heads/issues/2280) is open, tagged `[sec:high]`. The Heads maintainer tlaurion is working on a fix in draft PR [linuxboot/heads#2295](https://github.com/linuxboot/heads/pull/2295). These tests cover the two patches in `patches/`, not #2295.

## Result

| Scenario | Stock ROM (`ca3541e`) | Patched ROM |
|---|---|---|
| GUI menu, Boot from USB | command in the menu entry runs as root | nothing runs, the title is shown as text |
| USB GRUB config | commands in the title and kernel line run as root | parsed as text, no markers |
| USB BLS entries | commands in the title and options run as root, and an `@` makes `sed` abort | parsed as text, no markers |
| Renamed signed ISO | signature passes, then the command in the name runs as root | signature passes, the name is passed on as text |
| ISO initramfs with a `..` path | the live lock script is replaced | archive refused, file unchanged |
| Unsigned ISO, Restricted Boot | warning prompt instead of a refusal | exits at once with an error |
| Normal signed ISO | boots, but the quotes in `acpi_osi` are lost | boots, quotes kept |

The first fold lists commands and messages for each scenario. The serial logs and framebuffer screenshots of every run are in `heads-e2e/` ([Files](#files)).

<details><summary>Details of each scenario: scripts, case names, markers, exit codes and screenshots</summary>

1. Graphical `fbwhiptail` USB boot (`gui-init.sh` -> `Boot from USB` -> `media-scan.sh` -> `kexec-parse-boot.sh`). Stock: executes `$(id>/tmp/pwn_gui_usb_title;...)` and `$(id>/tmp/pwn_gui_usb_append)` as `uid=0(root)` while building the menu (`heads-stock-02-usb-scan.png`). Patched: zero execution (`/tmp/pwn_gui_*` absent); `fbwhiptail` displays the literal unexecuted `$(id>...)` title (`heads-patched-02-usb-scan.png`).
2. USB `grub.cfg` parser (`kexec-parse-boot.sh`, `SEC1_GRUB_EVAL`). Stock: executes `$(id>...)` in the `menuentry` title and `linux` cmdline as `uid=0(root)`. Patched: prints the literal `Install OS $(id>...)|elf|...|append ... $(id>...)` (`EXIT=0`); markers absent.
3. USB BLS parser (`kexec-parse-bls.sh`, `SEC2_BLS_EVAL_SED`). Stock: `param@val` in `default_kernelopts` aborts `sed` (`bad option in substitution expression`); without `@`, it executes `$(id>...)` in the BLS `title` and `options` as `uid=0(root)`. Patched: parses `@` in `default_kernelopts` and `$(id>...)` in BLS `title`/`options` literally (`EXIT=0`); markers absent.
4. Renamed signed ISO (`Qubes$(id>pwn_iso_marker).iso` + `.sig`, `SEC3_RENAMED_SIGNED_ISO`). Stock: passes `gpgv.sh` (`GPGV_EXIT=0`), runs `eval kexec ...`, executes `id>pwn_iso_marker` as `uid=0(root)`, and strips the quotes from `acpi_osi="!Windows 2020"`. Patched: passes `gpgv.sh` (`GPGV_EXIT=0`), passes the literal `iso-scan/filename=/Qubes$(id>pwn_iso_marker).iso` directly to `kexec -d -l` without `eval`, preserves `acpi_osi="!Windows 2020"`; marker absent.
5. BusyBox 1.36.1 `cpio -i -d` traversal (`unpack_initramfs.sh` + `/bin/busybox cpio -i -d`, `SEC4_CPIO_TRAVERSAL`). Stock: overwrites the live `/bin/lock_chip.sh` via `../../bin/lock_chip.sh` (SHA-256 `f95488c0...` -> `4ccd10db...`, `echo PWNED_BY_CPIO_TRAVERSAL`). Patched: `unpack_initramfs.sh` aborts (`Refusing initramfs archive with '..' path traversal`, `UNPACK_RC=1`); a direct `busybox cpio -i -d` strips `../../` into `$UNPACK_DIR2/bin/lock_chip.sh`; `/bin/lock_chip.sh` stays `f95488c0...`.
6. Restricted Boot unsigned ISO (`CONFIG_RESTRICTED_BOOT=y`, `kexec-iso-init.sh`, `SEC5_RESTRICTED_BOOT_ISO`). Stock: prompts `UNSIGNED ISO WARNING` instead of refusing (`STILL_RUNNING_AT_PROMPT=yes`, `heads-stock-sec5.png`). Patched: exits immediately with `Unsigned ISO boot not allowed with Restricted Boot.` (`EXITED_IMMEDIATELY_RC=1`, `/boot` not mounted, `heads-patched-sec5.png`).
7. Normal-boot `kexec` regression (`clean-signed.iso` + `.sig`, `SEC6_NORMAL_KEXEC_REGRESSION`). Stock: verifies the signature, unpacks `initrd.img`, finalizes the TPM, and boots `Linux version 6.1.8-Heads` via `kexec -e` (quotes lost on `acpi_osi=!Windows 2020`). Patched: verifies the signature, unpacks `initrd.img` (`ext4.ko`), finalizes the TPM, and boots `Linux version 6.1.8-Heads` via `kexec -e` with the `acpi_osi="!Windows 2020"` quotes preserved.

</details>

<details><summary>Screenshots: the same USB boot menu on the stock and the patched ROM</summary>

Both are whole 1024x768 QEMU framebuffers. On the stock ROM the `$(...)` in the second entry has already run, so it's gone from the title.

Stock ROM (`heads-e2e/gui-usb-stock/heads-stock-02-usb-scan.png`):

![Stock Heads fbwhiptail USB boot menu; the second entry reads Crafted USB (console=ttyS0 ro)](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e6fbc4c2d9a70cb4ca2b495673add3dbd4d8d346/proofs/linuxboot__heads__2280/heads-e2e/gui-usb-stock/heads-stock-02-usb-scan.png)

Patched ROM (`heads-e2e/gui-usb-patched/heads-patched-02-usb-scan.png`):

![Patched Heads fbwhiptail USB boot menu; the second entry shows the literal $(id>/tmp/pwn_gui_usb_title;...) text](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e6fbc4c2d9a70cb4ca2b495673add3dbd4d8d346/proofs/linuxboot__heads__2280/heads-e2e/gui-usb-patched/heads-patched-02-usb-scan.png)

</details>

## Environment and versions

- Upstream base: `linuxboot/heads` commit `ca3541e7732ad35e13051deec83ab9b9541d0553` (`Heads-v0.2.1-3340-gca3541e`, Linux `6.1.8-Heads`, coreboot `26.09`, BusyBox `1.36.1`, Bash `5.1.16`).
- Build container: `docker.io/tlaurion/heads-dev-env@sha256:96f8f91c6464305c4a990d59f9ef93910c16c7fd0501a46b43b34a4600a368de` (`make BOARD=qemu-coreboot-fbwhiptail-tpm2`).
- Stock ROM: `heads-qemu-coreboot-fbwhiptail-tpm2-202612110819-v0.2.1-3340-gca3541e.rom` (SHA-256 `a77e2cf9b18d2b5b3028a14b4df56bcc9bf4c9c75a776057a8d0c92e19b13349`).
- Patched ROM (`patches/01-heads.patch` + `patches/02-heads.patch`): `heads-qemu-coreboot-fbwhiptail-tpm2-202612110819-v0.2.1-3340-gca3541e-dirty.rom` (SHA-256 `74a7db3bb4a938dd26e714dfe760321c7e5c34c83d34def03ddbbb122ed5dc37`).
- Emulator and TPM: QEMU `8.2.2` (`qemu-system-x86_64 -machine q35,accel=kvm:tcg -smp 2 -m 1024M -vga std -bios <rom> -device tpm-tis,tpmdev=tpm0 -device qemu-xhci -device usb-storage ...`) with `swtpm 0.7.3` (`--tpm2 --flags startup-clear`, `ownerAuthSet: 0` live in `tpm2 getcap properties-variable`).
- Host KSM state: enabled (`/sys/kernel/mm/ksm/run = 1`). These are functional boot-firmware tests only, with no timing or memory-accounting claims.

## Not covered

The tests ran on Heads `qemu-coreboot-fbwhiptail-tpm2` in QEMU `8.2.2` (`q35`, KVM) with `swtpm 0.7.3` (TPM 2.0) and emulated xHCI USB storage. They did not run on physical SPI-flash boards (ThinkPad, Librem, NovaCustom, MSI), hardware discrete or firmware TPM chips, or physical USB security tokens (Librem Key / Nitrokey HOTP or GPG smartcard key backup).

## Files

- `patches/01-heads.patch`, `patches/02-heads.patch`: the tested patches, applied on `ca3541e7732ad35e13051deec83ab9b9541d0553`.
- `build_heads_stock.log`, `build_heads_patched.log`: container build logs and ROM SHA-256 sums.
- `heads-e2e/build_media.py`, `heads-e2e/run_heads_gui_usb.py`, `heads-e2e/run_heads_matrix.py`: the USB media generator and the QEMU + `swtpm` harnesses.
- `heads-e2e/gui_usb_results.json`, `heads-e2e/gui-usb-rerun.log`, `heads-e2e/gui-usb-{stock,patched}/`: graphical `fbwhiptail` USB boot traces and `1024x768` framebuffer screenshots (`heads-{stock,patched}-01-menu.png`, `heads-{stock,patched}-02-usb-scan.png`).
- `heads-e2e/matrix_results.json`, `heads-e2e/matrix-rerun.log`, `heads-e2e/matrix-{stock,patched}/`: full 6-section QEMU serial logs and `1024x768` framebuffer screenshots (`heads-{stock,patched}-gui.png`, `heads-{stock,patched}-sec5.png`).
- Earlier host-script tests: [linuxboot__heads__issue-2280](../linuxboot__heads__issue-2280/README.md).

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

Models used: tests by Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
