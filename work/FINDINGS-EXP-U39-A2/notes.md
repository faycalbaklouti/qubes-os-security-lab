# FINDINGS-EXP-U39-A2 lane notes

Continues FINDINGS-EXP-U39 (stranded on lanes4 since about 19:59Z on 15 Dec). That lane wrote no page, no docs.patch and no council round; only its BASE.txt and notes.md existed (copied here as notes-from-FINDINGS-EXP-U39.md).

skills loaded: qubes-description-quality qubes-code-quality clear-human-communication qubes-submission-council 2026-12-16T13:07:21Z
writer model: anthropic/claude-opus-5-5 (refusal fallback after anthropic/claude-fable-5-1 declined this turn; family.note: writer gate moved Fable 5.2 to Fable 5.1)
tracker base: c1af63493d09952bebccdf80dd88448bdf73945d

## Sources read
- R/EXP-U39/SUMMARY.md (finder), R/EXP-U39-ver/SUMMARY.md and tracker-notes.md (verifier, 14 Dec)
- Later work on the same bugs: R/EXP-U39-XEN-FABLE/SUMMARY.md, CLASSIFY.md, NOTES.md (15 Dec); tracker advisories 85 and 86, docs/audits/exp-u55-2026-12-15.md and the three proof folders already published
- JUDGE-QUEUE: EXP-U39-XEN-FABLE-mail-02 and -mail-08 held (user paused new submissions, 15 Dec ~23:5xZ); mail-09 only in R/EXP-U39-XEN-FABLE/queue-pending/. Nothing of FINDINGS-EXP-U39 in items/, held/ or done/.

## Pages written (Claude Opus 5.5)
- docs/audits/exp-u39-2026-12-14.md (all eleven findings, corrections, source-only bugs, clean list)
- advisories/02-outside-threat-model-worth-fixing/87-LOW-xen-msi-enable-leaves-next-qube-without-msix.md (finding 02; Xen sec:low, Qubes OS bug:low; same form as advisories 85 and 86)
- proof READMEs: new folders vtd-multi-msi-irte-overwrite (01), multi-msi-explicit-pirq-crash (03), pt-irq-msi-type-checks (04, 05), quarantine-mfn0-wipe (06), msix-host-maskall-leak (07); new subfolders msi-enable-breaks-msix-for-next-owner/write-protection-runs (02) and msix-desc-free-race/first-stress-runs (08)
- 81 logs and scripts copied by src/build_proofs.py with fixed replacements; forbidden-pattern check 0 hits (lab hosts, lane IDs, /srv/, /home/user, instance IDs, IPs other than 10.0.2.2 and 127.0.0.1)

## Checks
- render_md.py --check: 0 errors, 0 warnings on all nine pages (checks-r1.txt and later runs). Screenshots of the notes page and advisory 87 at desktop and phone width looked at: desktop fine; on phone the 5-column results table of the notes page scrolls sideways, as wide tables do on GitHub (same as docs/audits/exp-u55-2026-12-15.md). Kept.
- style-check --kind issue: 0 FAIL on all nine pages. First run had 6 FAILs (KSM outside a timing claim in three READMEs): fixed by stating KSM as a timing caveat. Many W11/S11/S6 warnings fixed by moving hashes and script lists into tables and splitting sentences.
- WARN left on every page: S6 long_sentence on the "Models used:" line. Answer: the disclosure rule wants that line in one piece (as in advisories 85 and 86).
- INFO items (agentless passive, heavy subject, anaphora) re-read; changed only where the council cut them.

## Decisions (see SUMMARY.md)
- Verifier verdicts win for the first pass's labels; 02, 08 and 09 are security only under Xen's rules from later runs; 08 and 09 already had advisories 85 and 86, so only 02 got a new advisory.
- Existing proof folders reused for 02 and 08 (subfolders). Prototype patches of the first pass not published. The 09 first-attempt log heading kept byte for byte and explained.
- The follow-up lane's unpublished shipped-hypervisor logs for 01, 03, 04 and 05 published, since the pages rest on them.

## Council
- Round 1 (prose, docs-prose.patch, critic GPT 6.3 Astra for cut and reader): clean, 0 reader points; 26 cuts, adopted with the exceptions in round-1/RESPONSES.md; reader questions answered with four clarity fixes.
- Round 2 (same critic): clean, 0 reader points, 24 cuts; adopted except one rejected (it re-created the "all eleven" ambiguity) and three modified (round-2/RESPONSES.md).
- Round 3 (same critic, last round): clean, 0 reader points, 19 cuts; adopted with three fact restorations (round-3/RESPONSES.md). Afterwards only the Models used lines changed (reviewer added).
- W11 on the 01 README (four SIDs in one sentence, the council's wording): kept, the reader matches them against the table below it.

## Deliverable
- docs.patch sha256 23caddcf814d63c6f0a8c0efa8f9246e3cb3d7c571ea558dd5e37a8ef057c7ff, 90 new files, 0 modified; 0 hits for internal names or lab addresses in the whole patch (the notes page file name set by the brief excepted).
- None of the 90 paths exists at tracker HEAD b900258b5; no advisory 87+ there or in another lane's docs.patch; no FINDINGS-EXP-U39 queue item.
