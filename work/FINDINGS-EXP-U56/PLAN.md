# PLAN: publish the EXP-U56 results in the audit tracker

Problem: the EXP-U56 audit (Xen 4.19.6 to 4.22.0 on paths qubes and stub domains reach) and its second reading (EXP-U56-ver) exist only as lane records. Every result has to reach the public tracker: the FRED security finding, four non-security bugs, four duplicates, the claims that were narrowed, and the clean checks.

## Decisions

1. FRED finding (F01). Options: (a) its own proof folder here; (b) link the folder `xen__x86-fred-eretu-event-leak` that EXP-U56-F01-WRITER-A2 prepared and queued with its xen-devel report. Chosen: (b). The brief says to reuse an existing proof folder, and two folders for one finding would split the evidence. Consequence: docs.patch must be applied with or after that folder's publish under that exact name.
2. Advisory placement. `01-` needs the strict QSB bar (common installations, demonstrated live). F01 affects only the unreleased R4.4 on new CPUs with FRED and was shown in an emulator, so `02-outside-threat-model-worth-fixing/`, number 79 (next free at delivery; 77 and 78 went to other lanes meanwhile), `LOW`, `UPSTREAM` as in the other Xen pages there; tag `sec:low`, the same as A2's queue item.
3. Non-security findings and narrowed claims: one audit page, `docs/audits/exp-u56-2026-12-15.md`, in the shape of the 14 Dec audit pages (findings table, duplicates, narrowed claims, what was audited, how verified, clean checks, not covered).
4. Proof folders, one per tested claim: fuzzing (with the harness leak), XTF on the two installed systems plus the PV64 sweep with FRED on and off, the source review (ledger, scope lists, the EPT and multicall bugs). The N02 comparison extends the existing `QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap` folder as a dated subfolder, as the 14 Dec audit did, instead of a second folder.
5. Scrubbing: host name to `emulation-host`, boot IDs to `<removed>`, lab paths to `/work`, the XTF domain prefix to `xtf-test`; three named label replacements in the ledger. Binaries: the 15 tiny fuzz artifacts as `xxd` dumps; corpora and the 4 MB pack left out.
6. Index pages, README.md and advisories/README.md stay untouched; the documentation lanes add links.
