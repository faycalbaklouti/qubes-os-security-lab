# FINDINGS-HELD-EVIDENCE-A2 plan (tracker pages, written by anthropic/claude-opus-5-5)

Problem: table 3 of docs/uncovered-territories-coverage-2026-12-12.md lists findings with "proof none". Six of those rows
come from this lane's sources (EXP-U6, U7, U8, U12 and their verifiers): U6-01, U7-02, U8-03, U8-05, U8-06, U12-04. Each
needs its evidence published and its row linked. The other four "none" rows (U2-04, U2-06, U9 L-03, U13-05) come from
audits outside this lane's sources and are left for another lane.

Options:
- A. One notes page with everything inline, no proof folders. Small, but raw logs don't belong in a docs page, and it
  departs from the tracker's pattern of an audit notes page that links proofs/<owner__repo__topic>/README.md records.
- B. Notes page plus one new proof folder per finding. Uniform, but U8-03 and U8-06 kept no output at all (folders would
  be hollow), and U8-05 already has a full proof from the 14 Dec live check (a second folder would duplicate it).
- C. Notes page plus a proof folder only where raw output exists: U6-01 (scripts and patch; the 14 Dec Debian rerun proof
  is reused for the live values), U7-02 (raw logs recovered from the bare-metal host), U12-04 (live and harness output).
  U8-05 reuses the existing Split Browser proof and audit notes. U8-03 and U8-06 get sections on the notes page that say
  plainly that no output was kept and why the U8 verifier's live log is not used. Chosen.

Evidence for the choice: the tracker's own audit pages (docs/audits/exp-u40-2026-12-14.md, exp-u53-2026-12-14.md) use
the notes-page-plus-proofs pattern, and the brief says to reuse a proof folder that already exists.

Decisions:
- No advisory page: none of the six meets the claim bar. U8-03 is documented design (man page on main e0746d6f, lines
  32-38) and has no clean live log; U8-05 showed no security impact live; the rest are non-security bugs.
- Links into the work mirror go to work/README.md only (tracker convention; lane-named paths fail the style check).
- Scrub: perf3bm -> <bare-metal-host>, EXP-U7 -> U7; e2e-* qube names stay in raw logs and become role names in README
  excerpts (PROOF-RULES), with a note.
- Table 3: the Proof cell of each of the six rows links the record and the notes page. Status and Reason change only
  where they would contradict the linked record (U12-04 "Not published", U8-05 "Needs a live Firefox check"), marked
  "(updated 16 Dec)" as the page does elsewhere.
- No queue items: tracker pages go through docs.patch and the publisher.
