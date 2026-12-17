# PLAN: answer ben-grande's two open threads on QubesOS/qubes-core-admin#1029

Written 17 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-1029), from the PR head 5d9c809f, qubes-core-admin `main` fb2b66d8, and the diffs of QubesOS/qubes-vmm-xen#231 (head 13c2c99c) and QubesOS/qubes-vmm-xen-stubdom-linux#78 (head 3d6d8ac7). Revised after plan rounds 1 and 2 (round-1/RESPONSES.md, round-2/RESPONSES.md).

## Problem

ben asked two things on 16 Dec that have no answer in their threads: thread 4947011327 (net.py:622, his 15:00 comment 4947973959) wants the unplug-at-boot behaviour in the commit message and integration tests for a normal and a Windows HVM; thread 4947035467 (app.py:2052, his 15:13 comment 4948174133) says he doesn't follow our ordering answer, points at `QubesVMNotStartedError`, and asks us to try moving `detach_network` to `property-set:netvm`. marmarek has since insisted on a proper fix (7776100555), which is now #231 (libxl) and #78 (stubdomain). Our top-level comment of 23:03 (7788648817) asked whether to keep the refusal until those land; nobody answered.

## Does #1029 still do something #231 and #78 don't? (code reading)

- Its one behaviour is the refusal in `check_emulated_nic_netvm_change()`: a running HVM whose stubdomain lists a vif under `device/vif`. The first pass in the `default_netvm` handler and the immediate refusal for a paused HVM exist only for that check.
- With #231 the detach removes the stubdomain's vif of the same devid before the guest's, and the attach adds a copy for the stubdomain; with #78 the stubdomain bridges it. The bare-metal runs on the proof page linked from both PRs show the HVM's packets reaching only the old net qube on stock packages and only the new one with both changes, with a Linux HVM on its emulated card (Windows untested).
- For an HVM on its emulated card the stubdomain still has a vif when the switch starts, and that is what the check reads, so with both fixes installed #1029 refuses the switch they make work. It must not ship with them; merged first, it needs a revert.
- Left over: only a stopgap until both fixes are installed. Neither fix changes core-admin.
- `main` reads the new net qube's state per qube in `pre-set`. If it stays stopped, the first running qube raises `QubesVMNotStartedError` before any qube is detached. Edge cases exist (the net qube stopping during the loop, a halted qube with a leftover deferred netvm change reaching `detach_network()`), so the texts claim nothing beyond that.

Decision: #1029 adds nothing beyond a temporary stopgap, so no revision now (commit message, tests and the `detach_network` move wait for the maintainers' answer). No code changes, so no shape round.

## Options for the texts

A. Two thread replies (chosen). 622: the commit message doesn't describe the boot-time unplug yet and there are no integration tests yet; with #231 and #78 a running HVM on its emulated card moves to the new net qube (tested with a Linux HVM, not Windows), and this check would then refuse that switch, because the stubdomain still has a vif when it starts; tests of the refusal would go with it, but tests of the switch itself stay useful; two questions, one per sentence: close this PR in favour of those two? write integration tests for the switch itself instead, for a normal and a Windows HVM? 2052: plain answer to what he didn't follow (I added a first pass for the new check, the rest still runs in `pre-set`; why: the new check can pass for some qubes and refuse a later one after `pre-set` detached the earlier ones; what happens to them without and with the first pass; if the new net qube stays stopped, `QubesVMNotStartedError` refuses at the first running qube, before any qube is detached), then that moving `detach_network()` to `property-set:netvm` would keep the earlier qubes attached when a later check refuses, that I haven't tried it yet, and that the first pass goes with #1029 if it closes. No question in 2052.
B. Keep #1029 and do ben's three requests now. Costs Windows tests and a `pre-set` rework of ben's deferred netvm code for a check that must be reverted when #231 ships. Only if a maintainer asks for it.
C. One top-level comment for both. Rejected: ben asked for answers in the review threads ("difficult to find", desktop-linux-manager#338), and 7788648817 already covers the general question.

## Maintainers' preference (evidence)

- marmarek, 7776100555: "I would insist on a proper fix here." The orchestrator's note says marmarek told the status room that #231 can stay stubdomain-specific.
- ben, desktop-linux-manager#338: one reply per review thread, in the thread.
- ben, 4948174133: "I am trying to understand this response", so 2052 explains in plain words first.
- marmarek, core-admin#859: tests that show the failure first; integration tests of the switch would do that for the fix.
- qubes-code-quality C6.3: when a maintainer proposes another design, implement it or withdraw; asking whether to close is how we offer to withdraw.

## Not repeated

No restating of 7788648817, no packet counts, no MiniOS, no libxl internals, no claim that #78 documents the boot-time unplug. Repository names on every cross-repository reference. Disclosure: `Written with AI assistance (<steps and models>).`

## Writing and review

Fact sheets per reply, `prose_writer.py --kind reply` (writer gate: Claude Opus 5.5), one `council.py --kind reply` round each (cut-only plus reader, GPT 6.3 Astra), style-check `--kind reply`, a re-check of both threads right before queueing, then two `reply` items with `priority: maintainer` and `in_reply_to` the thread roots 4947011327 and 4947035467.

## Follow-up if the maintainers want the switch tests

Reuse `VmNetworkingMixin` in qubes/tests/integ/network.py (test_000 already switches a running qube between two net qubes), add HVM variants for a guest on its emulated card and one with PV network drivers, check which net qube gets the traffic, and show the emulated-card case failing on stock packages (core-admin#859). Windows would need a Windows template on the test machine or openQA (windows_install.pm).

## Choice

A, as revised after rounds 1 and 2.
