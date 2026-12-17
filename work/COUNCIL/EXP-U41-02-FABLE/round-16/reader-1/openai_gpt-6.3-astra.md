1. This series fixes two problems with how igb manages extra MAC filters for SR-IOV VFs. A VF can divert traffic from the PF or another VF, and its filters survive reset and reassignment to another guest.

2. A guest with a trusted VF or one whose MAC the host hasn't set can stop the host from receiving frames addressed to its own MAC. Another VF's extra filters are also affected. A subsequent guest can receive traffic intended for the previous guest. The default VF configuration meets the first condition.

3. Patch 1 removes a VF's filters on reset. Patch 2 gives each pool its own receive address entry for a shared MAC, except when a steering filter is involved. It restores delivery to the PF but doesn't prevent the guest from receiving the same frames on the emulated hardware.

4. Reset cleanup follows ixgbe. Separate entries restore the behavior before v4.18 and allow bonded VFs to share a unicast list. Rejecting duplicate addresses would break that use case.

5. I'd want confirmation of how real 82576 and I350 hardware handles duplicate entries, and whether losing filters on reset is acceptable for a VF whose host assigned its MAC. I'd also want the five known failures clearly distinguished from regressions, a working proof link in place of `<PROOF_URL>`, and someone to review and sign off on the series.

6. I'd have skimmed or skipped these sentences:

   > Models of other families reviewed the patches and the text.

   > That branch has been rebased since.

   > On its head, 78bbcc7d51cb, git am applies both patches unchanged.

   > The igb driver there differs from the tested one only in its AF_XDP zero-copy code, by one memcpy() length.

   > After patch 2 a VF gets an entry of its own for an address that another pool uses, as before v4.18.

   > The emulated 82576 delivers such a frame to both pools.

   > Written with AI assistance.

7. There's no collapsed “Testing and verification” section in this cover letter. I'd open one if present, particularly to check the duplicate-address behavior and the five persistent failures. The visible before/after table already makes the scope of the fix clear.
