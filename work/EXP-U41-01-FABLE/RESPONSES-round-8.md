# Round 8: answers to every point

Written by Claude Fable 5.1 on 15 Dec 2026. This session runs on `claude-fable-5-1`: the lane runner's writer gate mapped the lane's Claude Fable 5.2 to it after five attempts on 5.2 ended in provider errors.

Result: clean. GPT 6.3 Astra and Gemini 4 Neon had no blocking point and answered "ready". The Claude Fable 5.2 slot and the spare Gemini 4 Carbon slot failed with empty answers, so the round has two valid critiques from two families other than the author's. No critic asked for a change to `comment.md`, which stays byte for byte the round-5 to round-8 artifact. Both critics suggested the same polish of one README sentence, and I made it.

## GPT 6.3 Astra

- README line 3, keep both sentences and the tested commit. **Kept.**
- README line 138, S2: the subject "the header that each dom0 script prints at its start" is too long. **Fixed:** "KSM was off in dom0: each of the six dom0 scripts logged `ksm_run=0` when it started." The six numbered scripts (01-vfs, 02-backup, 03-run, 04-install, 05-dom0-sets-feature, 99-cleanup) print that header through `lib.sh`, and `grep -l ksm_run=0 live/*.log` matches all twelve logs, on line 2 of each. I didn't take the words "Each dom0 script" because Gemini's point below shows they could be read to include `lib.sh` and `mkdisp.py`, which have no log of their own.
- README line 138 and `kvm-host-ksm.log`: keep the host reading as "after the runs" and keep the boot ID in the linked log, because neither reading shows the host setting during the runs. **Kept** as it was.

## Gemini 4 Neon

- The same S2 point on README line 138, marked optional. **Fixed** as above.
- Choice A (one top-level comment) confirmed. No change.

## Changes after round 8

- `README.md`: the one sentence above, and the `Models used:` line now ends "text by Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1", because this session changed a sentence of it.
- `comment.md`: unchanged.
- Round 9 judges only these two changes.
