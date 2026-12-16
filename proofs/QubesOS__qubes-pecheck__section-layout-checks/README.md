# `pecheck --strict` accepts images whose sections overlap or lie outside the image

The Qubes tool that validates EFI binaries accepts malformed section layouts even in its strict mode. `pecheck --strict` passes a binary whose sections overlap, whose section sits on top of the PE headers, or whose `SizeOfImage` is 0. All seven hand-made mutations of real EFI binaries pass, and a prototype with stricter checks rejects the four with a bad layout or size.

A search of 204 default branches, 123 from QubesOS, found `pecheck` only in its own repository (`logs/pecheck-callers.log`). Other callers weren't searched for. An earlier patch in this tracker fixes other faults in the same tool ([row 8 of advisory 53](../../advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md)), and none of them is about overlapping sections or `SizeOfImage`. Nothing was exploited, and this is a gap in a validation tool. Verdict: `bug:low`, kept in this tracker.

## Result

The base file is `EFI/BOOT/BOOTX64.EFI` from the R4.3.2 ISO, 1,941,504 bytes with four sections. The first run's notes name `fwupdx64.efi.signed` as a second base, but the log doesn't identify which mutation used it. M7 probably did, because the GRUB binary of the ISO has no signature table ([01-iso-efi-facts.txt](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/01-iso-efi-facts.txt)). The descriptions below follow the names in the log and those notes. In the log, 0 means accepted and 1 rejected (`logs/pecheck-verify.log`, from line 1070):

| Mutation | Stock `--strict` | Prototype `--strict` |
|---|---|---|
| M1: `.data` moved onto `.text`, its content flags cleared | accepted | rejected |
| M2: `.data` at address 0, over the PE headers, flags cleared | accepted | rejected |
| M3: `SizeOfImage` set to 0 | accepted | rejected |
| M4: `.text` with `VirtualSize` 0 but raw data kept, `.data` placed 0x100 into it | accepted | rejected |
| M5: entry point outside the image (`0x7FFF0000`) | accepted | accepted |
| M6: `Subsystem` 0 | accepted | accepted |
| M7: 4 KiB of unreferenced bytes before the signature | accepted | accepted |

```text
M1_overlap_no_CNT_flags stock=0 patched=1
    patched: Section 1 (name .data) overlaps the previous section .text: 0x1000 in [0x1000, 0x17000) | pecheck: bad PE file
M2_VA_zero_overlaps_headers stock=0 patched=1
    patched: Section 1 (name .data) VMA 0x0 overlaps PE headers (end 0x1000) | pecheck: bad PE file
M3_SizeOfImage_zero stock=0 patched=1
    patched: Invalid SizeOfImage 0x0 (headers 0x1000, alignment 0x1000) | pecheck: bad PE file
M4_VirtualSize_zero_raw_overlap stock=0 patched=1
    patched: Section 1 (name .data) overlaps the previous section .text: 0x1100 in [0x1000, 0x17000) | pecheck: bad PE file
M5_OOB_AddressOfEntryPoint stock=0 patched=0
M6_Subsystem_zero stock=0 patched=0
M7_4KB_gap_before_signature stock=0 patched=0
```

The verifier built the tool again and wrote its own mutator for M1 and M3 (`scripts/pe_mutate.py`, `logs/pecheck-reverify.log`). A third run for this page repeats both with a control file that has no PE signature and must be rejected (`scripts/pecheck-rerun.sh`). The `--strict` lines of `logs/pecheck-rerun.log`:

```text
pecheck --strict base.efi rc=0 output-lines=0 sanitizer-reports=0
pecheck --strict control-no-pe-signature.efi rc=1 output-lines=2 sanitizer-reports=0
pecheck --strict m-overlap.efi rc=0 output-lines=0 sanitizer-reports=0
pecheck --strict m-sizeofimage0.efi rc=0 output-lines=0 sanitizer-reports=0
```

## Cause

The overlap and alignment checks cover only sections with one of the three content flags set. They compute the section end from `VirtualSize` ([winpe.c, lines 848 to 875](https://github.com/QubesOS/qubes-pecheck/blob/fce643c018821a202e896376f559719cbde5c1d5/winpe.c#L848-L875)). A section with `VirtualSize` 0 ends where it starts, although a loader that copies `SizeOfRawData` bytes would still write its data. `SizeOfImage` isn't compared with anything.

## No change for shipped binaries

Stock and prototype give the same answers on five EFI binaries that Qubes OS ships. They are the GRUB binary on the ISO, the one in `grub2-efi-x64` 2.06-8, the Xen 4.19.5 image, and `fwupdx64.efi` unsigned and signed. Default mode accepts all five. `--strict` rejects only the Xen image, and `--require-relocs` rejects all five. These are lines 1076 to 1091 of `logs/pecheck-verify.log`.

The three unified images built for this audit behave like the Xen image: accepted by default, rejected by `--strict` with `Section 3 (name .init) is code but has write permissions`. That is a property of the Xen image, not a fault in `pecheck`.

## Setup

| Item | Value |
|---|---|
| Tool | `QubesOS/qubes-pecheck` at `fce643c`, the head of its default branch `for-review` (`logs/pecheck-callers.log`) |
| Build | `-O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined`; the project's `test-winpe` passes for the stock and the patched build |
| Host | Ubuntu 24.04, gcc 13; no Qubes system needed |

The long first part of `logs/pecheck-verify.log` is the output of `test-winpe`, the project's own negative tests. Lab host names and directories are replaced in the logs.

## Reproduce

```sh
git clone https://github.com/QubesOS/qubes-pecheck
git -C qubes-pecheck checkout fce643c
bash scripts/pecheck-rerun.sh qubes-pecheck BOOTX64.EFI
```

`BOOTX64.EFI` is `EFI/BOOT/BOOTX64.EFI` from the R4.3.2 ISO (sha256 `929a9b9641003b54411b29ffccd8d343acff7e8e52d6065a2afc4cd0b7616bc3`). The script builds the tool with the address and undefined-behavior sanitizers, runs the project's tests, makes the two mutations and the control, and prints the lines above. The script that made all seven mutations for the first run was not kept, so M2 and M4 to M7 can be repeated only from their descriptions.

## Not tested

- Whether any firmware loads the mutated files, and what it does with them.
- The prototype patch beyond this run. It adds the header-overlap, `SizeOfImage` and raw-size checks behind the prototype column and leaves M5 to M7 alone. It was written to test the finding and was not reviewed or sent anywhere.

## Files

| File | Content |
|---|---|
| `logs/pecheck-verify.log` | stock and prototype builds, `test-winpe`, shipped binaries, the seven mutations |
| `logs/pecheck-reverify.log`, `scripts/pe_mutate.py` | the verifier's build, mutator and two runs |
| `logs/pecheck-rerun.log`, `scripts/pecheck-rerun.sh` | the third run, with the control file |
| `logs/pecheck-uki-*.txt`, `logs/pecheck-strict-uki-*.txt` | `pecheck` output for the three unified images |
| `logs/pecheck-callers.log`, `scripts/pecheck-callers.sh` | the search for callers on the default branch of 204 repositories |
| `patches/qubes-pecheck-vma-sizeofimage.patch` | the prototype change |

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Claude Fable 5.2, prototype patch by Claude Opus 5.5, third run and caller search by Claude Fable 5.2, source check by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.
