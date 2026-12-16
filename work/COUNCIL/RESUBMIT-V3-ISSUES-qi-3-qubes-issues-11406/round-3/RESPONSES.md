# Responses: RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11406, round 3 (prose)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (cut pass and reader test). Result: clean, 0 open reader points.
Written 16 Dec 2026 after the pre-judge hold, from the round's cut list and a diff of this round's cut text against the held body.

## Cuts (6 applied by the tool)

1. REPLACE "that has a USB drive or a second disk attached" WITH "with a USB drive or second disk attached" - accepted.
2. DELETE ", for example to reinstall after a compromise" - accepted. This also keeps the body off marmarek's last point in the thread (13 Dec, firmware persistence after a compromise), which the body doesn't answer or argue.
3. REPLACE "I reproduced this in KVM: the official ISO" WITH "In KVM, the official ISO" - rejected, as in round 2: the what-was-shown ground must read as a demonstration (D4.1), and `style-check` FAILed security-grounds on the cut text.
4. REPLACE "adds a visible" WITH "adds a" - accepted, with the article corrected to "an" before "OEM installation" (grammar only).
5. REPLACE the two `OEMDRV` sentences WITH "Anaconda uses `OEMDRV` without a menu entry or any indication in GRUB or the installer." - accepted.
6. REPLACE the run-prefix note WITH "Markers omit the run prefix. Full log on the proof page." - accepted.

## Reader

The reader restated the lead and the impact (scripts or unsigned driver updates run as root without warning if the disk stays connected during installation; shown in the installer under KVM, not tested in the installed dom0) with no open point.

## Changes after this round, not from the council

- The proof permalink moved from tracker commit e970615b to c5160c9d (the pipeline's models step added the per-step model list to the same proof page). No prose changed.

## Outcome

The held body is this round's cut text with the restoration in point 3, the article fix in point 4 and the permalink update. The new title (title.txt) was in no round. council.py refuses a round 4 without an orchestrator grant (`GRANT-ROUND-4`), so the title round waits on that decision; see the queue item's notes.
