# FINDINGS-EXP-U57: plan for the tracker pages

Problem: the re-check of our #11369 measurements (lane EXP-U57) is published only as its proof folder
(`proofs/QubesOS__qubes-issues__11369-recheck/`, tracker 16daf53b4). The first record's page still states
conclusions the re-check refutes or can't support, and no advisory or audit-notes page carries the verdicts.

## First record's page (proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md)

Options:
1. Additive only: a note under the title with the four disagreements, a "Re-check of 15 December 2026"
   section after the Overview table with one verdict row per claim (confirmed, different, not separable,
   not supported; evidence tier per row), one-line pointers at the five paragraphs the re-check disagrees
   with, and the Models line extended. The page's own numbers and sentences stay as published.
2. The pending tracker fix of lane EXP-U57-11369-FABLE-A2 (top note plus in-place rewording of five
   statements and the proofs index row).
3. Rewrite the page from both records.

Choice: 1. The brief asks for the result "visibly ... without rewriting the original numbers" and for the
disagreement at the top; option 1 keeps the first record readable as what was measured and gives every
claim a verdict, which option 2 doesn't (it lists only disagreements). Option 3 rewrites the record.
Conflict: options 1 and 2 both change this page, so only one can apply. SUMMARY.md tells the orchestrator
to apply this docs.patch for the page and only the proofs/README.md hunk of the A2 fix (index pages are
outside this lane's scope).

## Security findings

- Lazy FPU activity signal between qubes on one core (V-01): four grounds hold (code in a qube as an
  ordinary user; isolation between qubes; lazy switching, the R4.3 default on AMD, Intel outside Family 6
  and listed Atom/Knights models; shown on bare metal with lazy switching forced). Activity only; Qubes OS
  documents side channels between qubes as not guaranteed. So: folder 02, LOW, `sec:low`, with a check,
  the `spec-ctrl=eager-fpu=1` workaround (R4.3 only), the verify step, and the untested AMD case.
- Clock channel (V-02): cooperative covert channel, which the Data leaks page says Qubes OS can't
  prevent; no cheap setting closes it. No advisory; audit notes.
- Lock hardening (V-03) and leaf 0x1F (V-04): cost and source facts, no security claim. Audit notes.

## Audit notes (docs/audits/exp-u57-2026-12-15.md)

Shape of the newest audit pages (exp-u49): point first, what was audited (versions and commits), how,
findings table (verdict, tag, where it went), one short section per finding, checked and clean, not
covered, links, Models line. No lab host, lane or qube names.

Not touched: README.md, advisories/README.md, WORKAROUNDS.md, proofs/README.md (index pages).
