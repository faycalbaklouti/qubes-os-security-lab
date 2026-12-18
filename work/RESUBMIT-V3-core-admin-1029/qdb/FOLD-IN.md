# Folding the held revision into the one that answers ben-grande on #1044

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-1029, 18 Dec 2026) for the lane that writes the revision answering ben-grande on QubesOS/qubes-core-admin#1044. Held item: RESUBMIT-V3-core-admin-1029-qdb-pr1044.

## What the held branch changes against the posted #1044 (head 21dfb6c8, tree 6ffe600d)

Branch `netvm-detach-v4` in the lane checkout (bundle in the item), head bd78aec6, tree e2c47c7152ec34d3178483c8bdc8c80242c8291c, on main fb2b66d8.

| Commit | Change against the posted branch |
|---|---|
| `Continue default_netvm updates after an error` (was `... after an attach error`) | qubes/app.py: `on_property_set_default_netvm()` imports `qubesdb` in the function (`# pylint: disable=import-error`, as qubesvm.py, vm/__init__.py and adminvm.py do) and catches `qubesdb.Error` next to `QubesException` and `libvirtError`; the message names QubesDB writes |
| `Detach the old net qube in property-set:netvm` | qubes/vm/mix/net.py: a change to no net qube always calls `detach_network()` (`or newvalue is None`), so repeating a failed change to none retries the detach; the message gains one paragraph on why |
| `tests: keep qubes connected across default_netvm changes` | test_212 gains the subtest `update_qdb_netvm_entries` (`qubesdb.Error` for one qube), with `patch.multiple` on `QubesVM`; test_145 gains "repeating a change to none after a failure"; the message's last sentences name both |

`git diff --shortstat fb2b66d8`: 4 files changed, 153 insertions(+), 33 deletions(-) (posted: 3 files, 130 and 33).

## What the fold-in lane still has to do

0. Don't push the move commit as it is. After a failed detach it loses main's recovery on four paths; v4 fixes one (a repeated change to none). A repeated `qvm-prefs -D <qube> netvm` still succeeds without a detach (scratch-verified, default none or another net qube), a change from a failed none to a running net qube attaches beside the stale interface, and a retry doesn't refresh the connected-ips of the original old net qube (both read from the code). Table and evidence: qdb/TRACKER-NOTES.md note 1. Fixing the reset paths needs a decision based on the attached interface or a fail-closed rule, which is the question to ben, so settle them with his answer. The shape critic of this held item blocked on exactly this ("Hold back the move as written").
1. Regenerate the PR body from the final diff (D2.9). The posted body (sha256 56daa896, the item's body_file, unchanged) says the first commit "catches and logs libvirt errors per qube", describes only test_212's libvirt cases, and says in its Draft paragraph that reapplying the default doesn't retry the detach. The new body must say that libvirt and QubesDB errors are caught per qube and that a repeated change to none retries a failed detach; its Testing spoiler must add runs H, H2, R and J and link the new proof page (proof-for-publish/QubesOS__qubes-core-admin__netvm-detach-qdb-error).
2. Carry H2's result into the reply to ben, since it bears on his answer about blocking traffic after a failed update. With net-b's QubesDB daemon stopped, `qubes-prefs default_netvm net-b` on the posted package exited 1 at the first qube in the loop (the halted default-dvm): all three running clients kept their net-a vif and reached net-a while their netvm showed net-b, and qubes.xml kept net-a. On the held revision it exited 0 with a warning for each qube: all three clients lost their vif and reached neither net qube, and net-b was saved. A failing QubesDB of the old net qube gives the same disconnect-all result, since the detach runs before its connected-ips write (read from the code, not run). Option E (write the net qubes' connected-ips before the detach) would keep them on the old net qube instead; whether their traffic then still flows needs its own test.
3. Keep the overlap with our open #1042 in the body: both edit the netvm handlers in qubes/vm/mix/net.py, and whichever merges second gets rebased.
4. Re-run the patch and shape rounds on the folded tree, and the live runs its changes touch.
