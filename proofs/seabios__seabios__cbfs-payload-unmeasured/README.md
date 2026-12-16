# SeaBIOS runs payloads from the firmware flash without measuring them

As the coreboot payload, SeaBIOS can run a second payload from the firmware flash without measuring it into the TPM. Such payloads are CBFS files named `img/...`. In this test an added payload ran before the disk boot, and all 24 SHA-256 PCRs matched the boot without it. The test used QEMU and swtpm without hardware flash protection.

The [advisory](../../advisories/04-community-projects/05-LOW-seabios-cbfs-payloads-run-unmeasured.md) gives the security grounds, who is affected and the fix state. The [audit notes](../../docs/audits/exp-u64-2026-12-15.md) list the other findings.

## Setup

| Item | Version |
|---|---|
| coreboot | `main` at `b141b70b`, QEMU q35 board, TPM 2.0 measured boot ([A.config](logs/roms/A.config)) |
| SeaBIOS | `master` at `28aa4634`, built as the coreboot payload ([A.seabios-rev](logs/roms/A.seabios-rev)) |
| Build | coreboot SDK container of 27 September 2026 ([build-host.txt](logs/build-host.txt), [build.sh](scripts/build.sh)) |
| Emulator | QEMU 8.2.2 with KVM and swtpm 0.7.3, a new TPM state for each boot ([boot-host.txt](logs/boot-host.txt), [run.sh](scripts/run.sh)) |
| Reader | a small Linux initramfs that prints the SHA-256 PCRs 0 to 23 and the event log on the serial port ([make-reader.sh](scripts/make-reader.sh)) |

KSM was on in the host kernel (`ksm_run=1` in [boot-host.txt](logs/boot-host.txt)). It merges identical memory pages, which can change timing and memory figures but not PCR values.

The images differ only as listed below. [variants.sh](scripts/variants.sh) made the variants from the built images and recorded the hashes in [variants.log](logs/variants.log).

| Image | What it is |
|---|---|
| A | coreboot with measured boot, no verified boot and no CBFS verification, the coreboot defaults for those two options |
| A-probe | A with a test payload `img/u64ver` and a `bootorder` file that lists it first ([probe.S](scripts/probe.S), [bootorder-probe](scripts/bootorder-probe)) |
| A-rsmod | A with one byte changed in a console message of romstage, as a control |

## Result

| Boot | Test payload ran | PCRs that differ from A, of 0 to 23 |
|---|---|---|
| A-probe | yes | none |
| A-rsmod | no | 2 and 10 |

Source: [compare.txt](logs/compare.txt). PCR 10 is the IMA register of the reader kernel. It probably moves only because IMA records an aggregate of PCRs 0 to 9 at boot.

The payload returns to SeaBIOS before disk boot ([A-probe/serial.log](logs/runs/A-probe/serial.log), lines 1110 to 1117):

```text
Booting from CBFS..Run img/u64ver
Calling addr 0x00200000

[U64-VER] CBFS payload img/u64ver ran, returning to SeaBIOS
enter handle_18:
  NULL
.
Booting from Hard Disk..Booting from 0000:7c00
```

The bootblock, romstage, postcar, ramstage, `fallback/payload` and the FMAP have the same SHA-256 in both images. Only `bootorder` and `img/u64ver` are new.

SeaBIOS passes the same 17 events to the OS in both boots, by PCR, event type and SHA-256 digest ([evlog-A-B.txt](logs/evlog-A-B.txt)). That log lacks the events that coreboot logged before SeaBIOS started, so replaying it doesn't give the PCR 2 of either boot. The open SeaBIOS change [96058](https://review.coreboot.org/c/seabios/+/96058) is about keeping those events.

<details><summary>PCRs 0 to 7 of boots A and A-probe</summary>

Both [A/pcrs.txt](logs/runs/A/pcrs.txt) and [A-probe/pcrs.txt](logs/runs/A-probe/pcrs.txt) start with these lines, and `diff` of the two files prints nothing.

```text
PCR-sha256-0=E21B703EE69C77476BCCB43EC0336A9A1B2914B378944F7B00A10214CA8FEA93
PCR-sha256-1=0E0D2DBCDB07ABCF0A99E31DCCC56F81B79E9683B70320D62C5B40F79BC25365
PCR-sha256-2=2F43E2D864C1D7012CB39CDAA2D6DD950E9D13A6BEBE932696920B9A23E6CAEA
PCR-sha256-3=E21B703EE69C77476BCCB43EC0336A9A1B2914B378944F7B00A10214CA8FEA93
PCR-sha256-4=BE80E4D23A51D9FF06F27AD2AFE668EEFD262FEF618F41A7B75B4588850217DA
PCR-sha256-5=74A3472E037DE8103CF7E1A71398868E59065E917967BBF51EA9753D506AB5F5
PCR-sha256-6=E21B703EE69C77476BCCB43EC0336A9A1B2914B378944F7B00A10214CA8FEA93
PCR-sha256-7=E21B703EE69C77476BCCB43EC0336A9A1B2914B378944F7B00A10214CA8FEA93
```

</details>

## Where the code is

