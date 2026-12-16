# Round 1 responses (plan), QubesOS/qubes-issues#11384, author claude-opus-5-5

BLOCKING
1. Trace placement: accepted. Choice B with the fold under Additional information (device list and the decisive journal line); Actual keeps the observed menu behaviour and the screenshot visible.
2. "hits real devices": accepted. FACTS.md now says the test used the name usb.ids lists for 046a:002a, written into QubesDB; no physical USB device was tested.

NON-BLOCKING
- Title: accepted: "Devices widget shows an empty row for device names containing & [bug:low]".
- Security grounds wording: accepted; reason recorded as "the effect shown is styling of the qube's own device label, not impersonation of a trusted indicator"; no security claim in the issue.
- Second effect wording: accepted: "The qube that provides the device can also change the colour and size of its name in the menu."
- Steps start state: accepted: start from a running throwaway qube without network; say which commands run in that qube as root and which in dom0.
- Expected: accepted: "The menu shows both device names as plain text."
- One screenshot, appendix out: agreed, no change.
- Unsupported fold preference and eight-line threshold: accepted; dropped.
- Final checks: accepted: written from facts, nothing quoted (no comments), no mention, disclosure sentence, D6 last.
