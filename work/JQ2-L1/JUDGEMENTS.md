# JQ2-L1 clarity judgements (12 Dec)

| PR | action | judgement |
|---|---|---|
| core-admin#1005 | changed | stale commit-3 bullet replaced (handoff text); added Tested paragraph + 4-row stock/branch table visible; one sentence on the hang found by the first live run and fixed (explains force-push + test_028); 3 folds (stock, branch with note on leftover qubes from the disturbed arm, unit tests) instead of the planned 11; proof bc1ba05 |
| core-admin#1007 | changed | PX2 planned body merged with L1: bare-metal KSM-free main-RPM medians table visible, full-restore result from L1 added, cloud numbers kept as one sentence, "re-run in progress" removed; nested-lab paragraph and its folds replaced by 2 bare-metal folds; links dce1c01 + 965608b |
| core-admin#1018 | changed | Sphinx ERROR lines visible, both full-screen Firefox screenshots (visually checked: before shows 4 states run-on text, after shows table + graph); "3 of 9" corrected to "last 4 of 9"; 2 small folds; proof 547647d |
| core-admin-client#540 | changed | PX2 bare-metal main-RPM install table + 5-run pipeline table; plain "Correction:" paragraph (import_root_img 2.3x not 4x, 217.9 -> 94.5 s); L1 4.3.36-port run as one sentence + link; "re-run in progress" and nested-lab folds removed; 3 bare-metal folds |
| core-admin-client#541 | changed | whole-main-stack bare-metal call-count table, shared-host caveat kept, untested scope; 2 folds; proof 090448a |
| core-admin-client#543 | changed | old one-line live claim replaced by port-caveated bare-metal table + exact commands; lab step (tag set before backup) explained; restore-dispVM memory note in fold; 2 folds; proof fd4738b |
| core-admin-client#545 | changed | "Not run on a live dom0" removed; port-caveated verify-only table; generic "Corrupted backup header" note for scrypt; Fixes #11383/#11401/#11402 kept; 2 folds; proof 6220886 |
| desktop-linux-common#83 | changed | PX2 8-run table + L1 preloaded-disposable sentence; nested-lab paragraph replaced; 1 fold; links dce1c01 + 9e5f72f |
| notification-proxy#24 | changed | dbus-run-session table replaced by bare-metal live table; only the after screenshot embedded (before one shows only another lane's KeePassXC window, regression shots add nothing); untested scope; 2 folds; proof f2c4e6f |
| core-admin#1017, #1010, #1014, desktop-linux-common#84, admin-client#542 | left as is | already clarity-reviewed by CL-other; decisive lines visible, 2-5 folds, nothing stale found |
