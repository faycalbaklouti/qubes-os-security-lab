REPLACE "the PF resets the VLAN and multicast filters of the VF" WITH "the PF resets the VF's VLAN and multicast filters" because the possessive makes filter ownership clearer.
REPLACE "They also keep their slots in the list that all VFs share." WITH "They still occupy slots in the list shared by all VFs." because this states the resource cost more directly.
REPLACE "igbvf adds its filters again each time it comes up, as it does for its" WITH "Each time igbvf comes up, it restores these filters and its" because both types of filter follow the same lifecycle.
REPLACE "Such a VF can still hold filters that it added while it was" WITH "The VF can still hold filters it added while" because the preceding sentence already identifies the VF.
REPLACE "A filter that a VF had added stayed" WITH "A filter the VF added stayed" because the sequence is already clear.
REPLACE "With this patch the filters were gone in each case" WITH "The patch cleared the filters in each case" because the active verb states the same test result more directly.
