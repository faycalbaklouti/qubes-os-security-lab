# SeaBIOS runs CBFS payloads without measuring them into the TPM [sec:low]

SeaBIOS runs payloads stored in CBFS without measuring them into the TPM. An attacker can add such a payload to the boot order if they can write the flash chip outside a bootblock that hardware protects or measures. On a coreboot build with TPM measured boot and without CBFS verification, the payload then runs before the OS without changing any PCR. That crosses the measured-boot boundary, which should record all code that runs before the OS. This was shown on QEMU with swtpm: a payload added without touching the bootblock ran, and all 24 SHA-256 PCRs matched the stock image. Anti Evil Maid in Qubes OS isn't affected in its default setup, because it seals to PCRs that SeaBIOS never touches.

## Who is affected

The payloads in question are the `img/*` files in CBFS, picked from the SeaBIOS boot menu or listed in `bootorder`. The gap matters on a coreboot build with TPM measured boot and SeaBIOS as its payload, when all of these hold:

- The bootblock is covered by Boot Guard or a write-protected flash range, and the rest of the flash is writable.
- coreboot is built without CBFS verification, a build option that is off by default.
- Something relies on the firmware PCRs, such as remote attestation or a secret sealed to PCRs 0-7.

If nothing protects or measures the bootblock, the gap gives an attacker nothing new, because the bootblock measures itself and can report any value. With CBFS verification on, adding a file also needs a new hash anchor inside the bootblock, which this attacker can't write. That narrow combination is why the priority is low.

By default, Anti Evil Maid in Qubes OS seals to the LUKS header in PCR 13 and to the Intel TXT measured launch in PCRs 17-19. None of them holds a SeaBIOS measurement, so the gap matters only to a custom setup that also seals to PCRs 0-7.

## Where the bug is

SeaBIOS measures what it boots in the function that starts it, except for CBFS payloads. Code at SeaBIOS master `28aa4634`:

| What SeaBIOS boots | Started by | Measurement before it runs |
|---|---|---|
| Hard disk boot sector | [`boot_disk()`][boot_disk] | `tpm_add_bcv()`: PCRs 4 and 5 |
| CD-ROM boot image | [`boot_cdrom()`][boot_cdrom] | `tpm_add_cdrom()`: PCR 4 |
| Option ROM | [`init_optionrom()`][init_optionrom] | `tpm_option_rom()`: PCR 2 |
| CBFS payload | [`boot_cbfs()`][boot_cbfs], then [`cbfs_run_payload()`][cbfs_run_payload] | none |

[boot_disk]: https://github.com/coreboot/seabios/blob/28aa46349b97ef0ebf742ae4fb9f9fad03578670/src/boot.c#L882-L917
[boot_cdrom]: https://github.com/coreboot/seabios/blob/28aa46349b97ef0ebf742ae4fb9f9fad03578670/src/boot.c#L921-L943
[init_optionrom]: https://github.com/coreboot/seabios/blob/28aa46349b97ef0ebf742ae4fb9f9fad03578670/src/optionroms.c#L126-L138
[boot_cbfs]: https://github.com/coreboot/seabios/blob/28aa46349b97ef0ebf742ae4fb9f9fad03578670/src/boot.c#L947-L953
[cbfs_run_payload]: https://github.com/coreboot/seabios/blob/28aa46349b97ef0ebf742ae4fb9f9fad03578670/src/fw/coreboot.c#L503-L550

`cbfs_run_payload()` copies or decompresses each segment and then calls the entry point. Nothing on that path calls into `src/tcgbios.c`.

## How it was tested

| Part | Version or setting |
|---|---|
| coreboot | main `b141b70b`, QEMU q35 board, TPM 2.0 measured boot, no CBFS verification ([A.config](logs/roms/A.config)) |
| SeaBIOS | master `28aa4634`, built by coreboot as its payload ([A.seabios-rev](logs/roms/A.seabios-rev)) |
| Emulator | QEMU 8.2.2 with KVM, swtpm 0.7.3, a new TPM state for each boot ([boot-host.txt](logs/boot-host.txt)) |
| PCR reader | a disk with GRUB and a Linux initramfs that prints the SHA-256 PCRs 0-23 and the TPM event log on COM1 ([make-reader.sh](scripts/make-reader.sh)) |
| Host | KSM was on in the host kernel; no result here depends on timing or memory |

The test payload ([probe.S](scripts/probe.S)) prints one line on COM1 and returns, so SeaBIOS goes on to boot the disk. It was added to the stock image with these commands, which leave the bootblock and every file coreboot measures unchanged:

```sh
printf '/rom@img/u64ver\n/pci@i0cf8/*@1f,2/drive@0/disk@0\n' > bootorder
cbfstool coreboot.rom add-payload -f probe.elf -n img/u64ver -c none
cbfstool coreboot.rom add -f bootorder -n bootorder -t raw
```

The serial log of that boot ([serial.log](logs/runs/A-probe/serial.log)) shows the payload running before the disk boots:

