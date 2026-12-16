# Council RESUBMIT-V3-core-admin-5-PR-1030-body, round 1 (prose, QubesOS/qubes-core-admin), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 29 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-5-PR-1030-body/round-1/cut-body-r1.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A backup that includes dom0 fails when a file in dom0 home is immutable." WITH "Backing up dom0 fails if its home directory contains an immutable file."
- REPLACE "Even asking for a backup summary with dom0 included changes the owner of root-owned files in dom0 home to the dom0 user." WITH "Even requesting a backup summary that includes dom0 transfers ownership of root-owned files in dom0 home to the dom0 user."
- REPLACE "Before qubesd reads dom0 home, it runs `sudo chown -R <user> <home>`, and chown fails on an immutable file. Remove that chown." WITH "Before reading dom0 home, qubesd runs `sudo chown -R <user> <home>`, which fails on immutable files."
- REPLACE "qubesd reads dom0 home as root, and restore already gives the restored copies to the dom0 user." WITH "qubesd reads dom0 home as root."
- DELETE "One behaviour changes."
- REPLACE "The archive now stores root-owned files of dom0 home with their real owner." WITH "The archive now preserves root ownership of files in dom0 home."
- REPLACE "4.3 is affected too, and the fix commit cherry-picks onto `release4.3` without a conflict." WITH "4.3 is also affected, and the fix cherry-picks cleanly onto `release4.3`."
- REPLACE "I tested on Qubes OS 4.3.2 in a QEMU/KVM guest, not on real hardware." WITH "I tested Qubes OS 4.3.2 under QEMU/KVM, not on real hardware."

### Reader

1. Backing up dom0 shouldn't change who owns files in the user's home directory. The PR removes an unnecessary ownership change that also prevents backups when a file is immutable.

2. Users with immutable files in their dom0 home can't back it up. Even users without immutable files can lose root ownership of files just by requesting a backup summary.

3. My reading is that it drops the recursive `chown`, though the text never explicitly says so. The archive preserves original ownership, while `qvm-backup-restore` still gives the restored directory to the dom0 user.

4. qubesd already reads the directory as root, so it doesn't need to take ownership of the files first.

5. I'd check that requesting a summary leaves ownership untouched, that the backup includes root-owned files, and that an ordinary restore still gives the user access to the restored files. I'd also ask whether the original `chown` served any purpose beyond read access.

6. I skimmed these sentences:
   - “The reporter sets that flag to lock the desktop icon positions.”
   - “4.3 is also affected, and the fix cherry-picks cleanly onto `release4.3`.”
   - “Written with AI assistance: a user reported the bug, and AI models wrote the patch and this text and ran the tests on a Qubes OS 4.3.2 test system, with no check by hand.”

7. Yes. The trace headings suggest the immutable-file failure was tested before and after. I'd open the testing section to see whether the ownership and restore behavior were also verified.
