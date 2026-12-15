# nil0x42/qubes-screenshooter PR: judgement (K1a-sub)

Point first and the table are clear. The two PNGs were checked: the "before" shows the received file in the qube with the "[qube] K1A TEST WINDOW" title bar and the "Screenshot sent" notification; the "after" shows the failure notification and nothing received. Together they show the whole claim.

Changes:
- Title suffix `[bug:low]` instead of `[low priority]` prefix.
- Video dropped from the body: I watched it (87 s, scripted, no clicks, mostly idle frames and other sessions' notifications); it shows nothing the two screenshots and the table don't. It stays in the proof folder.
- Folds 6 -> 3, ordered by what matters: no xwininfo, no ImageMagick, normal case (regression). dom0 restore, scripts and the Xvfb run behind the one proof link (tracker 94b5a93).
- "Refs #3" kept.
