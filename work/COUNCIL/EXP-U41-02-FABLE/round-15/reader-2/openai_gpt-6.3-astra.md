1. The `igb` driver leaves extra unicast MAC filters in place when a virtual function (VF) resets. The patch clears them so the next driver or guest assigned that VF doesn't inherit the previous driver's receive filters.

2. A guest assigned a previously used VF can receive frames intended for the previous guest. Stale filters also consume slots shared by all VFs. A VF can retain filters that the host's current policy would prevent it from adding.

3. The patch moves the existing filter removal code into a helper and calls it from both the VF reset path and the explicit filter clearing request.

4. Reset already clears VLAN and multicast filters. Clearing extra unicast filters there follows the precedent in `ixgbe`, and `igbvf` restores the filters it needs when it comes back up. Reusing the existing removal code keeps both paths consistent.

5. I'd check that resetting one VF preserves its primary MAC and other VFs' filters, that the filter list is safe to traverse from the reset path, and that normal operation resumes after reset. I'd also want confirmation on physical hardware and a contributor who can review and sign off on the patch.

6. I would have skimmed these sentences:

   - “An AI code review found this.”
   - “AI tools wrote this patch, the test scripts and this message, and ran the tests.”
   - “AI agents wrote this patch, its message and the test scripts, and ran the tests.”
   - “Models of other families reviewed the patch and the message.”
   - “Models used: patch, test scripts and test runs by Claude Fable 5.2.”
   - “Models used: message, test runs and rebase by Claude Opus 5.5.”
   - “Models used: review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.”
   - “Written with AI assistance.”

7. There is no collapsed “Testing and verification” section in this rendering. I read the inline testing paragraph. If it were collapsed, I'd open it to see whether the tests demonstrated delivery to the next guest, whether normal filter restoration still worked, and whether the results came from emulation or physical hardware.
