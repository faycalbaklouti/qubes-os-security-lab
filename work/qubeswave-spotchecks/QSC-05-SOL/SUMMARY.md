# QSC-05 spot check

Reviewed all 32 functions in the `r44` source tree: 21 `agree`, 4 `clean-with-note`, and 7 `missed-defect`.

The missed defects cover API startup rollback and UUID error reporting, block-device attachment and shutdown bookkeeping, persistence settings that can stop a later qube start, a runtime memory-service flag mismatch, and memory-demand accounting above a domain's cap.

[SPOTCHECK.tsv](SPOTCHECK.tsv) contains one verdict per source row. [SPOTCHECK.md](SPOTCHECK.md) gives the evidence and exact source lines for all 11 non-`agree` verdicts. This was a source review with isolated PCI parsing and memory-accounting checks, not a live Qubes test.
