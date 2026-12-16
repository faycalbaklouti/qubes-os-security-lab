# Round 1 responses (plan), QubesOS/qubes-issues#11380, author claude-opus-5-5

BLOCKING
1. Trace placement: accepted. Choice B, one fold under Additional information, result visible in Actual.
2. "The default policy asks first": accepted. The test used an explicit allow policy; the issue now says only that, and doesn't describe the default policy.
3. Steps ambiguity: accepted. Steps name the two test qubes, the vivid virtual webcam, where each command runs, and end with removing the temporary policy; "no physical webcam was tested" is a stated limitation.

NON-BLOCKING
- Title: accepted: "Qubes Video Companion streams video for an unsupported webcam port [bug:low]".
- Security wording: accepted; reason now "the test showed no access beyond what the policy allowed"; no security text.
- Expected: accepted: "the sender rejects the unsupported port without sending video"; patched exit status moved to evidence.
- 124 vs failure: accepted: "the receiver got 1,073,733,632 bytes before timeout stopped the call after 10 seconds".
- Headings, release, roles, unrelated material out: agreed.
- Unlinked chat inference: accepted; not used as evidence.
- Edit in place, disclosure, D6: agreed; no comments exist, nothing quoted.
