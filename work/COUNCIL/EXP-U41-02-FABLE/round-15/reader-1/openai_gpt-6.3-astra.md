1. This is a two-patch RFC for how `igb` handles MAC filters requested by virtual functions. One bug lets a guest interrupt traffic to the host or another guest. The other lets a new guest inherit the previous guest's receive filters.

2. A guest with a trusted VF or one whose MAC the host hasn't set can displace the host's receive entry or another VF's extra filter. The original recipient stops receiving those frames. The filters survive a VF reset, so a subsequent guest can receive traffic meant for the previous guest.

3. Patch 1 clears the VF's filters on reset. Patch 2 gives each pool its own entry for a shared MAC address, except when a steering filter is involved. On QEMU, the host receives its frames again, but the guest still receives a copy.

4. Clearing filters on reset follows `ixgbe`. Separate entries restore the behavior before v4.18 without breaking bonds whose VFs share a unicast list. Rejecting duplicate addresses would also leave another way for a VF to use the same address.

5. I'd want confirmation of how real 82576 and I350 hardware handles duplicate entries, and whether continued delivery to both pools is acceptable. I'd also ask about the reset behavior when the host has since assigned a MAC or withdrawn trust. The proof link is still `<PROOF_URL>`, and the RFC needs a human contributor to review it and take responsibility for signing off.

6. I'd have skimmed these sentences:

   - "Models of other families reviewed the patches and the text."
   - "That branch has been rebased since."
   - "On its head, 78bbcc7d51cb, git am applies both patches unchanged."
   - "The igb driver there differs from the tested one only in its AF_XDP zero-copy code, by one memcpy() length."
   - "On 41ffdc2844dc it also built that way under allyesconfig and after patch 1 alone."
   - "After patch 2 a VF gets an entry of its own for an address that another pool uses, as before v4.18."
   - "The emulated 82576 delivers such a frame to both pools."
   - "Written with AI assistance."

   I'd also skim the five `Assisted-by` lines. They interrupt the explanation between the bugs and the proposed fixes.

7. Yes. The before/after table is particularly useful because it shows exactly which delivery behavior remains unchanged. There's no collapsed "Testing and verification" section in this rendering; the results are already visible.
