BLOCKING: none

NON-BLOCKING:
- README Limits, KSM sentence: "each of the six dom0 scripts logged `ksm_run=0` when it started" | No change needed. All twelve logs (01-vfs, 02-backup, run-stock, install-pr, run-pr, install-pr-fix9963, run-pr-fix9963, install-pr-check, run-pr-check, run-dom0-sets-feature, install-stock, 99-cleanup) show `ksm_run=0` on line 2, all under the same dom0 boot_id 8d4cba93…. `lib.sh` `ids()` prints this line. The four scripts in the inputs (01, 02, 03, 04) call `ids` on line 5, 6 or 7. 05 and 99 are not in the inputs, but their logs carry the same header. "Six" matches the six numbered scripts in the run block under "Running it". style-check flags nothing on that line, and the sentence answers the round-8 S2 point without going further.
- Models used line ending "text by Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1" | No change needed. It follows the standing rule that names the model that actually wrote, fallbacks included. The change is limited to the text step, which is the only step this session did. The only style-check WARN is S6 on this line, and the line's form is mandatory. One check for the judge: the claim that the round-8 session ran on `claude-fable-5-1` comes only from RESPONSES-round-8.md. Confirm it against the lane's transcript model mix before posting.
- The same disclosure discipline applies to comment.md | Nothing to do. comment.md still hashes to sha256 8c225841…, so Fable 5.1 didn't write any of it and its disclosure shouldn't name Fable 5.1.

CHOICE: n/a. Both changes are fixes, not options. One top-level comment (choice A) was already confirmed in round 8.

VERDICT: ready
