# Dasharo edk2: three claims about the measurement of Setup settings

Dasharo firmware measures its Setup settings into PCR 1. The audit made three claims about the edk2 library that does this, `DasharoVariablesLib.c`. The verification refuted one as a security issue and confirmed the other two as small bugs without security impact.

| Claim | Verdict | Tag |
|---|---|---|
| [A Setup admin password leaves the PCRs unchanged][c-pw] | observed, refuted as a security issue | no tag |
| [Each measurement hashes only the value of the setting][c-val] | confirmed in the source | `bug:low` |
| [The sort buffer is 2 bytes for 8-byte elements][c-sort] | confirmed with a sanitizer harness | `bug:low` |

[c-pw]: #a-setup-admin-password-leaves-the-pcrs-unchanged
[c-val]: #each-measurement-hashes-only-the-value-of-the-setting
[c-sort]: #the-sort-buffer-is-2-bytes-for-8-byte-elements

None was sent upstream, because non-security findings stay in this tracker. The [audit notes](../../docs/audits/exp-u64-2026-12-15.md) list the other findings.

The source links point at the `dasharo` branch at `32ed9700`, which was unchanged on 16 December 2026. The file matches the first run's build, edk2 `994cdd45`.

## A Setup admin password leaves the PCRs unchanged

The first run booted Dasharo v0.3.0-rc2 for QEMU q35 (coreboot `21e0bf2d`, edk2 `994cdd45`) in QEMU 9.1.3 without KVM and swtpm 0.9.0, as it recorded them, with KSM on. KSM merges identical pages and can affect timing and memory use, but not PCR values. It changed one setting in Setup for each boot and compared the 24 SHA-256 PCRs with a boot without changes ([d30-setup-base](logs/d30-setup-base.serial.log)).

| Boot | Change in Setup | PCRs that differ from the baseline |
|---|---|---|
| [d30-D2-netboot-on](logs/d30-D2-netboot-on.serial.log) | network boot on | 1 and 10 |
| [d30-D3-usb-ms-off](logs/d30-D3-usb-ms-off.serial.log) | USB mass storage off | 1 and 10 |
| [d30-D4-ps2-off](logs/d30-D4-ps2-off.serial.log) | PS/2 controller off | 1 and 10 |
| [d30-D5-oprom-off](logs/d30-D5-oprom-off.serial.log) | option ROMs disabled | 1, 2 and 10 |
| [d30-D7-sb-real-boot](logs/d30-D7-sb-real-boot.serial.log) | Secure Boot enabled | 2, 4, 7 and 10 |
| [d30-D6-setup-pw-set](logs/d30-D6-setup-pw-set.serial.log) | admin password set | none |

After the password was set, F2 asked for it ([d30-D6-verify-pw-prompt.log](logs/d30-D6-verify-pw-prompt.log)):

```text
Please input admin password
```

[`DasharoMeasureVariables()`](https://github.com/Dasharo/edk2/blob/32ed9700120ee2129eb7ad5b8a91011a35eab74c/DasharoModulePkg/Library/DasharoVariablesLib/DasharoVariablesLib.c#L668-L680) measures only the Dasharo feature settings and the APU settings. The password variables are not among them.

This isn't a security issue. The password gates interactive access to Setup. The library measures every variable under the GUID of the Dasharo feature settings, except four that hold platform state such as the SMBIOS serial number ([`mUnmeasuredVariables`](https://github.com/Dasharo/edk2/blob/32ed9700120ee2129eb7ad5b8a91011a35eab74c/DasharoModulePkg/Library/DasharoVariablesLib/DasharoVariablesLib.c#L43-L53)). Each change to a Dasharo feature setting in the table moved PCR 1, and enabling Secure Boot moved PCR 7. Clearing the password requires writing to flash, which the password never protected. Upstream edk2 doesn't measure password variables either: its Tcg2Dxe measures the Secure Boot variables and the boot options, and its source at `245e81ea` has no reference to a password.

## Each measurement hashes only the value of the setting

[`MeasureVariable()`](https://github.com/Dasharo/edk2/blob/32ed9700120ee2129eb7ad5b8a91011a35eab74c/DasharoModulePkg/Library/DasharoVariablesLib/DasharoVariablesLib.c#L477-L484) passes the value bytes and their size as the data to hash. The logged event contains the full UEFI variable record, including the name and vendor GUID. So a digest in PCR 1 doesn't bind the name of the setting. A tool that replays the log by hashing each event won't get the same digests.

Only the source confirms this. The first run recorded no output from its reported event log check. The bug crosses no boundary, so it is hardening.

## The sort buffer is 2 bytes for 8-byte elements

[`MeasureVariables()`](https://github.com/Dasharo/edk2/blob/32ed9700120ee2129eb7ad5b8a91011a35eab74c/DasharoModulePkg/Library/DasharoVariablesLib/DasharoVariablesLib.c#L563) declares `CHAR16 SortBuf;`, 2 bytes. It then passes that variable to [`QuickSort()`](https://github.com/Dasharo/edk2/blob/32ed9700120ee2129eb7ad5b8a91011a35eab74c/DasharoModulePkg/Library/DasharoVariablesLib/DasharoVariablesLib.c#L641-L647) as the swap buffer for 8-byte name pointers. QuickSort copies a whole element into that buffer, so every boot with more than one setting writes 6 bytes past it on the stack.

The harness [sortbuf.c](scripts/sortbuf.c) runs the same sort with gcc 13.3, AddressSanitizer and UBSan. With the current declaration it reports ([sortbuf-sanitizer.txt](logs/sortbuf-sanitizer.txt)):

```text
==547836==ERROR: AddressSanitizer: stack-buffer-overflow on address 0x785ac1500032 at pc 0x785ac44fb303 bp 0x7ffd3b1444e0 sp 0x7ffd3b143c88
WRITE of size 8 at 0x785ac1500032 thread T0
[...]
    [48, 50) 'SortBuf' (line 77) <== Memory access at offset 50 overflows this variable
```

With `CHAR16 *SortBuf;` the harness sorts all 7 names and exits 0. The first case exited 141 because of the pipe to `head`, not the sanitizer.

The first run disassembled Tcg2Dxe from its build ([Tcg2Dxe-MeasureVariables-disasm.txt](logs/Tcg2Dxe-MeasureVariables-disasm.txt), lines 409 to 417). The buffer is at `-0x62(%rbp)` and the element size is 8. By that run's reading, the extra bytes land on a local variable that the function no longer uses. No input that an attacker controls reaches this code, so no security impact is claimed.

## Files

- [logs/](logs/d30-setup-base.serial.log): the serial logs of the Setup boots, the password prompt, the disassembly and the sanitizer output.
- [scripts/sortbuf.c](scripts/sortbuf.c): the sanitizer harness.
- [scripts/run_dasharo_setup.py](scripts/run_dasharo_setup.py) and [scripts/run_dasharo_setup_matrix.py](scripts/run_dasharo_setup_matrix.py): the scripts of the first run that drove Setup over the serial console.
- [scripts/test_dasharo_sb_real.py](scripts/test_dasharo_sb_real.py): the first run's Secure Boot script.

Internal paths and one host name in the logs and scripts were replaced with `/work` and `build-host`. Nothing else was changed.

Models used: finding, first run and Setup scripts by Gemini 4 Neon, verification and sanitizer harness by Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
