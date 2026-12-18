# Responses to patch round 3 (RESULT: clean; GPT 6.3 Astra failed with an empty answer, Gemini 4 Neon answered), author Claude Opus 5.5

Tree reviewed: e2c47c71 (head c3c08820). After this round only the messages of commits 1 and 2 changed; the tree is still e2c47c71, head bd78aec6. `git diff --shortstat fb2b66d8`: 4 files changed, 153 insertions(+), 33 deletions(-), before and after.

NON-BLOCKING:
- The remaining recovery gap after a failed change to none (a change to a running net qube then attaches without detaching; a retry doesn't refresh the connected-ips of the original old net qube): accepted as a record, not changed. Both go into TRACKER-NOTES.md note 1, which now tables every path after a failed detach on main, the posted tree and this tree, and into FOLD-IN.md as things the revision answering ben-grande must settle. The narrow condition stays, as advised. The shape critic of RESUBMIT-V3-core-admin-1029-qdb-shape round 1 found a third path, a repeated reset (`del vm.netvm`); scratch arms 7 and 8 confirmed it (qdb-loop/out-scratch5/): main detaches again, the posted tree and this tree return without a detach, whether the default is none or another net qube. It is in the same note.
- The shared QubesDB failure on the old net qube: accepted, added to FOLD-IN.md beside run H2, marked as read from the code (the detach runs before the connected-ips write of the old net qube), not run live.
- The no-op detach for running templates: left out, as advised (pre-existing loop over every domain; `detach_network()` finds no interface and returns; the live runs' guard checked the template's libvirt XML before each switch). The optional test_210 assertion for `self.appvm_alt`: not added, so the tree stays the one this round reviewed.
- Commit 1, T2/T3 "the loop": accepted, now "the loop in the set handler stops before the Admin API saves the new default."
- Commit 2, the repeated phrase: accepted, now "If the detach fails on a change to no net qube, repeating that change sees no old net qube. So the handler detaches on every change to no net qube."
- test_211 cleanup: not changed. The test is the posted one, `tearDown` removes the test app, and a tree change now would need another patch round, which the three-round limit doesn't allow. The two shape warnings keep their sentences in SUMMARY.md.

Both reworded messages: style-check `--kind commit-msg`, 0 failures, 0 warnings.
