BLOCKING: none

NON-BLOCKING:
- Cover letter, question 1 asks about policy but not about the hardware fact that decides whether patch 3 is right on real NICs | After patch 3, two receive address entries can hold the same address. The emulated 82576 delivers to both pools, but nobody outside Intel knows what a real 82576 or I350 does. If the hardware picks only one matching entry, the PF macvlan case could still lose frames. Add this as the first question: "What do the 82576 and I350 do with a frame that matches two receive address entries? I could only see what QEMU does." Keep the duplicate-rejection question second.
- Patch 3, "Which pools then receive a frame is up to the hardware." is vague (W4: it doesn't say whether this is an observation or an unknown) | Replace it with: "I don't know which pools the 82576 and I350 deliver such a frame to. The emulated 82576 delivers it to every pool that has an entry for the address."
- The changelogs say "An AI code review agent found this. An AI coding assistant wrote the patch" without naming the tools | Only the changelog lands in git, and generated-content.rst asks changelogs to say "What tools were used?". Name the models in each commit body, for example: "Gemini 4 Neon and Claude Fable 5.2 found this in a code review. Claude Fable 5.2 wrote the patch and the test script."
- "wrote the patch and its test" in patches 1 to 3 (T7: the test isn't part of the patch) | Change it to "wrote the patch and the test script".
- Cover letter, "I saw all of this on the 82576 that QEMU emulates, with the VF passed through to a KVM guest, not on real hardware." (T7) | The rejected clear request and the VF-to-VF case were only seen with the PF and both VFs in one kernel, so the claim is too wide. Change it to: "I saw all of this on the 82576 that QEMU emulates, not on real hardware." The test paragraph already says which run used passthrough.
- Cover letter repeats "the 82576 that QEMU (8.2.2) emulates" three times (T3) | Say it fully in the test paragraph only. Use "the emulated 82576" in the other two places.
- REPORT.txt, "I wrote this report, the scripts and the patches with AI assistance." contradicts the patches' "AI tools wrote the code" and understates the AI's part (T7) | Change it to: "AI tools wrote this report, the scripts and the patches. The cover letter names the models."
- REPORT.txt, "Hello Tony, hello Przemek,\n\nthis mail has" (T5) | Change it to "Hi Tony, hi Przemek," and start the next line with a capital: "This mail has...".
- `<PROOF_URL>` is still literal in the cover letter | The temporary section already tells the reporter to fill it in. The judge should also check the mbox right before sending that no `<PROOF_URL>` or `<MESSAGE-ID>` is left.
- Patch 2's I350 log link sits below `---`, so it never reaches git | The link is fine there; don't promote it to `Closes:`, because it isn't a report of this bug. Optionally add a lore.kernel.org copy of the same message next to the pipermail link, since netdev prefers lore links.

CHOICE: Keep B2, the reuse rule in igb_mac_entry_can_be_used() with the queue as a new argument, rather than refusing duplicate addresses (B1 and B3).
- It restores what the code did before 872f923c5b38, in the function that decides reuse.
- It agrees with igb_del_mac_filter_flags() and igb_available_rars(), which already treat an entry as one queue's, and with ixgbe_add_mac_filter(), which never reuses an in-use entry.
- No i210 path changes, and it adds no new policy to a fix for net.
- Refusing duplicates would break two VFs of one port in a bond, and a VF could get around it by setting the address as its own MAC.

Other trade-offs, where the maintainers would choose the series' side:
- Three patches with one Fixes tag each, not one patch: there are three separate stable ranges, and Intel sends igb fixes this way.
- Clearing a VF's filters on reset, as ixgbe_vf_reset_event() does: a VF whose trust was revoked loses filters it can't re-add. Ixgbe already behaves this way, and question 2 puts that to Intel. The expected answer is "yes, match ixgbe".
- A forward declaration rather than moving code: it gives the smallest diff for net and stable. igb_del_mac_filter() is defined after igb_vf_reset(), so moving the helper would need a declaration anyway.
- One helper instead of a copied loop: it avoids duplicated logic, and that is the reason for the 50-line diff.
- Reproducer sent privately, and security@kernel.org in Cc only on that mail: this matches security-bugs.rst ("two or fewer maintainers among the recipients", "Never Cc: the security list on a message sent to a public list").
- No Cc: stable trailer in an unsigned RFC: the maintainer adds it when taking the series over.

The code is correct on every path I traced:
- The delete path matches by queue, so the PF's entry survives a VF's removal.
- An entry with the DEFAULT flag is restored on delete.
- Steering is checked on both sides of the new condition.
- Bisect builds pass with W=1 after each patch.

The commit messages meet maintainer-netdev.rst's "how discovered, validated, tested, on which HW" requirement.

VERDICT: ready after the non-blocking changes
