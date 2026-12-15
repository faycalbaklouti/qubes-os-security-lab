# qubes-issues#11377 (control-vchan > 4 KiB)
- 64 KB body, two folds almost entirely compiler/pytest noise; the 2 decisive ASan lines were buried.
- Applied: visible ASan pre/post lines, socket test timeouts on main and PASSED lines with the fix, one link to the full log; folds removed. Tier stated (containers, not Qubes).
