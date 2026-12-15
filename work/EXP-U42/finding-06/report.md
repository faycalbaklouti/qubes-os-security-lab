# EXP-U42 finding 06: qubes-pecheck `--strict` accepts overlapping and out-of-image section layouts

Internal lane report (ai-gateway/gemini/gemini-4-neon, refusal fallback). Public text and any patch go through the Fable/Opus writer lane.

Verdict: CONFIRMED (ASan/UBSan harness). Kind/priority proposal: `bug:low` (hardening of a validation tool; no exploitation shown). Route: tracker note, combined with the earlier pecheck hardening already in the tracker (ledger e4, `/srv/qubes-lab/patches/qubes-pecheck.patch`), which this does not repeat.

## Scope

`QubesOS/qubes-pecheck` `fce643c` (`for-review`). Built with `-O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined`; the project's own `test-winpe` passes (rc 0) for stock and patched builds. Log: `poc/pecheck-verify.log` (host aws2, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`).

Note: `rpc/qubesbuilder.PESign` (qubes-builderv2 `12fc331`) does not call pecheck, so these gaps are in the tool itself, not in a signing path that uses it today.

## Mutations of the ISO's `EFI/BOOT/BOOTX64.EFI` (4 sections: .text, .data, mods, .reloc) and of `fwupdx64.efi.signed`

| # | Mutation | stock `--strict` | prototype `--strict` |
|---|---|---|---|
| M1 | `.data` moved onto `.text` (same VirtualAddress) with its CNT_* bits cleared | accepted (rc 0) | rejected: `Section 1 (name .data) overlaps the previous section .text: 0x1000 in [0x1000, 0x17000)` |
| M2 | `.data` VirtualAddress 0 (over the PE headers), CNT_* cleared | accepted | rejected: `VMA 0x0 overlaps PE headers (end 0x1000)` |
| M3 | SizeOfImage 0 | accepted | rejected: `Invalid SizeOfImage 0x0` |
| M4 | `.text` VirtualSize 0 with raw data kept, `.data` placed 0x100 into it | accepted | rejected: `overlaps the previous section .text: 0x1100 in [0x1000, 0x17000)` |
| M5 | AddressOfEntryPoint 0x7FFF0000 | accepted | accepted |
| M6 | Subsystem 0 | accepted | accepted |
| M7 | 4 KiB of unreferenced bytes inserted before the signature (security directory moved) | accepted | accepted (logged only with `--verbose`) |

The overlap and alignment checks only run for sections with CNT_* bits set, and the end of a section is computed from VirtualSize, while EDK2's loader copies SizeOfRawData even when VirtualSize is 0.

## Shipped binaries (no regression)

Stock and prototype give identical results on `iso-BOOTX64.EFI`, `grubx64.efi` (grub2-efi-x64-2.06-8), `xen-4.19.5.efi`, `fwupdx64.efi`, `fwupdx64.efi.signed`, and on the three R4.3.2 UKIs built in wave 6 (`uki-empty-unsigned`, `uki-empty-signed`, `uki-full-signed`): default mode accepts all; `--strict` rejects the Xen-based ones because `.init` is writable code (`Section 3 (name .init) is code but has write permissions`); `--require-relocs` rejects all five shipped binaries because `.reloc` is discardable.

Prototype patch (Opus 5.5, earlier run; must be rewritten by Fable before any submission): `patch/qubes-pecheck-vma-sizeofimage.patch`. It does not address M5 to M7.