The CBFS boot entry, [`boot_cbfs()`](https://github.com/coreboot/seabios/blob/28aa46349b97ef0ebf742ae4fb9f9fad03578670/src/boot.c#L947-L953), hands the file to [`cbfs_run_payload()`](https://github.com/coreboot/seabios/blob/28aa46349b97ef0ebf742ae4fb9f9fad03578670/src/fw/coreboot.c#L503-L524). It loads the segments and calls the entry point without calling the TPM code.

Before running other code, SeaBIOS measures disk boot sectors at [boot.c line 910](https://github.com/coreboot/seabios/blob/28aa46349b97ef0ebf742ae4fb9f9fad03578670/src/boot.c#L910) and the first 512 bytes of a CD-ROM boot image at [line 936](https://github.com/coreboot/seabios/blob/28aa46349b97ef0ebf742ae4fb9f9fad03578670/src/boot.c#L936). Option ROMs are measured at [optionroms.c line 138](https://github.com/coreboot/seabios/blob/28aa46349b97ef0ebf742ae4fb9f9fad03578670/src/optionroms.c#L138), before they run. See [source excerpts](logs/source/src-seabios.txt).

## With CBFS verification

Images B and C use verified boot with two RW slots and CBFS verification. When the test added the two files to them, cbfstool also rewrote the bootblock. The coreboot [Kconfig help](https://github.com/coreboot/coreboot/blob/b141b70b0241898f48306e81d528d8ced488665e/src/lib/Kconfig.cbfs_verification#L7-L19) says that cbfstool updates the hash embedded in the bootblock whenever it changes the CBFS. Both runs fall outside the advisory's threat model, which requires an unchanged bootblock.

| Boot | Base | Bootblock SHA-256 | Payload ran | PCRs that differ from the base |
|---|---|---|---|---|
| B-probe | B | `6dbc3312` became `96dc6a9c` | yes | none |
| C-probe | C | `6566d6db` became `78caf7be` | yes | 2 and 10 |

C is B with a test change that makes coreboot measure the bootblock when CBFS verification is on. In C-probe, PCR 2 moved because the bootblock changed. PCR 4 stayed the same, so the payload itself was still not measured. In B-probe no PCR moved, because unmodified coreboot skips the bootblock measurement in this configuration. The [coreboot proof folder](../coreboot__coreboot__crtm-skips-bootblock-with-cbfs-verification/README.md) has that bug and the B and C boots.

## The first run

The first run of the audit used other builds: coreboot `f7f284cf`, SeaBIOS 1.17.0 (`b52ca86e`), QEMU 9.1.3 without KVM and swtpm 0.9.0, as it recorded them, with KSM on. No PCR of 0 to 23 differs between [cb-A1-stock](logs/first-run/cb-A1-stock.serial.log) and [cb-A5-chain](logs/first-run/cb-A5-chain.serial.log). None differs between [cb-B1-vboot-stock](../coreboot__coreboot__crtm-skips-bootblock-with-cbfs-verification/logs/first-run/cb-B1-vboot-stock.serial.log) and [cb-B5-chain](logs/first-run/cb-B5-chain.serial.log) either. Both payload runs print `[U64] UNMEASURED_CBFS_PAYLOAD_EXECUTED_BEFORE_OS`.

That run also tested a prototype SeaBIOS change that measures the payload into PCR 4 before running it. With the change, the payload moved PCRs 4 and 10 ([sb-arm2-stock](logs/first-run/sb-arm2-stock.serial.log) and [sb-arm2-imgprobe](logs/first-run/sb-arm2-imgprobe.serial.log)). With the change reverted, no PCR moved ([sb-arm3-rev-stock](logs/first-run/sb-arm3-rev-stock.serial.log) and [sb-arm3-rev-imgprobe](logs/first-run/sb-arm3-rev-imgprobe.serial.log)). The first run's prototype and test payload are unpublished.

Removing the option ROM of the emulated network card moved PCRs 2 and 10 ([cb-A2-no-oprom](logs/first-run/cb-A2-no-oprom.serial.log)). A change to romstage moved them too ([cb-A3-romstage-tamper](logs/first-run/cb-A3-romstage-tamper.serial.log)). A changed `revision` file and an added `bootorder` file moved nothing ([cb-A4-unmeasured-cbfs](logs/first-run/cb-A4-unmeasured-cbfs.serial.log)). coreboot doesn't open either file, and neither is code.

## What a fix needs

`cbfs_run_payload()` should measure the payload and log an event before it calls the entry point. PCR 4 would match how SeaBIOS records boot sectors. No SeaBIOS patch is proposed here.

## Not tested

- Real hardware with Boot Guard or with a write-protected range that covers the bootblock.
- Other ways to add a payload when CBFS verification is on.
- Verification didn't repeat the first run's Anti Evil Maid boots sealed to firmware PCRs. Their records are in the [Anti Evil Maid proof folder](../QubesOS__qubes-antievilmaid__srtm-seal-firmware-changes/README.md).

## Files

- [logs/runs/](logs/runs/A/serial.log): one folder per boot (A, A-probe, A-rsmod, B-probe, C-probe) with the serial log, the PCR list and the QEMU and swtpm logs.
- [logs/compare.txt](logs/compare.txt): which PCRs differ for each pair of boots, for all nine boots of the verification.
- [logs/variants.log](logs/variants.log): SHA-256 of each image and of the CBFS files that coreboot measures, plus `bootorder` and the test payload.
- [logs/evlog-A-B.txt](logs/evlog-A-B.txt): the decoded event logs of A, A-probe, B and B-probe.
- [logs/roms/](logs/roms/A.config): the build configuration of A and the CBFS listings of the images.
- [logs/build-A.log](logs/build-A.log), [logs/build-host.txt](logs/build-host.txt), [logs/boot-host.txt](logs/boot-host.txt), [logs/boot-trace.txt](logs/boot-trace.txt): the build, the host records and the trace of one boot script run.
- [logs/first-run/](logs/first-run/cb-A1-stock.serial.log): serial logs of the first run.
- [scripts/](scripts/build.sh): the build, variant, reader, boot, compare and event-log scripts, the test payload and its `bootorder` file.

Host names, internal paths and an internal run name in the logs and scripts were replaced with neutral words, for example `kvm-host` and `/lab`. Nothing else was changed.

Models used: finding and first run by Gemini 4 Neon, verification runs by Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
