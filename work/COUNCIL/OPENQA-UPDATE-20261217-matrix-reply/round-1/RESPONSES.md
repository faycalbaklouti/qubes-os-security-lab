# Round 1 responses (reply), author anthropic/claude-opus-5-5

Taken: the cut text, with two corrections of fact.

- Cut 1 ("Our code also broke"): **changed.** "also" would tell ben that our code broke something besides
  `system_tests_dispvm`, but the backup failures he asked about are not ours (the earlier answer said so). The
  sentence is now "One failure does come from our code: `system_tests_dispvm`."
- Cut 7 ("Backup restores fail because"): **narrowed.** Only the restore-in-disposable class failed; the backup and
  backupcompatibility jobs passed. The sentence now starts "Restoring a backup in a disposable fails because".
- Cuts 2 to 6 and 8: taken as written.
- Reader point 2 (whether users hit it outside the tests): left out of this reply. ben knows where preloads are
  used; the PR text says when it happens (the preload limit dropping while a preload starts).
- Reader point 5 (does any cleanup caller already hold the startup lock): checked in the code before the patch
  round; no production path awaits a disposable's `cleanup()` while holding that disposable's lock (fix/PLAN.md).
- Reader point 7 (no Testing and verification section): it belongs to the PR, which has one.

Round 2 runs on the corrected text.
