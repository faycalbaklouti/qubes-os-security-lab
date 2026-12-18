# SeaBIOS: a payload added to the firmware flash runs without being measured

An attacker who can write the firmware flash of a machine with coreboot and SeaBIOS, but must leave its bootblock unchanged, can add a payload that SeaBIOS runs before the operating system. The payload bypasses measured boot because SeaBIOS doesn't measure it into the TPM. This requires coreboot with TPM measured boot, no CBFS verification and a protected bootblock. In a test in QEMU with swtpm, an added payload ran before the disk boot, and all 24 SHA-256 PCRs matched the boot without it. No hardware flash protection was tested.

This affects secrets sealed to PCRs 0 to 7 and remote attestation services that rely on those PCRs to detect firmware changes.

Rating: low. Measured boot is optional in coreboot, and the issue requires the combination above. The audit found no such board but didn't survey hardware. Where the attacker can change the bootblock too, this gives nothing new, because the bootblock measures itself first and can report any value. Qubes OS Anti Evil Maid doesn't use these PCRs in its default setup.

[SeaBIOS](https://www.seabios.org/) is a third-party project, and this page is not a Qubes Security Bulletin. The audit covered SeaBIOS at commit `28aa4634` with coreboot at `b141b70b`. Its first run used SeaBIOS 1.17.0 with coreboot `f7f284cf`.

## What happens

When SeaBIOS runs as the coreboot payload, it lists every CBFS file named `img/...` as a boot entry ([`cbfs_payload_setup()`](https://github.com/coreboot/seabios/blob/28aa46349b97ef0ebf742ae4fb9f9fad03578670/src/fw/coreboot.c#L554-L568)). A `bootorder` file in CBFS can put such an entry first. Booting the entry goes through [`cbfs_run_payload()`](https://github.com/coreboot/seabios/blob/28aa46349b97ef0ebf742ae4fb9f9fad03578670/src/fw/coreboot.c#L503-L524). That function loads the segments and calls the entry point with no measurement. SeaBIOS measures the other code it starts, such as disk boot sectors and option ROMs, before running it.

coreboot measures only the files that it loads itself. In the test it measured the bootblock, romstage, postcar, ramstage, SeaBIOS and the flash map. None changed when the files were added.

## Qubes OS

Anti Evil Maid in its default setup seals to PCRs 13, 17, 18 and 19 from the Intel TXT measured launch ([`anti-evil-maid.conf`](https://github.com/QubesOS/qubes-antievilmaid/blob/c085d776c499618cffbb4de062a43c39dd85920d/etc/anti-evil-maid.conf#L16)), not to the firmware PCRs. Sealing to firmware PCRs on such a machine relies on what SeaBIOS measures. In the first run on a Qubes OS 4.3.2 virtual machine with that setup, Anti Evil Maid still unsealed its freshness token after the added payload ran ([records](../../proofs/QubesOS__qubes-antievilmaid__srtm-seal-firmware-changes/README.md)).

HVM qubes run SeaBIOS under QEMU, not as a coreboot payload, so this code path doesn't run there.

## Am I affected?

A machine is affected only if all of these hold:

1. Its firmware is coreboot with SeaBIOS, built with TPM measured boot and without CBFS verification.
2. Something relies on its PCRs 0 to 7, for example an Anti Evil Maid seal list or a remote attestation service.
3. The board keeps the bootblock from changing, for example with a write-protected range that covers it, but an attacker can write the rest of the flash.

coreboot stores its `.config` in the image as the CBFS file `config`. The test image used these settings:

```text
CONFIG_TPM_MEASURED_BOOT=y
# CONFIG_CBFS_VERIFICATION is not set
CONFIG_PAYLOAD_SEABIOS=y
```

To print the Anti Evil Maid seal list in dom0:

```sh
grep '^SEAL=' /etc/anti-evil-maid.conf
```

The default line has no firmware PCR:

```text
SEAL="--pcr 13 --pcr 17 --pcr 18 --pcr 19"
```

To list bootable CBFS payloads, run `cbfstool <image> print` and look for names starting with `img/`. The modified test image included:

```text
img/u64ver                     0x3a9c0    simple elf       4255 none
bootorder                      0x3bac0    raw                49 none
```

A payload that isn't in the image you or your vendor built is a sign that someone changed the flash. The audit didn't test reading flash on a running machine.

## Workaround

No workaround was tested. Until SeaBIOS measures these payloads, don't rely on PCRs 0 to 7 alone to notice changes to the flash of such a machine.

## How to check a fix

Boot an image with an added payload and a fresh TPM, and compare its PCRs with those of the same image without the payload. With a fix, at least one PCR differs, and the event log has an entry for the payload. The [proof folder](../../proofs/seabios__seabios__cbfs-payload-unmeasured/README.md) has the scripts for this test. In the first run, PCR 4 differed when a SeaBIOS prototype measured the payload into it. That prototype is not published.

## Fix state

On 16 December 2026, SeaBIOS `master` was still at `28aa4634`. On 15 December the verification found no change on the SeaBIOS list or on Gerrit that measures these payloads. The open SeaBIOS change [96058](https://review.coreboot.org/c/seabios/+/96058) keeps the event log of coreboot and doesn't measure payloads. This audit reported it to the [SeaBIOS list](https://mail.coreboot.org/archives/list/seabios@seabios.org/thread/A4KWOTDXN5VUJDGE5O27YZUI6IXYJWBJ/) on 17 December 2026, tagged `[sec:low]`, and there is no reply yet.

## Evidence

The payload printed its marker and returned before SeaBIOS booted the disk (serial log, lines 1110 to 1117):

```text
Booting from CBFS..Run img/u64ver
Calling addr 0x00200000

[U64-VER] CBFS payload img/u64ver ran, returning to SeaBIOS
enter handle_18:
  NULL
.
Booting from Hard Disk..Booting from 0000:7c00
```

| Boot | Payload ran | PCRs that differ from the stock boot, of 0 to 23 |
|---|---|---|
| stock image with the payload and `bootorder` | yes | none |
| stock image with one byte changed in romstage, as a control | no | 2 and 10 |

The [proof folder](../../proofs/seabios__seabios__cbfs-payload-unmeasured/README.md) has the setup, all boots, the hashes of the measured files and the runs with CBFS verification. See the [audit notes](../../docs/audits/exp-u64-2026-12-15.md) for other findings.

Models used: finding and first run by Gemini 4 Neon, verification by Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
