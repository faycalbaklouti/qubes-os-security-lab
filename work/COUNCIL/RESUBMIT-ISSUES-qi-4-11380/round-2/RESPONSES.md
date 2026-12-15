# Responses to round 2, RESUBMIT-ISSUES-qi-4-11380 (QubesOS/qubes-issues#11380)

Answers and the round-3 text by Claude Opus 5.5 (15 Dec). Valid critiques: GPT 6.3 Astra, Gemini 4 Neon. Gemini 4 Carbon timed out and isn't counted or named.

## Blocking points

GPT 6.3 Astra: the steps left a permanent webcam authorization in dom0. Fixed. Step 2 says "with a new policy file", and step 4 removes both test files, the policy file in dom0 and `/tmp/video` in `viewer` (that run wrote about 1 GiB).

Gemini 4 Neon: the "test record" link pointed at the README, which doesn't link the script and the log. Fixed. The test-record link now goes to the proof folder at the same commit, so the file list shows. The fold links `t48.sh` and `t48.log` directly at that commit, and `t48.log` has the release-line package version, 4.3.2-1.

## Non-blocking points

GPT 6.3 Astra:
- Release line form. Not changed: `R4.3` plus the tested point release and package, the form templates.md gives.
- Summary policy sentence. Fixed: "The qrexec policy must still allow the call. For `sys-usb`, the default policy asks the user first."
- Reproduction details. Kept, and the cleanup step is added.
- Actual wording. Fixed: "`timeout` ended it after 10 s with exit status 124, and the calling qube got 1,073,733,632 bytes of video."
- Cause sentence. Fixed: "The sender reports the unsupported port but goes on streaming."
- Link the script and the log from the fold. Done.
- Refresh the saved check. Done.

Gemini 4 Neon:
- Imperative step 1. Fixed: "run `sudo modprobe vivid n_devs=1 node_types=0x1` in `webcam` to get a virtual one."
- "receiving ... had received". Fixed, see above.
- Three identifiers in the fold's first sentence. Fixed: two sentences, and the stock build is described in words.
- "In the code," and the repeated release. Fixed: both are gone from Additional information.
- Stale style-check record. Refreshed.

## Choice

Both critics chose B. Kept.

Model line: both valid critics of this round are already named.