```text
Booting from CBFS..Run img/u64ver
[U64-VER] CBFS payload img/u64ver ran, returning to SeaBIOS
Booting from Hard Disk..Booting from 0000:7c00
```

| Boot | Test payload ran | PCRs that differ from the stock boot |
|---|---|---|
| stock image with `img/u64ver` and `bootorder` added | yes | none of 0-23 |
| stock image with one byte changed in romstage (control) | no payload | 2, and 10 through Linux IMA |

The control shows that the PCRs do record a change to measured code. PCR 10 moves with it because the IMA boot aggregate covers PCRs 0-9.

<details><summary>What coreboot measured, in both boots (the same six digests)</summary>

From [A/serial.log](logs/runs/A/serial.log) and [A-probe/serial.log](logs/runs/A-probe/serial.log); both lists are identical.

```text
[INFO ]  coreboot TPM 2.0 measurements:
[INFO ]   PCR-2 3fb0dfd2b65c918bb56fbeefe6b3bc9d24150152111d862b72a8a3a5afd5c02d SHA256 [FMAP: FMAP]
[INFO ]   PCR-2 935241bbacaa175bfc87193a6803fd0affba8f009df3b84f261a56cc2534bd25 SHA256 [CBFS: bootblock]
[INFO ]   PCR-2 aee014434d66c6a5076b9bc73890ba26232c4b6c284bc2a737ff9bc7353e5f24 SHA256 [CBFS: fallback/romstage]
[INFO ]   PCR-2 c10fafb1e20574c837c040fdd2df8e83d4aab2802d082c349c1f0d71ca069e91 SHA256 [CBFS: fallback/postcar]
[INFO ]   PCR-2 beaac504fba04ec4492ca2ac570b5c8754fa2db6c906dc771fc6d2d2da770662 SHA256 [CBFS: fallback/ramstage]
[INFO ]   PCR-2 10050d10a15e40a0dff59e09f36ac25b82b6cdf859afb5d04e4e896fb8877fbe SHA256 [CBFS: fallback/payload]
```

The same files hash the same in both images; only `bootorder` and `img/u64ver` are new ([variants.log](logs/variants.log)).

</details>

<details><summary>PCRs 0-23 after both boots (the two files are identical)</summary>

[A/pcrs.txt](logs/runs/A/pcrs.txt) and [A-probe/pcrs.txt](logs/runs/A-probe/pcrs.txt):

```text
PCR-sha256-0=E21B703EE69C77476BCCB43EC0336A9A1B2914B378944F7B00A10214CA8FEA93
PCR-sha256-1=0E0D2DBCDB07ABCF0A99E31DCCC56F81B79E9683B70320D62C5B40F79BC25365
PCR-sha256-2=2F43E2D864C1D7012CB39CDAA2D6DD950E9D13A6BEBE932696920B9A23E6CAEA
PCR-sha256-3=E21B703EE69C77476BCCB43EC0336A9A1B2914B378944F7B00A10214CA8FEA93
PCR-sha256-4=BE80E4D23A51D9FF06F27AD2AFE668EEFD262FEF618F41A7B75B4588850217DA
PCR-sha256-5=74A3472E037DE8103CF7E1A71398868E59065E917967BBF51EA9753D506AB5F5
PCR-sha256-6=E21B703EE69C77476BCCB43EC0336A9A1B2914B378944F7B00A10214CA8FEA93
PCR-sha256-7=E21B703EE69C77476BCCB43EC0336A9A1B2914B378944F7B00A10214CA8FEA93
PCR-sha256-8=0000000000000000000000000000000000000000000000000000000000000000
PCR-sha256-9=0000000000000000000000000000000000000000000000000000000000000000
PCR-sha256-10=8A738F467E221F37D362A142F0FA38D7A3650405A7E92A2E3EA1EF2760263E59
PCR-sha256-11=0000000000000000000000000000000000000000000000000000000000000000
PCR-sha256-12=0000000000000000000000000000000000000000000000000000000000000000
PCR-sha256-13=0000000000000000000000000000000000000000000000000000000000000000
PCR-sha256-14=0000000000000000000000000000000000000000000000000000000000000000
PCR-sha256-15=0000000000000000000000000000000000000000000000000000000000000000
PCR-sha256-16=0000000000000000000000000000000000000000000000000000000000000000
PCR-sha256-17=FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF
PCR-sha256-18=FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF
PCR-sha256-19=FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF
PCR-sha256-20=FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF
PCR-sha256-21=FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF
PCR-sha256-22=FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF
PCR-sha256-23=0000000000000000000000000000000000000000000000000000000000000000
```

</details>

<details><summary>The TPM event log SeaBIOS passes to the OS (the same 17 entries in both boots)</summary>

Decoded by [evlog.py](scripts/evlog.py) from the log the reader's kernel exposes ([evlog.txt](logs/evlog.txt)):

