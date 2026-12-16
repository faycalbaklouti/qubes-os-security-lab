# Round 1 responses (plan), QubesOS/qubes-issues#11381, author claude-opus-5-5

BLOCKING
1. Trace placement: accepted. Choice is B with the fold under Additional information; Actual keeps the command failure and its error line visible; the eight-line threshold is dropped.
2. Expected contradicting "listed": accepted. FACTS.md Expected now reads "the command lists the webcams; an entry with an invalid parent is still listed, and qubesd only logs a warning" (that is what the fix run shows: the device is listed, with a warning).
3. Missing limitation: accepted. FACTS.md now asks for one line: the test covered listing only, without a real webcam or an attach.

NON-BLOCKING
- Title: accepted in part: "qvm-device webcam list fails on a malformed webcam entry [bug:low]".
- "dom0s with ... installed": accepted: "systems with qubes-video-companion-dom0 installed in dom0".
- Steps: accepted: one action each, which terminal, root where needed, roles instead of lab names.
- Other two inputs: accepted: one sentence naming them, exception names and counts stay on the proof page.
- Dropping the container fold: agreed, no change.
- "None of the four grounds holds": accepted; the plan's wording overstated it. Reason now: the shown effect is a failed listing, denial of service only, which the project doesn't classify as security. No security text in the issue.
- "No human issue uses folds": accepted; dropped.
- Cut-only too restrictive: accepted; the prose round is read for facts as well, within three rounds; D6 runs last; disclosure sentence says AI ran the test and wrote it, no manual check. Edit history checked: no comments, nothing quoted.
