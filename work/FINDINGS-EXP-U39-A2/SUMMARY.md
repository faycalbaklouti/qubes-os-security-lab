# FINDINGS-EXP-U39-A2: audit EXP-U39 written up for the tracker

`docs.patch` publishes all eleven findings of EXP-U39 (Xen MSI, MSI-X and IOMMU teardown) in the tracker: one audit notes page, one new advisory (87, for finding 02), seven proof READMEs and 81 scrubbed logs and scripts. It only adds files (90 files, nothing modified) and applies to tracker `c1af63493d09952bebccdf80dd88448bdf73945d` (BASE.txt). None of the 90 paths exists at tracker HEAD `b900258b5` (16 Dec 13:27 UTC), and no advisory numbered 87 or higher exists there or in another lane's docs.patch.

This lane continues FINDINGS-EXP-U39, which was stranded on lanes4 and had written no page, no docs.patch and no council round. Nothing was queued: these are tracker pages, and FINDINGS-EXP-U39 has no item in JUDGE-QUEUE items, claimed, done or held.

## Findings: page, verdict, sources

R is `/srv/qubes-lab/runs/completion-20261212` on the lab host. FW is `/srv/lanes/EXP-U39-XEN-FABLE/work` on aws2.

| # | Finding | Verdict on the page | Page in docs.patch | Sources |
|---|---|---|---|---|
| 01 | VT-d `alloc_remap_entry()` returns the end of the free block; a two-vector MSI overwrites another device's remapping entry | Qubes OS `bug:low` (needs a compromised stub domain; lost interrupts by the VT-d rules, not measured); Xen: ordinary bug. Reproduced on the shipped hypervisor | new `proofs/xenproject__xen__vtd-multi-msi-irte-overwrite/` | R/EXP-U39/finding-01 and proof-for-publish; R/EXP-U39-ver/SUMMARY.md; R/EXP-U39-XEN-FABLE/CLASSIFY.md; FW/lablogs/run01-*.log |
| 02 | MSI enable while MSI-X vectors are mapped breaks Xen's MSI-X count | Xen `sec:low`, Qubes OS `bug:low`: the next guest gets no MSI-X (shipped hypervisor). The lost write protection reaches no other qube (verifier) | new advisory `advisories/02-outside-threat-model-worth-fixing/87-LOW-xen-msi-enable-leaves-next-qube-without-msix.md`; new subfolder `proofs/xenproject__xen__msi-enable-breaks-msix-for-next-owner/write-protection-runs/` | R/EXP-U39/finding-02 and proof-for-publish; R/EXP-U39-ver; R/EXP-U39-XEN-FABLE/SUMMARY.md, CLASSIFY.md, NOTES.md; the existing tracker proof folder of 02 |
| 03 | MULTI_MSI with an explicit pirq and a count of 0 crashes the host | Qubes OS `bug:low`; Xen: ordinary bug. Reproduced on the shipped hypervisor | new `proofs/xenproject__xen__multi-msi-explicit-pirq-crash/` | R/EXP-U39/finding-03; R/EXP-U39-ver; FW/lablogs/dm03-*.log |
| 04 | `PT_IRQ_TYPE_MSI` bind on a GSI pirq | Qubes OS `bug:low`; crash on source builds only, `-EBUSY` on the shipped hypervisor in 3 tries | new `proofs/xenproject__xen__pt-irq-msi-type-checks/` | R/EXP-U39/finding-04; R/EXP-U39-ver; FW/lablogs/dm04*.log |
| 05 | `msixtbl_pt_register()` on a device without MSI-X | Qubes OS `bug:low`; Xen: ordinary bug. Reproduced on the shipped hypervisor; its refcount side issue not shown | same folder as 04 | R/EXP-U39/finding-05; R/EXP-U39-ver; FW/lablogs/dm05-*.log |
| 06 | Basic quarantine zeroes MFN 0 on the second deassign of an RMRR device | `bug:low`, no attacker; source builds with emulated VT-d; AMD by source (the AMD run couldn't set up the IVMD) | new `proofs/xenproject__xen__quarantine-mfn0-wipe/` | R/EXP-U39/finding-06 and proof-for-publish; R/EXP-U39-ver |
| 07 | `host_maskall` left set after early MSI-X errors | `bug:low`; source builds, VT-d and AMD under TCG | new `proofs/xenproject__xen__msix-host-maskall-leak/` | R/EXP-U39/finding-07 and proof-for-publish; R/EXP-U39-ver |
| 08 | MSI descriptors freed without RCU while the MSI-X table handlers walk the list | Xen `sec:mid`, Qubes OS `bug:mid`, from the existing advisory 85. First pass: no crash on stock source builds | new subfolder `proofs/xenproject__xen__msix-desc-free-race/first-stress-runs/`; the notes page links advisory 85 | R/EXP-U39/finding-08 and proof-for-publish; R/EXP-U39-ver; tracker advisory 85 and docs/audits/exp-u55-2026-12-15.md |
| 09 | Stale MSI-X table entry after deassign | Xen `sec:low`, Qubes OS not reachable, from the existing advisory 86. The first live attempt never created the second guest | the notes page links advisory 86; the first-attempt log is part of the 07 folder, explained there | R/EXP-U39-ver/SUMMARY.md; tracker advisory 86 |
| 10 | `pci_clean_dpci_irq()` clears the flags before `-ERESTART`; `free_hvm_irq_dpci()` leaks girq entries | `bug:low`, source only | notes page, section "Source-only bugs" | R/EXP-U39/findings.json, covered-clean.md; R/EXP-U39-ver |
| 11 | PBA end computed in longs | `bug:low`, source only | notes page, section "Source-only bugs" | same |

The audit notes page is `docs/audits/exp-u39-2026-12-14.md`: results table, what was audited, how, corrections to the first pass, source-only bugs, Xen's rule for stub domain bugs, the clean list (attributed to the first pass's source review, spot-checked on Xen `staging` 217b999d4264), earlier work and duplicates.

