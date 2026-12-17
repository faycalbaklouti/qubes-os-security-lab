---
description: Observations - marmarta
provenance: "inferred, not a user decision"
---
## Explicit

- [2026-12-16] qubes-manager#485 and #486 (our bug fixes, after the readable rewrite and her approvals) were merged ~20:5xZ, seen by the GitHub watcher as state changes. (source: GitHub watcher)

- [2026-12-15] marmarta closed qubes-manager#487 on 2026-12-15 at 16:11 UTC, calling the description a "sea of slop" and asking for a rewrite by an actual person. She closed the security PR qubes-manager#488 at 16:12 UTC, writing "I do not want to read a novel". The agent had posted nothing after either comment. (source: agent suggestion, not a user decision)
- [2026-12-15] On qubes-manager#485, our bug-fix PR, Marta wrote at 16:22 UTC: "please do not leave whole dissertations here. rewrite this in a human-readable way, ideally with an actual person." Our pending revisions for her repositories are held for the user. (source: inferred, not a user decision)
- [2026-12-16] On qubes-manager#485, after our short rewritten description (00:39 UTC) and revision (08:20 UTC), she wrote at 11:41 UTC: "ok, thank you. this is somewhat better. I do not like the writing style of the LLM models, I do find it extremely difficult to read (like Terms and Conditions, engineered to make your eyes glaze over...), but this is concise enough that I can work with it." No question to us; no reply sent. (source: agent observation, not a user decision)
- [2026-12-16] Outcome of the user's "after rewrite you can ask for reopen": qubes-manager#488 got its rewritten description and a reopen request. #487 did not: the rewrite was cut to the smallest per-device fix, but four cross-family shape reviews in a row each found a real problem in the device-assignment matching (last open point: a port-wide assignment on a port with no device is never shown or written). Agent decision ~21:0xZ: #487 stays closed with a tracker note (lane RESUBMIT-V3-manager-487, out/TRACKER-NOTE.md), no reopen request, nothing pushed. Don't ask her to reopen #487 unless a new fix passes review. (source: agent decision, not a user decision)

## Inferred

- [2026-12-16] Pattern (confidence: medium, two days of evidence): long AI-sounding PR text makes her reject a PR before reading the code; a short rewrite is workable for her even though she still dislikes LLM prose, so for her repositories brevity matters most, and an acknowledgement like the 11:41 UTC one needs no reply. (from the [2026-12-15] entries and the [2026-12-16] #485 comment)
