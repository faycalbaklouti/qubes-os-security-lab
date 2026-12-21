# XV-049 summary

I reviewed the 13 leads that the Gemini 4 Neon reviewer lanes noted: XF43-0110 (1), XF43-0112 (3), XF43-0114 (1), XF43-0115 (5), XF43-0116 (2) and XF43-0117 (1). XF43-0107, XF43-0108, XF43-0109 and XF43-0111 noted none. Every lead is a real defect in the code. The three in `xen/arch/x86/spec_ctrl.c` leave a CPU-bug mitigation off while ordinary qubes run, which crosses the guest-to-Xen boundary, so they need a lab test. The other ten are boot-only, or need dom0 to start S3.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| needs-lab | 3 | X43-0112-01, X43-0112-02, X43-0112-03 |
| code-note | 8 | X43-0110-01, X43-0114-01, X43-0115-01, X43-0115-02, X43-0115-03, X43-0115-05, X43-0116-01, X43-0117-01 |
| duplicate | 2 | X43-0115-04 (upstream fix df75f77092, in r44 and dev-qubes, not r43); X43-0116-02 (the same write as X43-0115-03) |
| confirmed-source | 0 | |
| refuted | 0 | |

My own reading of both duplicates is code-note. For whoever acts on them:
- X43-0112-01: on Alder Lake and later Intel CPUs, CPU 0 runs Xen without BHI_DIS_S and without the branch-history clearing sequence. Its cached MSR_SPEC_CTRL value is taken at spec_ctrl.c:2280, before `bhi_calculations()` adds the bit at 2546, and nothing refreshes it. APs are fine.
- X43-0112-02: on TAA-affected parts with TSX_CTRL, MDS_NO and FB_CLEAR (Cascade Lake class) and Hyper-Threading present, Qubes' built-in `spec-ctrl=unpriv-mmio` together with `smt=off` makes Xen keep TSX on. Ordinary qubes then get no VERW. The TAA default reads SC_VERW_IDLE as "guests get VERW", but since XSA-404 (8c24b70fed) that flag is also set for the IOMMU-only VERW.
- X43-0112-03: `cpu_has_gds()` lacks the client Skylake models 0x4e and 0x5e, which Linux added in c9f4c45c8ec3 (2023). On those hosts Xen neither disables AVX nor withholds GDS_NO.
- All three are the same in r43, r44, dev-qubes `119f9b8f47` and Xen staging as fetched on 21 Dec 2026. None is in the tracker, the judge queue or an earlier XV lane; their r44 copies X44-0343-01 to -03 are only finder records so far. If a lab confirms them, they are candidates for security reports. The grounds: an ordinary qube running on the affected CPU, Xen-to-guest information through a speculative side channel, and a mitigation Xen says it applies left off.
- If the lab confirms them, three tracker pages state the opposite and need correcting: `advisories/WORKAROUNDS.md` 15.2 (line 1519), `docs/audits/xen-cpu-mitigations-review-2026-12-16.md` (lines 16, 60, 105) and `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md` (lines 144, 146). The tracker is read-only for this lane, so I left them as they are.
- X43-0110-01 is the most practical code-note. On AMD and Hygon hosts (and on Intel with `mce=0`), an AP that fails to restart during S3 resume crashes Xen or corrupts its RCU list instead of staying offline. Only dom0 can start S3. Non-security, so it belongs in a tracker note, not a queue item.
- X43-0115-04 is already fixed upstream (df75f77092, "EFI: avoid OOB config file reads", in 4.22.0-rc1 and later); only r43 has it.
- The EFI leads need direct xen.efi boot, while Qubes 4.3 boots through GRUB2 multiboot2. X43-0115-05 is also hit through the xen.efi `noexitboot` option whenever CONFIG_EFI_SET_VIRTUAL_ADDRESS_MAP=y (the Qubes config). SetVirtualAddressMap() is then called before ExitBootServices() and fails, and its error branch calls `printk()` on the firmware stack.

## Variants

None. 36 index runs (one `similar` and two `query` per distinct lead) found no new location; VARIANTS.md says per lead why each top hit isn't one. The nearest pattern match, the bzImage 32-bit sum and short-image read, is XV-042's X44-0321-01 and -02.

## Sample of clean rows

Only XF43-0107 has rows marked clean (4). I drew them with `awk -F'\t' '$7=="clean"' LEDGER.tsv | cut -f1 | shuf -n 3 --random-source=<(yes 049)`. Its ledger was written in one go, so I also ran `shuf -n 6` with the same source, which returns the same three rows first and then the fourth.

The other nine lanes marked every function that isn't a lead `unreachable`, plus one `not-built` row. As XV-036 and XV-042 did, I drew substitute rows from those with the same command, up to 6 per lane because every ledger was written in one go: 37 rows. XF43-0114 has only its lead row, so it has no sample.

I agree with all 41 verdicts (SPOTCHECK.tsv), and none misses a guest-supplied value. Two notes from the sample:
- XF43-0116's FINDINGS note about `copy_mapping()` is right: it steps 1 GiB from an unaligned start and can miss the last L3 slot of a region that crosses a 1 GiB line. Under the Qubes SetVirtualAddressMap build, the loop that would pass such a start skips every runtime descriptor, and the function runs only at boot.
- `print_details()` prints `VERW` under `Other:` when only `opt_verw_mmio` is set, so the X43-0112-02 lab check has to read the per-VM lines instead.

## Ledgers

All ten ledgers pass `ledger_check.py` (ledger-check.txt). All ten `LEDGER.times` files stamp every row at one time (XF43-0115 at two times 31 s apart). The stamps fall 3.4 to 18.1 minutes into sessions of 4.6 to 19.6 minutes; the session start is `started.at` in the lane dir on aws2 and the end is the STATUS mtime on aws. So each ledger was written in one go; for XF43-0108 and XF43-0114, with one row each, that tells nothing. I sampled the extra rows and marked them `ledger written in one go`. No sampled row is wrong, so REDO.tsv has only its header.

## Model record

| Step | Model |
|---|---|
| lead verification, reach and upstream checks, duplicate search, variant search, clean-row and substitute sample, ledger audit, these notes | Claude Opus 5.5 (`anthropic/claude-opus-5-5`; PI_MODEL `claude-opus-5-5`): all 60 assistant messages of this lane's transcript at 09:24 UTC; no refusal fallback answered |

The writer gate found Fable unavailable at start (`family.note`), so this lane ran on Opus 5.5. The ten reviewer lanes ran on `gemini/gemini-4-neon`: their `out.jsonl` files on aws2 hold 65 to 150 Gemini entries each. Each also has one `anthropic/claude-opus-5-5` entry, which is a memory-reflection launch record (`senpi-memory.reflection-launched`), not review work. So this second review comes from another model family.

No skills were loaded. This lane wrote no patch, code or text for submission, only internal review notes, and it queued nothing: no proof-for-publish folder and no judge-queue item. The three needs-lab leads go to a lab lane first, and the code-notes are non-security.

## Files

VERIFY.md (verdict lines first), VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, ledger-check.txt, xenidx/ (36 hit lists and runs.log), STATUS.
