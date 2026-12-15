# SeaBIOS runs CBFS payloads without measuring them [sec:low]

Code that SeaBIOS starts from the firmware flash as a boot entry is never measured into the TPM. An attacker who can write the flash outside the bootblock can add such code, and it gets past measured boot, the boundary that should record anything that runs before the OS. We showed it: an added payload ran, and all 24 PCRs afterwards matched a boot without it, so secrets sealed to them still unseal.

## Why this is a security issue

The attacker controls the firmware flash outside the bootblock, for example after brief physical access, on a board where Boot Guard or a write-protected flash range covers only the bootblock. coreboot runs without CBFS verification, which is its default. The boundary is measured boot: code that runs before the OS should change the PCRs, so that secrets sealed to them stop unsealing. We showed that an added payload runs and leaves every coreboot measurement and all 24 PCRs unchanged, so such secrets still unseal.

If the attacker can also rewrite the bootblock, this bug gives them nothing new, because the bootblock measures itself and can report any value.

Qubes OS Anti Evil Maid in its default setup is not affected. It seals to PCRs 13, 17, 18 and 19 from the Intel TXT measured launch, which happens after SeaBIOS. Only a setup that also seals to the firmware PCRs 0-7 relies on what SeaBIOS measures.

## Where the bug is

The CBFS boot entry in `src/boot.c` hands the file to `cbfs_run_payload()` in `src/fw/coreboot.c`. That function copies the segments and calls the entry point, with no call to the TPM code on the way. SeaBIOS measures the other things it runs before they start: boot sectors at `src/boot.c:910`, CD-ROM boot images at `src/boot.c:936`, and option ROMs in `init_optionrom()`. Checked on SeaBIOS master `28aa4634`.

## Test

| Item | Version |
|---|---|
| coreboot | main `b141b70b`, QEMU q35 board, `TPM_MEASURED_BOOT`, `TPM2` ([A.config](logs/A.config)) |
| SeaBIOS | master `28aa4634`, built as the coreboot payload |
| Emulator | QEMU 8.2.2 with KVM, swtpm 0.7.3, new TPM state for each boot |
| Reader | Linux initramfs that prints the SHA-256 PCRs 0-23 on COM1 |

The test payload ([probe.S](scripts/probe.S)) prints one line on COM1 and returns, so SeaBIOS moves on to the disk. It was added to the stock image with:

```
printf '/rom@img/u64ver\n/pci@i0cf8/*@1f,2/drive@0/disk@0\n' > bootorder
cbfstool coreboot.rom add-payload -f probe.elf -n img/u64ver -c none
cbfstool coreboot.rom add -f bootorder -n bootorder -t raw
```

Serial log of the boot with the payload ([serial.log](logs/A-probe/serial.log)):

```
Booting from CBFS..Run img/u64ver
[U64-VER] CBFS payload img/u64ver ran, returning to SeaBIOS
Booting from Hard Disk..Booting from 0000:7c00
```

| Boot | Test payload ran | PCRs that differ from stock |
|---|---|---|
| stock + `img/u64ver` + `bootorder` | yes | none of 0-23 |
| stock with one byte changed in romstage (control) | no | 2, and 10 (Linux IMA) |

Every file coreboot measures has the same SHA-256 in the stock image and the image with the payload: bootblock, romstage, postcar, ramstage, `fallback/payload` and the FMAP ([variants.log](logs/variants.log)). The event log SeaBIOS passes to the OS has the same 17 entries in both boots ([evlog.txt](logs/evlog.txt)).

<details><summary>PCRs 0-7 of both boots (the full lists are in <code>logs/A/pcrs.txt</code> and <code>logs/A-probe/pcrs.txt</code>)</summary>

```
PCR-sha256-0=E21B703EE69C77476BCCB43EC0336A9A1B2914B378944F7B00A10214CA8FEA93
PCR-sha256-1=0E0D2DBCDB07ABCF0A99E31DCCC56F81B79E9683B70320D62C5B40F79BC25365
PCR-sha256-2=2F43E2D864C1D7012CB39CDAA2D6DD950E9D13A6BEBE932696920B9A23E6CAEA
PCR-sha256-3=E21B703EE69C77476BCCB43EC0336A9A1B2914B378944F7B00A10214CA8FEA93
PCR-sha256-4=BE80E4D23A51D9FF06F27AD2AFE668EEFD262FEF618F41A7B75B4588850217DA
PCR-sha256-5=74A3472E037DE8103CF7E1A71398868E59065E917967BBF51EA9753D506AB5F5
PCR-sha256-6=E21B703EE69C77476BCCB43EC0336A9A1B2914B378944F7B00A10214CA8FEA93
PCR-sha256-7=E21B703EE69C77476BCCB43EC0336A9A1B2914B378944F7B00A10214CA8FEA93
```

Both boots print exactly these lines (`diff` of the two files is empty).

</details>

## With CBFS verification

With coreboot's CBFS verification on, cbfstool rewrites the hash anchor inside the bootblock whenever it adds a file, so the bootblock changes. A correct coreboot then shows the added payload in PCR 2. Current coreboot main does not, because of a separate coreboot bug: with CBFS verification on, `tspi_init_crtm()` fails to find a hash for the bootblock and skips both the bootblock and romstage measurements. With that coreboot bug fixed in our test build, adding the payload changed PCR 2 ([compare.txt](logs/compare.txt), rows B and C).

## What a fix needs

`cbfs_run_payload()` should measure the payload and log the event before it calls the entry point, either the CBFS file as stored or each segment as it loads. PCR 4 matches how SeaBIOS treats boot sectors. We have not written a patch for SeaBIOS.

## What was not tested

We did not test real hardware with Boot Guard or a partially write-protected flash, or other ways of adding a payload when CBFS verification is on. The Anti Evil Maid run with SRTM sealing comes from the earlier audit lane, and we did not run it again here.

## Files

- One folder per boot under `logs/` (stock `A`, with payload `A-probe`, romstage control `A-rsmod`): serial log, PCR list, QEMU and swtpm logs
- `logs/compare.txt`: which PCRs differ for each pair of boots, all nine boots
- `logs/variants.log`: SHA-256 of each image and of each CBFS file in it
- `logs/boot-host.txt`: kernel boot ID, QEMU and swtpm versions
- `scripts/`: build, image, boot and compare scripts, the probe source and the bootorder file

Models used: finding by Gemini 4 Neon, verification by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