## Decisions

- The verifier's verdicts win over the first pass's labels, and the pages say so: no `sec` label of the first pass survives. Findings 02, 08 and 09 are security issues only under Xen's own rules, from later runs by other lanes. 08 and 09 already had advisories 85 and 86, so only 02 got a new advisory (87), in the same form.
- Existing proof folders were reused for 02 and 08 (new subfolders), as the brief asks.
- The follow-up lane's unpublished shipped-hypervisor logs for 01, 03, 04 and 05 are now in `shipped-hypervisor/` subfolders, because the pages rest on them (04 doesn't reproduce there).
- The first pass's prototype patches (mixed-model, mostly Gemini) are not published. The READMEs describe each change in words, as the follow-up lane did with its test changes. They stay in R/EXP-U39/finding-NN/patch/.
- The first-pass log with the misleading "cross-domain MSI-X masking" heading (09) stays byte for byte in the 07 folder, because its part 3 is 07's release evidence. The 07 README and the notes page explain the heading.
- Advisory number 87 was the next free number in folder 02. If another number 87 lands before this patch, rename the file and update the two links to it (notes page, write-protection README).
- Index pages (README.md, advisories/README.md, the folder README) are not edited, as the brief says.

## Scrubbing

`build_proofs.py` (in this lane dir) copied the 81 files with fixed replacements: lab paths to `<lab>` or `lab`, the test program's `u39_*` and `u39/*` names to `probe_*` and `probe/*`, `u39xf` to `lab`, `u39-next` to `next-owner`, `U39/src/` to `lab/src/`, and the check script name to `maskall_leak.py`. It then checked every line for lab host names, lane IDs, `/srv/`, `/home/user`, instance IDs and IP addresses other than QEMU's 10.0.2.2 and 127.0.0.1: 0 hits. Each README says which names in its logs were replaced.

## Checks

- `render_md.py --check`: 0 errors and 0 warnings on all nine pages. The notes page and advisory 87 were also rendered and looked at, desktop and phone. On phone the 5-column results table of the notes page scrolls sideways, as wide tables do on GitHub.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures on all nine pages (output in `checks-final.txt`). Warnings left: S6 on the `Models used:` line of every page, which the disclosure rule keeps in one piece, and W11 on one sentence of the 01 README that lists the four source IDs a reader matches against its table (the council's last wording). The first run had 6 FAILs (KSM outside a timing claim), fixed by stating KSM as a timing caveat.

## Council

Item `FINDINGS-EXP-U39-A2`, kind prose, on `docs-prose.patch` (the nine pages; the copied logs and scripts are verbatim and not prose). Files: `COUNCIL/FINDINGS-EXP-U39-A2/round-1` to `round-3` on the lab host, each with SUMMARY.md and RESPONSES.md.

| Round | Critic | Cuts | Reader points | Result |
|---|---|---|---|---|
| 1 | GPT 6.3 Astra (cut pass and reader) | 26 | 0 | clean |
| 2 | GPT 6.3 Astra | 24 | 0 | clean |
| 3 | GPT 6.3 Astra | 19 | 0 | clean |

The pages carry the round-3 cut text with three fact restorations (the tested device, the AMD quarantine attempt that wasn't set up, the untested normal-use scenario of 06), each recorded in round-3/RESPONSES.md. After round 3 only the `Models used:` lines changed, to add "review of this text by GPT 6.3 Astra". The reader questions of rounds 1 and 2 led to four clarity fixes (scope of "all eleven", the one observed recovery, the `-EBUSY` restart versus the next-qube effect, the two XSA checks) and two evidence-tier fixes.

## Models, by step

From the transcripts:

| Step | Models |
|---|---|
| Finding, source reading, runs on source builds, test programs (EXP-U39) | Gemini 4 Neon (498 turns), Gemini 4 Carbon (112), Claude Opus 5.5 (66), Claude Fable 5.2 (15); that lane's own record also names Kimi K3.1 |
| Verification (EXP-U39-ver) | Claude Opus 5.5 (the verdicts, as refusal fallback after Claude Fable 5.2 declined), Claude Fable 5.2 (state checks); GPT 6.3 Astra ran 20 turns without a verdict |
| Runs on the shipped hypervisor, stub domain test program, classification under Xen's rules (EXP-U39-XEN-FABLE) | Claude Opus 5.5 (521 turns), Claude Fable 5.2 (24) |
| Stranded lane FINDINGS-EXP-U39 | Claude Opus 5.5 (setup and source collection), GPT 6.3 Astra (internal status); no page |
| This lane: all nine pages, the scrub script, the checks, the council responses, this summary | Claude Opus 5.5 (123 transcript events), the refusal fallback after Claude Fable 5.1 declined at the start of this turn. Claude Fable 5.1 (17 events) only wrote the task list and read the lane state before it declined |
| Review of the text | GPT 6.3 Astra (council rounds 1 to 3) |

No Gemini model wrote any page or text of this lane.

## Files in this lane dir

- `docs.patch`: the deliverable, sha256 `23caddcf814d63c6f0a8c0efa8f9246e3cb3d7c571ea558dd5e37a8ef057c7ff`, 90 new files, 7,380 lines.
- `FILES.txt`: the 90 paths. `BASE.txt`: the tracker commit it applies to.
- `notes.md`, `build_proofs.py`, `checks-final.txt`, `notes-from-FINDINGS-EXP-U39.md`.
- `STATUS`: written last.
