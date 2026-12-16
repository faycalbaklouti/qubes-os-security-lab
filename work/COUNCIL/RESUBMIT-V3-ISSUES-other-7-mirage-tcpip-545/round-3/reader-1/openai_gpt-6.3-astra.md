1. The IPv6 stack raises an exception instead of dropping certain malformed packets. A harness reproduces the problem in `Ndpv6.handle`, but the effect on a running unikernel hasn't been tested.

2. IPv6-enabled unikernels receiving these packets pass an `Invalid_argument` exception back to the network driver. The Xen driver likely logs an error for each packet. The effect on other drivers is unknown.

3. Not stated. This is a bug report, with no proposed patch.

4. Not stated. The expected behavior is to drop malformed packets consistently with the rest of the stack.

5. I'd check whether all six cases are covered by regression tests, whether valid packets still work, and whether the receive loop continues processing traffic after a malformed packet.

6. I skimmed these sentences:
   - “Any such packet reaching an IPv6-enabled unikernel's interface triggers this.”
   - “I checked main at 6147c0c, not older releases.”
   - “Written with AI assistance: AI models found the bug, wrote and ran the harness and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Harness output on main” to check the exceptions and the valid echo request result.
