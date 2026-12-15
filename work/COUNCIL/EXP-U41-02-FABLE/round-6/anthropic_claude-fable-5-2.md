BLOCKING: none

NON-BLOCKING:
- Cover letter, test paragraph: "A second NIC on the same wire sent three frames per probe." | W1/W9: in a driver series, "probe" reads as the driver's probe. Write "sent three frames for each check".
- Cover letter: no paragraph says what the patches change. D5.6 orders a cover letter as problem, impact, fix, testing, then why there is no Signed-off-by, and the fix is only implied by the shortlog and question 1 | Add one short paragraph after paragraph 2: "Patch 1 removes the filters of a VF when the VF is reset, as ixgbe does. Patch 2 checks the address only in add requests, so clear requests work again. Patch 3 lets a filter take over an entry of another queue only when a steering filter is involved, so a pool filter gets an entry of its own."
- Cover letter, first paragraph: "only a VF whose MAC the host hasn't set, which is the default." | T7: this is the kernel's default when it creates VFs (igb_vf_configure() leaves the MAC zero). But I believe libvirt's `<interface type='hostdev'>` sets a MAC, which would make the claim too wide; security-bugs.rst says "stick to verifiable facts". Check that, then write "only a VF whose MAC the host hasn't set. The kernel leaves it unset when it creates VFs."
- Cover letter, first sentence: "An untrusted guest that controls an igb VF can take ..." | S2: the subject is eight words. Write "An untrusted guest with an igb VF can take ...".
- Cover letter paragraph 2 and patch 1 testing paragraph: "the frames for the filters of the guest before it" | The "of ... of" chain is hard to parse. Write "the frames meant for the previous guest's filters".
- Cover letter, test paragraph: checkpatch isn't mentioned, though coding-assistants.rst step 5 requires a clean run and the proof README records one | Add "checkpatch.pl --strict reports only the missing Signed-off-by."
- Patch 2, first sentence: "igbvf sends the request that clears the MAC filters of a VF without an address" | The phrase "a VF without an address" attaches to the wrong noun. Write "igbvf sends its clear request with no address, so the address field of the message is zero."
- Patch 2, second paragraph: "A VF keeps every filter it has added, ..." | T3: this is the consequence of the first paragraph, but no connective says so. Write "So a VF keeps every filter it has added, ...".
- All three commit messages: "Confirmed with an unmodified kernel and without error injection on ..." | This sentence has no subject, so the reader can't tell who confirmed it (S3/W10). Write "I confirmed it on an unmodified kernel, without error injection, on the 82576 that QEMU 8.2.2 emulates (-device igb)."
- All three commit messages: "Models used: Gemini 4 Neon, GPT 6.3 Astra, Claude Fable 5.2 and Opus 5.5" | W9: the cover letter says "Claude Opus 5.5". Write "... Claude Fable 5.2 and Claude Opus 5.5."
- Patch 3: "Steering filters exist only on i210, which has no VFs, so no i210 path changes." | The sentence skips the reason a reviewer needs for "no regression without VFs". Add "Without VFs every filter uses the PF's queue, so the new check never applies."
- Sending: coding-assistants.rst step 9 says "the assistant must never send anything itself". AGENTS.md section 7 lets agents send with hsend.py | The queue item must hand both mails to the user to send. No judge or lane sends them.
- Proof page: threat-model.rst keeps the reproducer private. The scripts print every shell command (`run(..., show=True)`, the qemu command line) | Before publishing, check that no `$ ` line remains in the published `results/*.txt` files.

CHOICE: The series as written (B2: an entry of another queue is reused only for steering filters, decided in igb_mac_entry_can_be_used()), without rejecting duplicate addresses across pools (cover letter question 2). The maintainers would pick this side of each trade-off for these reasons:
- It restores the behaviour from before v4.18 in the function that decides reuse. ixgbe_add_mac_filter() never reuses an entry in use.
- Rejecting duplicates would be a new policy in the mailbox handler. A VF could still get past it by setting the address as its own MAC, and it would refuse bonds.
- Three patches with one Fixes tag each are better than one patch, because each has its own stable range (submitting-patches.rst: one logical change per patch).
- The existing forward declaration block is better than moving functions around in a stable fix.
- Clearing filters on reset follows ixgbe, even though a VF that lost trust loses its filters. Question 3 leaves that to Intel.
- iwl-net on dev-queue is the right tree.
- The reproducer goes privately to the two maintainers with security@kernel.org in Cc. This follows security-bugs.rst, "Copying the security team": "there are two or fewer maintainers among the recipients". It is never sent to a public list.
- The unsigned RFC costs uptake, since maintainers prefer a signed patch. The kernel's Signed-off-by rules and our identity rule leave no other option, and the cover letter says why plainly.

VERDICT: ready after the non-blocking changes
