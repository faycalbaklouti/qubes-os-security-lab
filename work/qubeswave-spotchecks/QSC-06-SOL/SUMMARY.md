# QSC-06-SOL spot-check summary

Reviewed all 33 distinct `QSC-06` functions in the `r44` source: 19 `agree`, 6 `clean-with-note`, and 8 `missed-defect`.

The request specified 32 rows. `SPOTCHECK.tsv` and `STATUS` cover the first 32 matches in manifest order (19 agree, 5 clean-with-note, 8 missed-defect). `SPOTCHECK.md` records the extra match, `_enoent_is_spe`, as `clean-with-note` and explains every non-`agree` verdict with source references.

The review found that file resize can report success without updating the active device, a callback can report failure after an import commits, and ZFS volumes can ignore their pool's retention setting. These are source-review findings; no live storage tests ran and no source files were changed.
