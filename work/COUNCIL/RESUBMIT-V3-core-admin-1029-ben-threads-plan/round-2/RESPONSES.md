# Responses to plan round 2 (critic: GPT 6.3 Astra; RESULT: clean), by Claude Opus 5.5

No blocking points. Every non-blocking point, with its outcome:

1. The 622 question bundles two decisions. Accepted in part: two separate direct questions, one per sentence ("Should I close this PR in favour of ...?" and "Should I write integration tests for the switch itself instead, for a normal and a Windows HVM?"). The closing stays a question, not "I suggest closing": the decision is the maintainers', and the critic's own CHOICE says to ask rather than assume agreement.
2. "always has its boot-time vif" overstates. Accepted: plan and 622 facts use the condition the check reads, "the stubdomain still has a vif when the switch starts".
3. "until #231 is released" omits the companion. Accepted: "until both fixes are installed".
4. Keep the qualification on `QubesVMNotStartedError`. Accepted with this wording: "if the new net qube stays stopped, the first running qube refuses the change before any qube is detached." Under that condition it holds on `main`: halted qubes earlier in the loop return before `detach_network()` (net.py 622-626), and a halted qube with a leftover deferred change raises in `detach_network()` before detaching anything (net.py 458-459). Nothing broader is claimed, and no other handler is mentioned.
5. "for every check in `pre-set`" is unclear. Accepted: "Moving `detach_network()` to `property-set:netvm` would keep the earlier qubes attached when a later check refuses." The reply says I haven't tried it, and it doesn't claim the move removes the other side effects of `pre-set` (the deferred change it records for a paused qube).
6. Explain the first pass, don't defend it as permanent. Accepted: the 2052 reply explains it and says it goes with #1029 if the PR closes; ben's proposal is acknowledged without a question.
7. The commit message and the tests wait for different reasons. Accepted: the 622 reply says the commit message doesn't describe the boot-time unplug yet, and the test question stands apart from the closing question. The fixture note (reuse `VmNetworkingMixin` in qubes/tests/integ/network.py, check which net qube gets the traffic, fail on stock packages for the emulated card) goes into the plan for the follow-up, not into the reply.
8. Linux result and Windows limitation together. Accepted: one sentence, "I tested the switch with a Linux HVM on its emulated card, not with Windows."
9. Two inline replies; check the top-level discussion too. Kept, and the re-check right before queueing covers the issue comments as well as both threads (the 04:1x UTC check found nothing new in the threads).
10. A clean reply round is needed, and any later edit gets its own round. Kept: up to three rounds per reply; an edit after the last clean round goes through another round.

`git diff --shortstat`: n/a (no code in this item).
