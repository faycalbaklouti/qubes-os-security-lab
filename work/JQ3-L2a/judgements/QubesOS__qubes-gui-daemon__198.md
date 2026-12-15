# QubesOS/qubes-gui-daemon#198

CLAIM NOTE applied: body implied post-detach audio leaked in every stock run. Now exact: delayed detach 6/6 stock (7.6-8.0 s), post-detach 0x5A reached qube 1/6 (881,852 B); PR 2-30 ms, 0/4. Earlier bare-metal trace 57 (2/2 leak, PR 0/2, 78-81 ms) linked so the original numbers stay verifiable. Regression sentence limited to what the backport trace shows (pacat log lines for that build were stripped). Fold 3 summary explains the script's fixed 'stalled reader' label. Title [sec:high] left (priority judge's call).

Edited in place 2026-12-12 ~15:23 UTC; body saved as new/198.full.md.
