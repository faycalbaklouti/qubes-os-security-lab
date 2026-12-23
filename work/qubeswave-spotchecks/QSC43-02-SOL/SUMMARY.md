# QSC43-02 spot check

Reviewed all 30 rows in the local `r43` checkout: 17 `agree`, 8 `clean-with-note`, and 5 `missed-defect`.

`SPOTCHECK.tsv` lists one verdict per input row in the original order. `SPOTCHECK.md` explains the findings and gives exact source references. I verified the row count, verdict counts, and source references against the local checkout.

This was a static review. No source files were changed and no runtime tests were run. The five QEMU entries were checked against the local patch files and packaging context, not a built QEMU tree.
