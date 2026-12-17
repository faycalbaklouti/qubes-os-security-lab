# Facts for the reply to ben-grande's review comment 4947973959 on QubesOS/qubes-core-admin#1029

Input for prose_writer.py, not a text to post. Written 17 Dec 2026 by Claude Opus 5.5 from the PR head 5d9c809f, qubes-core-admin `main` fb2b66d8, and the heads of QubesOS/qubes-vmm-xen#231 (13c2c99c) and QubesOS/qubes-vmm-xen-stubdom-linux#78 (3d6d8ac7).

## What we answer

ben-grande, inline review comment 4947973959 (16 Dec 15:00 UTC), in the review thread on qubes/vm/mix/net.py line 622 of #1029, the call `self.check_emulated_nic_netvm_change(newvalue)` at the top of the `property-pre-set:netvm` handler. Verbatim:

> This behavior of unplugging at boot should be included in the commit message. Also, please write integration tests for normal HVM and for Windows HVM.

Earlier in the same thread he asked whether the check blocks a netvm change of any HVM, and we answered that it blocks only an HVM still using the emulated card, because PV network drivers unplug that card at boot and the Linux stubdomain then removes its interface.

Since then marmarek wrote on the PR (16 Dec 15:27 UTC), quoting our sentence "The real fix belongs in libxl and the stubdomain.": "I would insist on a proper fix here." That fix is now two open PRs, QubesOS/qubes-vmm-xen#231 (libxl) and QubesOS/qubes-vmm-xen-stubdom-linux#78 (the Linux stubdomain).

The reply goes in ben's review thread. ben knows the code. The answer comes first (neither request is done yet), then one reason, then the question.

## Facts

1. With QubesOS/qubes-vmm-xen#231, when the net qube of a running HVM changes, libxl removes the vif of the stubdomain together with the guest's vif and adds both again on the new net qube. With QubesOS/qubes-vmm-xen-stubdom-linux#78, the Linux stubdomain bridges that new vif to the emulated card.
2. With both PRs, a running HVM that uses its emulated card moves to the new net qube. Their proof page shows it on bare-metal Qubes OS 4.3.2 with a Linux HVM on its emulated card: on stock packages its packets keep reaching only the old net qube, with both PRs only the new one. It was not tested with a Windows HVM.
3. Neither of ben's two requests is done yet: the commit message of #1029 is unchanged and there are no integration tests, because whether #1029 stays is open.
4. Once both PRs are installed, the check in #1029 would refuse the switch they make work: an HVM on its emulated card has a vif in its stubdomain when the change starts, and the check refuses whenever the stubdomain has one.
5. So #1029 would only help until the two PRs are released, and it would have to be reverted then.
6. Integration tests of the refusal would go with it. Integration tests of the switch itself, a running HVM changing net qube and checking which net qube gets its traffic, stay useful with the two PRs, for a normal HVM and for a Windows HVM.
7. The question for the maintainers, one question: should I close this PR in favour of those two, and write the integration tests for the switch itself (normal and Windows HVM) instead?

## Leave out

Packet counts and other test details (they are on the PRs), libxl and stubdomain internals, the MiniOS stubdomain, the commit messages of the other repositories, the other review thread, a recap of our comment of 16 Dec 23:03 UTC, process or lane names, and any model name outside the last line.

## Last line, exactly

Written with AI assistance (code read by Claude Opus 5.5, reply drafted by Claude Opus 5.5, trimmed by GPT 6.3 Astra).
