# coreboot leaves the bootblock and romstage out of PCR 2 when CBFS verification is on

On x86 boards with the bootblock in CBFS, coreboot with CBFS verification and TPM measured boot fails to measure the bootblock, then skips romstage measurement. Boot continues without either stage in PCR 2 or the event log. In the test, a bootblock with one changed byte gave the same 24 PCRs as the unmodified one. This bug has [no security impact](#why-this-is-not-a-security-issue).

This finding stays in the tracker, unreported upstream. The [audit notes](../../docs/audits/exp-u64-2026-12-15.md) list the other findings.

## What the boot log shows

Lines 1441 to 1444 of [B/serial.log](logs/runs/B/serial.log), with the colour codes removed:

```text
[ERROR]  CBFS ERROR: 'bootblock' does not have a file hash!
[INFO ]  TSPI: Couldn't measure bootblock into CRTM!
[WARN ]  Initializing CRTM failed!
[ERROR]  CBFS ERROR: failed to measure 'fallback/romstage' into TPM log
```

## The cause

[`tspi_init_crtm()`](https://github.com/coreboot/coreboot/blob/b141b70b0241898f48306e81d528d8ced488665e/src/security/tpm/tspi/crtm.c#L72-L93) measures the bootblock by looking it up in CBFS. On x86 with the bootblock in CBFS and without separate Top Swap regions, it uses `cbfs_ro_type_map()`, which checks the file hash when CBFS verification is on. cbfstool never gives the bootblock a file hash ([`verification_exclude()`](https://github.com/coreboot/coreboot/blob/b141b70b0241898f48306e81d528d8ced488665e/util/cbfstool/cbfstool.c#L184-L195)), because the bootblock holds the hash anchor itself. The lookup and the subsequent romstage measurement fail. Later stages are still measured.

The Top Swap branch of the same function reads the bootblock with `cbfs_unverified_area_type_alloc()`, added in coreboot change [89691](https://review.coreboot.org/c/coreboot/+/89691). Its commit message says that "bootblock serves as a container of hashes and is not verified itself". Boards that take the other branches of the function (no bootblock in CBFS, or a bootblock that the SoC code measures) were not tested.

## Runs

| Image | What it is | Bootblock and romstage measured | PCRs that differ from its base, of 0 to 23 |
|---|---|---|---|
| B | coreboot `main` at `b141b70b` with verified boot (two RW slots), CBFS verification and TPM measured boot ([B.config](logs/roms/B.config)) | no | base |
| B-bbmod | B with one byte changed in the bootblock banner (`bootblock starting` became `Bootblock starting`) | no | none |
| C | B with the test change below ([C.config](logs/roms/C.config)) | yes (`CRTM initialized.` at line 1544 of [C/serial.log](logs/runs/C/serial.log)) | base |
| C-bbmod | C with the same byte changed | yes | 2 and 10 |

[compare.txt](logs/compare.txt) gives the results. [variants.log](logs/variants.log) lists the hashes of each image and its measured files. PCR 10 is the IMA register of the reader kernel. It probably follows PCR 2 because IMA records an aggregate of PCRs 0 to 9 at boot.

The test change makes coreboot read the bootblock through `cbfs_unverified_area_type_alloc("COREBOOT", "bootblock", ...)` in the branch without Top Swap, as the Top Swap branch does ([C-crtm-test-change.diff](logs/C-crtm-test-change.diff)). This test change hasn't been reviewed.

All four images were built in the coreboot SDK container with SeaBIOS `master` at `28aa4634` as the payload ([build-B.log](logs/build-B.log), [build-C.log](logs/build-C.log)). They booted in QEMU 8.2.2 with KVM and swtpm 0.7.3, with a new TPM state for each boot and KSM on in the host kernel. KSM merges identical pages and can affect timing and memory use, but not PCR values. The build and boot scripts are in the [SeaBIOS proof folder](../seabios__seabios__cbfs-payload-unmeasured/README.md#setup), which describes the same nine boots of the verification.

## The first run

The first run found the same with its own coreboot `f7f284cf` builds. It recorded QEMU 9.1.3 without KVM, swtpm 0.9.0 and KSM on.

| Boot | Bootblock changed | PCRs that differ from cb-B1-vboot-stock |
|---|---|---|
| [cb-B2-vboot-ro-bootblock][fr-b2] | yes, its banner says `TAMPBLOCK starting` | none |
| [cb-arm3-reverted-stock][fr-arm3], a rebuild without its test change | no | none |

[fr-b2]: logs/first-run/cb-B2-vboot-ro-bootblock.serial.log
[fr-arm3]: logs/first-run/cb-arm3-reverted-stock.serial.log

With a test change like the one above, a bootblock changed in the same way moved PCRs 2 and 10 ([cb-arm2-fixed-stock](logs/first-run/cb-arm2-fixed-stock.serial.log) against [cb-arm2-fixed-tampered](logs/first-run/cb-arm2-fixed-tampered.serial.log)). The bootblock digest in PCR 2 went from `79331cb1` to `96ae010d`.

With slot A corrupted, the firmware logged `Slot B is selected` and booted the identical slot B, and no PCR moved ([cb-B3-vboot-rwa-tamper](logs/first-run/cb-B3-vboot-rwa-tamper.serial.log)). With both slots corrupted, it logged `Recovery requested (0x1009000e)`, and PCRs 1 and 10 moved ([cb-B4-vboot-rwab-tamper](logs/first-run/cb-B4-vboot-rwab-tamper.serial.log)).

## Dasharo is not affected

Dasharo's coreboot skips the hash check for the bootblock in [`src/lib/cbfs.c`, lines 549 to 554](https://github.com/Dasharo/coreboot/blob/a57f984ef3c8d042da051a46ef544e7d6e980e95/src/lib/cbfs.c#L549-L554), with the comment "Bootblock will never have its hash due to how CBFS_VERIFICATION works". In the first run, a Dasharo v0.2.1-rc1 build with verified boot logged `CRTM initialized.` and measured both the bootblock and romstage into PCR 2 ([dasharo-vboot-stock](logs/first-run/dasharo-vboot-stock.serial.log)). The run notes also report CBFS verification was on. The same build with a changed bootblock banner logged a different bootblock digest, `95cb522c` instead of `df560476`, and the same romstage digest ([dasharo-vboot-tampblock](logs/first-run/dasharo-vboot-tampblock.serial.log), line 500 of both logs). Both logs end at payload launch and contain coreboot measurements but no PCR list.

## Why this is not a security issue

CBFS verification assumes that the bootblock can't change. The coreboot [Kconfig help](https://github.com/coreboot/coreboot/blob/b141b70b0241898f48306e81d528d8ced488665e/src/lib/Kconfig.cbfs_verification#L7-L19) says the option "only makes sense if you use some out-of-band mechanism to guarantee the integrity of the bootblock itself, such as Intel Boot Guard or flash write-protection". Under that assumption an attacker can't change the bootblock, and a changed romstage fails verification against the hash anchor in the bootblock. A writable bootblock measures itself first, so it can report any value even without this bug.

The missing events leave the log and remote attestation incomplete but don't let an attacker bypass measured boot. The first run also sealed Anti Evil Maid to the firmware PCRs, a setup Qubes OS doesn't ship. It did not notice the changed bootblock until the test change was in ([Anti Evil Maid proof folder](../QubesOS__qubes-antievilmaid__srtm-seal-firmware-changes/README.md)).

## Upstream state

On 16 December 2026, coreboot `main` at `3123d7cd` still used that lookup, at line 87 of the same file. On 15 December the verification found no open or merged change on coreboot Gerrit that fixes it ([design-and-source.txt](logs/design-and-source.txt) has the excerpts it used). The test change and Dasharo's skip show two possible fixes.

## Not tested

- Real hardware, Boot Guard and flash write protection.
- Boards with separate Top Swap regions, or whose bootblock isn't in CBFS.
- Verified boot without CBFS verification.

In two files, a host name and an internal run name were replaced with `lab-host` and `audit-verify`. Nothing else was changed.

Models used: finding and first run by Gemini 4 Neon, verification runs by Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
