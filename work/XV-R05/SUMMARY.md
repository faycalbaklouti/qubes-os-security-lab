# XV-R05 summary

This lane did the second review, by another model family, of the five leads that lane XF44-0319-R wrote for chunk X44-0319 (r44, class BOOT: xen/arch/x86/boot/reloc.c and trampoline.S, 14 functions). It also ran the variant search, spot-checked the lane's rows and re-ran its ledger gate. The first pass on this chunk, XF44-0319, had no leads. XV-042 then sent its `mbi2_reloc` row back with V-042-01, and that redo is XF44-0319-R.

skills loaded: qubes-code-quality (with references/repos/xen.md), clear-human-communication 2026-12-21T08:52Z

## Verdicts

| Verdict | Leads | Count |
|---|---|---:|
| duplicate | X44-0319R-01 (V-042-01, R/XV-042/VARIANTS.md:9) | 1 |
| code-note | X44-0319R-02, -03, -04, -05 | 4 |
| refuted | none | 0 |
| needs-lab | none | 0 |
| confirmed-source | none | 0 |

The variant search (VARIANTS.md) found two new locations, both code-notes. V-R05-01 is the BIOS Multiboot2 tag walk at head.S:468, where a tag of size 0 hangs the boot before `reloc()` runs. V-R05-02 is `efi_multiboot2_prelude()` at mbi2.c:39, which reads the EFI pointers and the command line string past short tags.

None of these is needs-lab because no domain can reach them. `reloc()` runs once, at head.S:517, before `__start_xen()` and before any domain exists. Its only input is the Multiboot structure the bootloader built, and the bootloader is part of the trusted boot chain under Qubes defaults. Kexec is off in the Qubes config (xen/.config:80). The leads are real defects in that code: missing size checks on the bootloader's tags, an uncapped module count and an allocator with no lower limit. Their effect is a hang, memory corruption or wrong boot data, only with a broken bootloader. One caveat is recorded in VERIFY.md and not checked: with the optional Anti Evil Maid setup (tboot and Intel TXT), GRUB runs before the measured launch.

## Corrections to the reviewer's text

- `efi_multiboot2_prelude()` does not block the tag-walk gaps on EFI boots. It stops its own walk at a bad tag but never rejects the structure (mbi2.c:25-30), and `reloc()` then walks the same tags.
- `framebuffer_type` sits at offset 29 of the framebuffer tag, not 25 (multiboot2.h:183-195).
- The reloc heap is about 53.6 KiB in the r44 build, and about 49.6 KiB on BIOS boots, because video.S uses 4 KiB of scratch after `trampoline_end` (video.S:18-21). The figures come from the build's 6,512-byte trampoline image in xen-syms.map. trampoline.h:63 calls that scratch 1 KiB.
- The signed loop index in `mbi_reloc()` has no effect of its own.
- The `zero_mem` row says `sizeof(*mbi_out)` is 88; `multiboot_info_t` is 72 bytes.
- V-042-01's reach note ("only legacy BIOS Multiboot2 boot") misses the EFI Multiboot2 path, which also calls `reloc()` (head.S:292, 517).

## Spot check and ledger

XF44-0319-R has no row with the verdict clean: 3 rows are leads and 11 are unreachable or not-built. So both draws use those 11 rows without a lead, with `shuf --random-source=<(yes R05)`, as XV-042 did for XF44-0319 (spotcheck-sample.txt). My verdict agrees with the reviewer's on all 6 sampled rows. One supporting fact in a row is wrong (the 88-byte size in `zero_mem`), with no change to its verdict and no missed guest-supplied value.

`ledger_check.py X44-0319` prints `OK X44-0319 rows=14` (ledger-check.txt). LEDGER.times stamps all 14 rows at two times 41 s apart, 12.8 minutes into a 16.4-minute session: one stamp per source file, so the ledger was written in one go. I sampled three more rows for that (6 in all), and all of them agree. REDO.tsv therefore has only its header.

## Newer code and earlier reports

reloc.c is byte-identical in r44, dev-qubes `119f9b8f47` and upstream staging as fetched on 21 Dec. In trampoline.S, upstream staging `d0a66e4024f5` (9 Dec) only replaces a CR0 literal with `XEN_CR0`, and no lead is involved. No XSA touches reloc.c, and r43 has the same code. X44-0319R-01 is V-042-01. Two other records mention parts of these leads in passing: V-042-01's notes (the 0-size hang and the missing lower bound) and R/XF44-0339/FINDINGS.md:47 (the uncapped module count). The tracker has nothing else on this code, and docs/submissions.md lists no submission for it.

## What this lane did not do

- Nothing was queued, and there is no proof folder or text meant for posting. These are boot-only code-notes that only a trusted bootloader can trigger. The style check is for posted texts, so it did not run; there are no WARNs to answer.
- No tests or test code, no lab and no VMs, as the brief says.
- Network use: 2 anonymous GitHub API calls (commit lists of reloc.c and trampoline.S on xen-project/xen staging) and raw file downloads from raw.githubusercontent.com. xenbits gitweb showed a bot check.

## Model record

| Step | Model |
|---|---|
| Reading the leads, the code, the callers and the build output; the five verdicts; the variant search; the spot check; the ledger check; every file in this lane dir | anthropic/claude-opus-5-5, every assistant message (159 model records in /srv/lanes/XV-R05/out.jsonl, no other model, no refusal fallback) |

The reviewed lane, XF44-0319-R, ran on ai-gateway/gemini/gemini-4-neon: 135 model records in /srv/lanes/XF44-0319-R/out.jsonl. Its one claude-opus-5-5 record is a memory reflection run that started at 08:46:05Z, after that lane's STATUS. So this second review comes from another model family.

## Files

VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, spotcheck-sample.txt, ledger-check.txt, variant-search/ (the 15 xenidx outputs and QUERIES.txt), STATUS.
