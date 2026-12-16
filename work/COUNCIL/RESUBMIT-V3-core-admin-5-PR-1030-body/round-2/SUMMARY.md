# Council RESUBMIT-V3-core-admin-5-PR-1030-body, round 2 (prose, QubesOS/qubes-core-admin), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r2.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 40 s |
| reader body-r2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-5-PR-1030-body/round-2/cut-body-r2.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The reporter sets that flag to lock the desktop icon positions." WITH "The reporter uses it to lock desktop icons in place."
- REPLACE "Even requesting a backup summary that includes dom0 transfers ownership of root-owned files in dom0 home to the dom0 user." WITH "Even requesting a backup summary for dom0 gives the dom0 user ownership of root-owned files in dom0 home."
- REPLACE "Drop that chown. qubesd reads dom0 home as root, and restore already gives the restored copies to the dom0 user." WITH "Drop that chown. qubesd reads dom0 home as root."
- REPLACE "but someone who unpacks the archive by hand sees the real owners." WITH "but manual extraction shows the real owners."
- REPLACE "4.3 is also affected, and the fix cherry-picks cleanly onto `release4.3`." WITH "4.3 is affected. The fix cherry-picks cleanly onto `release4.3`."
- REPLACE "I tested on Qubes OS 4.3.2 under QEMU/KVM, not on real hardware, with the signed `qubes-core-dom0` 4.3.53, then 4.3.53 rebuilt with this change, then the signed package again" WITH "On Qubes OS 4.3.2 under QEMU/KVM, not real hardware, I tested signed `qubes-core-dom0` 4.3.53, the same version rebuilt with this change, then the signed package again"
- REPLACE "With the signed package, the backup with an immutable file exits 1 and the root-owned files change owner." WITH "With the signed package, backing up an immutable file exits 1 and root-owned files change owner."
- REPLACE "I didn't test a backup to a qube with dom0 included or a restore through the wizard, and the branch itself only got lint and unit tests." WITH "I didn't test backing up dom0 to a qube or restoring through the wizard. The branch got only lint and unit tests."

### Reader

1. Backing up dom0 fails when its home directory contains an immutable file. The proposed fix removes an unnecessary ownership change that also modifies files when the user merely requests a backup summary.

2. Users with immutable files in dom0 home, including the reporter who uses one to lock desktop icons in place, cannot back up dom0. The command line reports an empty response and the wizard reports insufficient permissions. Even requesting a summary changes the ownership of root-owned files in the user's home directory.

3. It removes the recursive `chown` before backup. The archive preserves the original ownership, while `qvm-backup-restore` still gives the restored directory to the dom0 user.

4. qubesd already reads dom0 home as root, so it doesn't need to change ownership to read the files.

5. I'd check why the `chown` was originally added, whether the backup includes root-owned files with restrictive permissions, and what ownership those files have after a normal restore. I'd also check that requesting a summary leaves ownership untouched.

6. “The reporter uses it to lock desktop icons in place.”

   “4.3 is affected.”

   “The fix cherry-picks cleanly onto `release4.3`.”

   “Written with AI assistance: a user reported the bug, and AI models wrote the patch and this text and ran the tests on a Qubes OS 4.3.2 test system, with no check by hand.”

7. Yes. I'd want to see whether the tests covered an actual backup and restore, including file ownership and contents, or just the previously failing summary request.
