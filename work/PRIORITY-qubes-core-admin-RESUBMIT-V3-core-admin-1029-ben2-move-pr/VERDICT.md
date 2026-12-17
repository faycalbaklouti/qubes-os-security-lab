tag: [bug:low]
covers: QubesOS/qubes-core-admin new draft PR "Detach the old net qube in property-set:netvm" (branch netvm-detach-on-set, queue item RESUBMIT-V3-core-admin-1029-ben2-move-pr); no issue, it answers ben-grande's review on QubesOS/qubes-core-admin#1029 (r4959664519)
Attacker: none. The trigger is the user in dom0 setting default_netvm to its current value (or a future pre-set handler refusing a default_netvm change); no untrusted qube supplies input.
Boundary: none crossed. The effect is that running qubes following the default lose their vif (ping exit 2 on stock 4.3.53, exit 0 patched, on bare-metal 4.3.2); that fails closed, no traffic leaks or misroutes.
Precondition: an unchanged rewrite of default_netvm while qubes using it run, e.g. a script or tool re-applying settings; we have not shown that a GUI does this. The refused-change path has no handler today (#1029's first pass already avoids it).
Shown: the disconnect on the installed package, before/after/stock-again, plus unit tests 210/211 failing on main and passing with the fix. Recovery is a qvm-prefs netvm reset or a restart.
Kind: bug, not sec: loss of network for one's own qubes after one's own dom0 action is availability, not an isolation break under the Qubes threat model.
Priority low, not mid: rare, user-triggered, fail-closed, easy to recover from; the PR's main value is the code structure a maintainer asked for. It can't go lower than low.
Not shared: QubesOS/qubes-core-admin#1029 [sec:mid] and QubesOS/qubes-core-admin#1042 [sec:low] keep their own tags and grounds; no maintainer label on either. Their overlap with this branch is a merge-order question, not a tag question.
For the orchestrator: the draft's open question matters. A failed libvirt detach now leaves the qube on its old vif while netvm shows the new value, the #1029-shaped mismatch, tested only with mocks. If it is ever shown live, judge it again; today it doesn't change this tag.
