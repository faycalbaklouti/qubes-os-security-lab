# Clarity judgement: Rudd-O/ansible-qubes#23

SIMPLIFIED: the bug list was one long sentence and the test results one ~150-word sentence. Now three plain bullets for the three bugs, then a 5-row before/after table.

Corrected an overstatement while building the table: the old prose said oversized "mux and confirmation frames abort immediately (rc=125)", which reads as a change for both. The trace shows the 5 MiB confirmation frame already returns rc=125 on stock; the only difference there is 2.60 s vs 0.08 s. The table shows both numbers.

Kept: versions, KSM off, RPM build/install scope, unit counts, normal-use regression results, record link, both folds verbatim, Fixes #22 (now once), the AI line.

Final body: Rudd-O__ansible-qubes__23.final-body.md (not PATCHed by this reviewer).
