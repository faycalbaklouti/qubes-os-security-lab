# QubesOS/qubes-core-qrexec#259 (perf(agent): do not wake up every second when idle) - clarity judgement

Live state read 2026-12-12: head 5bd4768654d8, open, codecov bot only, nothing quoted. The body already has the
bare-metal RPM end-to-end run (KSM-free dom0) with its permalink and two folds; caveat (a) does not apply here.

Mostly clear already. Small fixes only:
- The nested-lab bullet had no link to its raw record; added the permalink (that run also covers the refused calls and
  the data-vchan hang that the bare-metal paragraph does not).
- The bare-metal Tested paragraph sat after the 4.3 and #252/#255/#257 notes, far from the other evidence. Moved it up
  to follow the evidence list directly. Text unchanged.
- The trace intro said "end-to-end runs" while the body cites two live runs; relabelled it "the bare-metal run above"
  so a reader knows which run the folds show. Fold contents unchanged.
Nothing removed; trigger-expiry "not exercised live" caveat kept.
