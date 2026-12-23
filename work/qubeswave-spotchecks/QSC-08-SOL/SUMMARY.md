# QSC-08 correctness spot check

The independent GPT 6.2 Sol review covered all 32 rows labeled `QSC-08`: 17 `agree`, 9 `clean-with-note`, and 6 `missed-defect`. The request named 33 rows, but the input TSV contains only 32 for this batch. No row was taken from another batch.

The missed defects concern dependency debuginfo selection, same-second backup overwrites, a hidden post-install hook failure, a desktop launcher that stops waiting too early, a menu update that reports success without running, and rejection of valid four-byte UTF-8.

[SPOTCHECK.tsv](SPOTCHECK.tsv) contains one verdict per input row. [SPOTCHECK.md](SPOTCHECK.md) gives source lines and separates local checks from source inspection. No source files were changed, and no end-to-end Qubes OS test was run.
