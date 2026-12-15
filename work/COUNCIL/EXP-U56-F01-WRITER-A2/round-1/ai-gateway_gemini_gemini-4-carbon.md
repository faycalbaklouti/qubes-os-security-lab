BLOCKING: none
NON-BLOCKING:
- In the post-table results paragraph (lines 148-152), "Its handle_eretu_event() matches the one at 63ff34b475b8." sits between "On staging, a build of 3ddf525d3708 failed the one-vCPU test." and "In a two-vCPU variant, where a second vCPU of the same guest spins on a #PF, 3 of 20,000 returns carried that vCPU's address.", breaking thematic progression from the staging build referent so the reader only learns in the following sentence that the 3-of-20,000 count is also a staging result rather than a 4.22.0 result (D0 W7, T2) | Either move the code-comparison sentence about handle_eretu_event() after the staging test results or state in the two-vCPU sentence that this run used the same staging build.
CHOICE: n/a
VERDICT: ready after the non-blocking changes
