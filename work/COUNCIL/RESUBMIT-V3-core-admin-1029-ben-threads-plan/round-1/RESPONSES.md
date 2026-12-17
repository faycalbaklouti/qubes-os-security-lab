# Responses to plan round 1 (critic: GPT 6.3 Astra), by Claude Opus 5.5

## Blocking

1. `QubesVMNotStartedError` guarantee too broad. Accepted, fixed in the plan and the 2052 fact sheet. The handler reads `newvalue.is_running()` once per qube, and a halted qube with a leftover `deferred-netvm-original` skips the running guard and reaches `detach_network()`, which raises `QubesVMNotRunningError` (net.py 613-628, 459). So "can't" is not established. The text now says: if the new net qube stays stopped, the first running qube raises it before any qube is detached, while the new check can pass for some qubes and refuse a later one. The sentence "on main nothing else needs `detach_network()` moved" is gone.

2. #78's commit message doesn't state the boot-time unplug. Accepted in part. The claim is gone from the plan and the 622 fact sheet, and the reply says plainly that the commit message of #1029 is unchanged until the maintainers decide whether the PR stays. Not taken: citing the libxl patch's sentence about guests that unplug at boot. ben asked for it in the commit message of #1029, and pointing at another repository's commit message doesn't answer that; it would only add a reference the decision doesn't need.

3. Integration tests aren't moot. Accepted, fixed. Tests of the refusal would go with the PR, but tests of the switch itself (a running HVM changing net qube, checking which net qube gets its traffic) stay useful with both fixes, for a normal HVM and a Windows HVM. The 622 reply now keeps his request open and asks whether to write those tests instead, and says the fixes were tested with a Linux HVM on its emulated card, not with Windows. Evidence that it can be done: `VmNetworkingMixin` in qubes/tests/integ/network.py already switches a running qube between two net qubes (test_000) but has no HVM variant, openQA has Windows tests (windows_install.pm), and a shared bare-metal host has a Windows HVM.

## Non-blocking

4. "Only the new check moved". Accepted: "I added a first pass for the emulated NIC check; everything else still runs in `pre-set`."
5. "The check and the loop go away". Accepted: neither fix changes core-admin, so the text says that with both installed this check would refuse a switch that works, and that closing #1029 removes the reason for the first pass. ben's suggestion stays standing: the 2052 reply says moving `detach_network()` would avoid the problem for every check in `pre-set` and that I haven't tried it yet; it doesn't argue against it.
6. MiniOS conclusion. Accepted: deleted from the plan; nothing about MiniOS in the texts.
7. Recommendation first. Accepted in this form: the question carries it ("Should I close this PR in favour of those two ...?"), since S5 puts a decision to the reader as a direct question.
8. Placement and scope. Kept as proposed: two thread replies to the roots 4947011327 and 4947035467, repository names on every cross-repository reference, no counts, no recap of 7788648817.
9. Review and disclosure. Kept: separate fact sheets, one cut and reader round per reply, style-check, `priority: maintainer`, a disclosure naming the models that did each step, and a re-check of the threads right before queueing.

`git diff --shortstat`: n/a (no code in this item).
