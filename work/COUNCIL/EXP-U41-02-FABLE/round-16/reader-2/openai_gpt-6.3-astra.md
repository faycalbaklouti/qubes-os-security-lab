1. The `igb` driver leaves extra unicast MAC filters in place when a VF resets. A guest assigned that VF can receive traffic intended for its previous owner. The patch clears those filters on reset.

2. The next guest assigned the VF receives frames for MAC addresses it never requested. Other VFs also lose access to the filter slots that remain occupied.

3. It extracts the existing filter removal code into `igb_clear_vf_mac_filters()` and calls it both on VF reset and when a VF explicitly requests that its filters be cleared.

4. Reset already clears the VF's VLAN and multicast filters. This brings unicast filters into line with those and follows the `ixgbe` precedent. `igbvf` reapplies its filters when it comes back up.

5. I'd want confirmation on physical hardware that the reset clears only the affected VF's extra filters, preserves its host-assigned MAC and leaves other VFs working. I'd also check that the changed behavior for VFs whose trust was revoked is intentional. Someone must review and take responsibility for the unsigned patch before submission.

6. I skimmed or would have skipped these sentences:
   - “An AI code review found this.”
   - “AI tools wrote this patch, the test scripts and this message, and ran the tests.”
   - “AI agents wrote this patch, its message and the test scripts, and ran the tests.”
   - “Models of other families reviewed the patch and the message.”
   - “Models used: patch, test scripts and test runs by Claude Fable 5.2.”
   - “Models used: message, test runs and rebase by Claude Opus 5.5.”
   - “Models used: review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section to open. The test results are already visible. I'd open one if it contained the before-and-after evidence for guest reassignment and filter restoration, particularly results from physical hardware.
