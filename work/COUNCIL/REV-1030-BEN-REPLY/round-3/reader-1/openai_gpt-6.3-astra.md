1. This explains why an immutable file in the dom0 home directory matters during backup but not restore. GNU tar doesn't preserve the immutable flag, so restore changes ownership only on copies without that flag.

2. Backup attempts to change ownership of immutable files in the live dom0 home directory. The exact failure and its effect on users are not stated.

3. Not stated.

4. The reply explains why backup and restore differ, but not why a particular fix was chosen.

5. I’d check how backup handles a failed ownership change, whether it leaves the original file untouched, and whether ordinary files still get the intended ownership.

6. “Written with AI assistance (code check and reply by Claude Opus 5.5, reviewed by GPT 6.3 Astra).”

7. There’s no “Testing and verification” section in this reply. I’d open the linked log to confirm that the original has the immutable flag and the restored copy doesn't.
