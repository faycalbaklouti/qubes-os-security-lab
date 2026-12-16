# RESPONSES, body round 1 (prose, cut-only), author Claude Opus 5.5

The body is the cut text `cut-body.md`, with all 7 cuts taken as given. The title is `cut-title.txt`, with no cuts.

After the cut:
- Deleted the sentence "`tests/tests-salt-call` already notes that direct module calls don't support test mode." The reader quoted it in answer 6 as skimmable, and it holds no required fact (it is evidence for the direct-call limit, which the next sentence states).
- Stripped the trailing space after "assign or unassign devices.". No words changed.
- Kept the AI disclosure sentence, which the reader also quoted (it always stays).
- Restored nothing. The deleted sentence "The functions for services, features, tags and firewall rules already work this way." is a design reason, not a required fact. It stays in the commit message as "as the other functions in this file already do".

Reader points: none open. Answer 5 asks whether the predictions match a real run. The patched fold shows the dry-run predictions and the real application of the same states. Answer 7 asks how the qube state was checked. The stock fold says the qube was reset before each run, and the proof page says its state was read back with qubesadmin after each run.
