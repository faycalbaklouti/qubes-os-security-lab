# XV-042 summary

I reviewed the 13 leads that the Gemini 4 Neon reviewer lanes noted: XF43-0095 (6), XF43-0098 (1), XF44-0316 (1), XF44-0318 (1) and XF44-0321 (4). XF43-0096, XF43-0097, XF44-0317, XF44-0319 and XF44-0320 noted none. Every lead is a real defect in the code. None can be reached with a value that an HVM or PVH qube, a stub domain or a driver domain chooses. They need dom0, firmware data that dom0 uploads, the bootloader or the dom0 kernel image, so none is needs-lab.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| duplicate | 7 | X43-0095-01, -03, -04, -05, -06 and X43-0098-01 (r43 copies of r44 leads from earlier lanes); X44-0321-02 (a pending xen-devel patch) |
| code-note | 6 | X43-0095-02, X44-0316-01, X44-0318-01, X44-0321-01, X44-0321-03, X44-0321-04 |
| needs-lab | 0 | |
| confirmed-source | 0 | |
| refuted | 0 | |

For each of the 7 duplicates my own reading is code-note, so all 13 leads are code-notes. For whoever acts on them:
- X43-0095-02 is the 32-bit `count * count` in the r43 P-state statistics allocation. Upstream fixed it with 09c316130b, which is in 4.21 and later, and r44 has the fix. Only 4.19 (r43) still has the bug.
- X44-0321-02 is the unchecked bzImage payload offset and length. Stefano Stabellini's xen-devel patch for it (Oct 2026, v2) has not landed in dev-qubes `119f9b8f47`. X44-0321-03 matters for that patch: the length `bzimage_parse()` receives includes the relocation headroom.
- X44-0321-04 and the later X44-0352-02 are the same missing output limit, seen from the two ends of the decompression call.

## Variants

There is one new location, V-042-01. `mbi2_reloc()` (xen/arch/x86/boot/reloc.c:258) takes the Multiboot2 memory-map tag size without checking that it covers the 16-byte tag header. A short tag wraps the copy size, and the copy loop then writes over memory at boot. It is a code-note: boot-only, on bootloader data, and unchanged in r43 and dev-qubes. VARIANTS.md lists every other hit I checked.

## Sample of clean rows

Only XF44-0317 has a row marked clean (`place_ret`). The other nine lanes marked every function that isn't a lead as `unreachable`, plus 15 `not-built` rows. I drew the clean row with `awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 042)`. As XV-036 did, I filled each lane up to three with substitute rows drawn the same way from its `unreachable` rows (`spotcheck-sample.txt`). XF44-0321 has only one such row. That gives 28 rows: 1 clean and 27 substitutes.

I agree with 27 of the 28 verdicts, and none misses a guest-supplied value. `place_ret`'s G class is right, since emulated guest instructions decide where the RET goes, and its stub bounds hold. XF44-0319's `mbi2_reloc` row is right that only the bootloader reaches the function. But under the D0 brief it should have been a code-note lead (V-042-01), so it is in REDO.tsv.

## Ledgers

All ten ledgers pass `ledger_check.py` (`ledger-check.txt`). All ten `LEDGER.times` files stamp every row at one to three times, within at most 312 s, late in sessions of 8 to 18 minutes. Session start is `started.at` in the lane dir on aws2, and the end is the STATUS mtime on aws. Their brief says to write rows as they go, so all ten are in REDO.tsv as `ledger written in one go`. The leads and the sampled rows checked out, so apart from the `mbi2_reloc` row the redo fixes the record, not a wrong verdict.

## Model record

| Step | Model |
|---|---|
| lead verification, duplicate search, variant search, clean-row sample, ledger audit, these notes | Claude Opus 5.5 (`anthropic/claude-opus-5-5`; PI_MODEL `claude-opus-5-5`): all 70 assistant messages of this lane's transcript at the last count; no refusal fallback answered |

The writer gate found Fable unavailable at start (`family.note`), so this lane ran on Opus 5.5. The ten reviewer lanes ran on `ai-gateway/gemini/gemini-4-neon`, per their SUMMARY.md files and the model fields of their transcripts (85 to 190 Gemini entries each, and one `anthropic/claude-opus-5-5` field each), so this check comes from another model family.

## Notes

- skills loaded: qubes-code-quality repository guide `references/repos/xen.md` 2026-12-21T07:41Z. The SKILL.md files of qubes-code-quality, qubes-description-quality and clear-human-communication were not needed. This lane writes no patch, commit message, submitted text, tracker note or proof README, so nothing went through style-check or the council, and no queue item was written.
- Hosts: aws2 `qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636 (source reading, xenidx.py, ledger checks). Lab host `aws`, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88 (read only: lane dirs, the dev-qubes clone, the tracker). No tests, VMs or builds were run, and no reviewer file was changed.
- The dev-qubes clone on aws (`/srv/qubes-lab/repos/xen`) has an untracked file named `ref ===`. It was there before this lane's first command, so another session left it; I didn't touch it.
- Files: VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, ledger-check.txt, spotcheck-sample.txt, variant-search/ (the 39 xenidx outputs and QUERIES.txt), this SUMMARY.md and STATUS.
