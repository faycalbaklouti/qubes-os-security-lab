# Dasharo for QEMU q35: measured boot, Secure Boot and firmware update checks

The first run booted Dasharo v0.2.1-rc1 and v0.3.0-rc2 for QEMU q35 with swtpm. It reproduced two known Dasharo issues, neither seen on v0.3.0-rc2.

The verification didn't repeat these boots. The [audit notes](../../docs/audits/exp-u64-2026-12-15.md) list all findings, and the Setup checks of v0.3.0-rc2 are in the [Dasharo edk2 proof folder](../Dasharo__edk2__dasharo-variables-measurement/README.md).

## Setup

| Item | Version |
|---|---|
| Dasharo v0.2.1-rc1 | Dasharo coreboot `a57f984e` with edk2 `994cdd45` |
| Dasharo v0.3.0-rc2 | Dasharo coreboot `21e0bf2d` (tag `qemu_q35_v0.3.0-rc2`) with edk2 `994cdd45` |
| Dasharo Tools Suite | `dts-scripts` `3b6df51a` |
| Emulator | QEMU 9.1.3 without KVM and swtpm 0.9.0 in a container, as the first run recorded them, with KSM on in the host kernel |

KSM merges identical pages and can affect timing and memory use, but not PCR values.

## Results

| Check | Version | Result | Log |
|---|---|---|---|
| Event log against the PCRs, SHA-256 bank | both | matched PCRs 0 to 9 in the first run's replay | [d21-D1a](logs/d21-D1a-sha256.serial.log), [d30-D1c](logs/d30-D1c-sha256.serial.log) |
| Event log against the PCRs, several banks | v0.2.1-rc1 | SHA-384 PCR 2 didn't match, as in [Dasharo/dasharo-issues#1354][i1354] | [d21-D1b](logs/d21-D1b-multibank.serial.log) |
| Event log against the PCRs, four banks | v0.3.0-rc2 | all four banks matched | [d30-D1d](logs/d30-D1d-multibank.serial.log) |
| romstage changed | v0.2.1-rc1 | PCRs 2 and 10 moved | [d21-D9](logs/d21-D9-romstage-tamper.serial.log) |
| Firmware update mode requested from the running OS | v0.2.1-rc1 | the next boot stopped at a warning that asks for a key press | [d21-D10](logs/d21-D10-runtime-fum.serial.log) |
| Capsule without a signature or driver | v0.2.1-rc1 | rejected | [d21-U1](logs/d21-U1-unsigned-nodrv.serial.log) |
| Capsule signed with a key the firmware doesn't trust | v0.2.1-rc1 | rejected | [d21-U4](logs/d21-U4-testcert-signed.serial.log) |
| Capsule without a signature that carries a driver | v0.2.1-rc1 | the driver ran during the update, also with Secure Boot enabled in the settings, as in [Dasharo/dasharo-issues#1075][i1075] | [d21-U2](logs/d21-U2-unsigned-edrv.serial.log), [d21-U2b](logs/d21-U2b-unsigned-edrv2.serial.log), [d21-sb-on-u2](logs/d21-sb-on-u2.serial.log) |
| The same capsule | v0.3.0-rc2 | rejected | [d30-U3](logs/d30-U3-v2-unsigned-edrv.serial.log) |
| `verify_artifacts()` of the Dasharo Tools Suite | `3b6df51a` | rejected three bad inputs and accepted a correctly signed file | [dts-verify-artifacts.log](logs/dts-verify-artifacts.log) |

The romstage row compares against d21-D1a. The first run's harness replayed the event logs. The logs contain each bank's PCR values but no replay output. The first run reported a mismatch for the SHA-384 PCR 2 in d21-D1b, `E1D2CD0170C41DA8...`.

## Firmware update mode

After the OS requested firmware update mode, the next boot showed a warning, waited for a key press and booted normally without one (log line 2592). The warning counted down from 30 seconds. One frame from [d21-D10](logs/d21-D10-runtime-fum.serial.log), lines 1609 to 1623, without borders, control codes or blank lines:

```text
Update Mode. All firmware write protections are disabled in this mode.
If you intend to update the firmware, press the key listed below to
proceed; otherwise, press any other key or wait for the timeout.
Press 3 to continue.
(The platform will automatically reboot and disable Firmware Update Mode
automatically in 3 seconds.)
```

## Capsules

On v0.2.1-rc1, both rejected capsules left the status `0x8000000000000006` in their result variables. The variables are `Capsule0000` and `Capsule0001`. In the log the status is the 8 bytes `0600000000000080` after the time stamp of each variable.

The capsule's test driver printed a marker during the update boot. The driver read `SecureBoot` as 0 while it ran. Lines 1014 to 1020 of [d21-sb-on-u2](logs/d21-sb-on-u2.serial.log):

```text
[U64] UNSIGNED_EMBEDDED_DRIVER_EXECUTED_IN_DXE!

[U64] UNSIGNED_EMBEDDED_DRIVER_EXECUTED_IN_DXE!
[U64] GetVariable(SecureBoot) rc_low=00 val=00
[U64] GetVariable(FirmwareUpdateMode) rc_low=00 val=01
[U64] GetVariable(FirmwareUpdateModeRequest) rc_low=0e val=ff
[U64] UNSIGNED_EMBEDDED_DRIVER_RETURNING_ABORTED
```

The OS read `SecureBoot` as 1 before and after that boot, and PCR 7 was `67FB7B4A...` both times. The test driver is not published, because Dasharo already tracks the issue.

On v0.3.0-rc2 the same capsule stopped at the update screen ([d30-U3](logs/d30-U3-v2-unsigned-edrv.serial.log)):

```text
- Result: Capsule has failed FMP validation (error: Unsupported)
- No payloads were processed.
```

## Dasharo Tools Suite

The test ran `verify_artifacts()` from `dts-scripts` in a harness, without a device. [dts-verify-artifacts.log](logs/dts-verify-artifacts.log) has the exit codes:

```text
CASE1_VALID_RC=0
CASE2_UNSIGNED_RC=2
CASE3_TAMPERED_PAYLOAD_RC=1
CASE4_UNTRUSTED_KEY_RC=2
```

## Not tested

- Real hardware, including flash write protection, Intel Boot Guard, the Intel ME and DMA protection before the OS.
- Firmware releases for real laptops.

The logs are copied unchanged.

[i1075]: https://github.com/Dasharo/dasharo-issues/issues/1075
[i1354]: https://github.com/Dasharo/dasharo-issues/issues/1354

Models used: runs and harness by Gemini 4 Neon, review of the logs and text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