```text
== A: 17 events in the log the kernel exposes (written by SeaBIOS)
   PCR0  EV_NO_ACTION           -                Spec ID Event03
   PCR1  EV_EVENT_TAG           5284433478004fdf 01000000140000007bf3f7f88e952d51
   PCR2  EV_ACTION              ceb1bb117d14a37f Start Option ROM Scan
   PCR2  EV_EVENT_TAG           200c35047e2baa0e 0700000018000000000000004251b41e
   PCR2  EV_EVENT_TAG           5bd1d866c7756959 070000001800000000000000681dd6b7
   PCR4  EV_ACTION              7a19a5a56fd2c4a9 Calling INT 19h
   PCR0  EV_SEPARATOR           ad95131bc0b799c0 ffffffff
   PCR1  EV_SEPARATOR           ad95131bc0b799c0 ffffffff
   PCR2  EV_SEPARATOR           ad95131bc0b799c0 ffffffff
   PCR3  EV_SEPARATOR           ad95131bc0b799c0 ffffffff
   PCR4  EV_SEPARATOR           ad95131bc0b799c0 ffffffff
   PCR5  EV_SEPARATOR           ad95131bc0b799c0 ffffffff
   PCR6  EV_SEPARATOR           ad95131bc0b799c0 ffffffff
   PCR7  EV_SEPARATOR           ad95131bc0b799c0 ffffffff
   PCR4  EV_ACTION              934ae20592ba06d7 Booting BCV device 80h (HDD)
   PCR4  EV_IPL                 12bcc4631043af01 MBR
   PCR5  EV_IPL_PARTITION_DATA  05bff4e8da708303 MBR PARTITION_TABLE
A vs A-probe: event lists identical (pcr, type, sha256) = True
```

Replaying this log doesn't reproduce PCR 2 on either boot, because SeaBIOS starts a new log and drops the entries coreboot wrote. That is a separate, known gap: [SeaBIOS change 96058](https://review.coreboot.org/c/seabios/+/96058) proposes keeping them.

</details>

## With CBFS verification

These runs are context for the limit above, not part of the SeaBIOS bug. Build B uses the configuration of build A with vboot and CBFS verification turned on. Build C is B with one line of coreboot changed for this test ([C-crtm-test-change.diff](scripts/C-crtm-test-change.diff)), so that coreboot can measure the bootblock when CBFS verification is on.

| Boot | PCRs that differ from the stock boot of the same build |
|---|---|
| B with the test payload added | none |
| B with one byte changed in the bootblock | none |
| C with the test payload added | 2 and 10 |
| C with one byte changed in the bootblock | 2 and 10 |

With CBFS verification on, cbfstool rewrote the hash anchor inside the bootblock when it added the payload ([variants.log](logs/variants.log): the bootblock SHA-256 went from `6dbc3312` to `96dc6a9c`). So these runs model an attacker who can also write the bootblock, not the one described above. In B nothing shows up, because current coreboot doesn't measure the bootblock or romstage when CBFS verification is on. Its serial log says `CBFS ERROR: 'bootblock' does not have a file hash!` ([B/serial.log](logs/runs/B/serial.log)). That is a separate coreboot bug. With the test change in C, both the added payload and the changed bootblock show up in PCR 2.

## What a fix needs

SeaBIOS should measure a CBFS payload before any of its code runs, as it measures boot sectors. `cbfs_run_payload()` already reads the CBFS file, so it could measure the payload before it loads the segments. SeaBIOS can choose the PCR, the event type and whether to hash the stored file or the loaded segments. PCR 4 is the closest fit, since the boot sector measurements go there.

## What was not tested

- Real hardware with Boot Guard or a write-protected flash range.
- Other ways of adding a payload when CBFS verification is on.
- A fix: no SeaBIOS change was built or run.
- Unsealing a real secret. Equal PCR values mean a secret sealed to them would still unseal, but no secret was sealed in these runs.

## Files

- `logs/runs/<boot>/`: serial log, PCR list, QEMU and swtpm logs for each of the nine boots (A, A-probe, A-rsmod, B, B-probe, B-bbmod, C, C-probe, C-bbmod). The suffix says what changed: probe for the test payload, rsmod for one byte in romstage, bbmod for one byte in the bootblock.
- `logs/compare.txt`: the PCRs that differ for each pair of boots, with the coreboot and SeaBIOS lines of each serial log.
- `logs/variants.log`: the SHA-256 of each image and of each CBFS file in it.
- `logs/evlog.txt`: the event log SeaBIOS passes to the OS, decoded for A, A-probe, B and B-probe.
- `logs/roms/`: build configs, `cbfstool print` listings and SeaBIOS revisions.
- `logs/boot-host.txt`, `logs/build-host.txt`: QEMU, swtpm and build container versions.
- `scripts/`: the scripts that build the images, boot them and compare the results, and the probe source with its `bootorder`. The coreboot test change for build C is here too. Placeholders replace the host names and lab paths in the scripts and host records.

Models used: finding by Gemini 4 Neon, verification by Claude Opus 5.5, text by Claude Opus 5.5, review by GPT 6.3 Astra and Gemini 4 Neon.

Written with AI assistance.
