BLOCKING:
- “within 2.4 seconds” (W8, T7, D6.9) | `proof-README.md:8,17` reports 2.42 seconds between the first and last of the 262 packets. Rounding to 2.4 is reasonable, but “within” makes it an upper bound the measurement exceeds. [SECURITY-WRITING.md §4](../inputs/prose/SECURITY-WRITING.md) calls for precise limits on demonstrated results. | Replace “within 2.4 seconds” with “over 2.42 seconds”.

NON-BLOCKING: none

CHOICE: Keep the matched comparison rather than the range across different cases. `proof-README.md:8,107` confirms the 2.5-second delay, 262 packets, and zero blocked packets in five repetitions with a 0.1-second delay. The release and package answer the reopening request; the distinction between atomic replacement and interface timing answers the member’s objection. Both preconditions are supported by F2-2, F2-4 and F2-5. Keep the single PR reference for the limits and logs rather than duplicating them, and retain the disclosure. See [ISSUES.md §§4, 6–7](../inputs/prose/ISSUES.md) and [PRS.md §§5, 7](../inputs/prose/PRS.md).

VERDICT: blocks submission
