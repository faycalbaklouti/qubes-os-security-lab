Form of the text (an edit of our own open issue on QubesOS/qubes-issues, filed with the Bug report (Markdown template); kind sec, priority low (the title tag changes from [bug:mid] to [sec:low] after a kind review)):
- Exactly these six headings, in this order, and no others: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information.
- Expected and Actual are one line each (Actual may add the decisive lines in a code block).
- Additional information points (workaround, cause permalink, fix PR, proof link, related items); it doesn't narrate. One <details><summary>...</summary> fold at its end with the decisive observed lines given below, verbatim. Full logs stay on the proof page.
- The last line of the body is exactly: Written with AI assistance: AI models found the bug, ran the restores on Qubes OS 4.3.2 and wrote this text; no person re-ran them by hand.
- No model names in the body. No @mentions. Don't call anything by internal names (no lab or host names).
- This is a security issue: the Brief summary opens with the four grounds below, before any code name.
- Two open fix PRs of ours carry the explanation: QubesOS/qubes-core-admin-client#543 (removes the tag when the restore ends) and QubesOS/qubes-core-admin#1032 (only dom0 may set or remove backup-restore-* tags). The issue stays short and points to them.

Security grounds (all four, from evidence):
- Attacker: whoever controls the content of a backup that the user restores (an untrusted backup; the restore disposable parses it). Controls: the qubes and their tags listed in the backup.
- Boundary: a restored qube ends up with Admin API rights in dom0 that only the restore disposable should have: `backup-restore-mgmt` selects the rules of 85-admin-backup-restore.policy, such as admin.vm.List for all qubes and admin.vm.Create.*.
- Precondition: the restore runs with `qvm-backup-restore --paranoid-mode`, the mode meant for untrusted backups, which is off by default.
- Shown, on bare-metal Qubes OS 4.3.2 with the stock client 4.3.36: after restoring a backup whose qube carried the tag, the restored qube kept `backup-restore-mgmt` and listed all qubes with admin.vm.List. No other effect was shown.

Facts:
- Mechanism: the restore disposable sets the tags from the backup on the qubes it restores through admin.vm.tag.Set, which the policy allows on every qube tagged backup-restore-in-progress. The Admin API extension protects only created-by-*, guivm-*, audiovm-* and relayvm-* tags. At the end, finalize_tags() removes only backup-restore-in-progress, so the extra tag stays until the next paranoid restore starts.
- Cause pointer: finalize_tags() in qubesadmin/backup/dispvm.py (qubes-core-admin-client).
- Steps (dom0, on a test system; `work` stands for any qube, `store` for a qube that holds the backup file):
  1. qvm-tags work add backup-restore-mgmt
  2. qvm-backup -d store /home/user work   (then qvm-tags work del backup-restore-mgmt)
  3. qvm-backup-restore --paranoid-mode --auto-close -d store /home/user/<backup file>
  4. qvm-tags <restored qube>   and   qvm-run -p <restored qube> 'qrexec-client-vm dom0 admin.vm.List'
- Expected: the restored qube has no backup-restore-* tag, and admin.vm.List from it is refused (`Request refused`).
- Actual (observed): the restored qube keeps backup-restore-mgmt, and admin.vm.List from it lists every qube.
- Affected releases: R4.3 (qubes-core-admin-client 4.3.36); the same code is on main.
- Workaround: after a paranoid restore, remove the tag in dom0: qvm-tags <restored qube> del backup-restore-mgmt (not run as a test; the tag is also cleared when the next paranoid restore starts).
- With PR #543 built into the 4.3.36 client, the same restore leaves no backup-restore-mgmt and admin.vm.List from the restored qube gets `Request refused` (on the proof page; put it under Additional information only as the pointer to the fix).
- Proof page: PROOF_URL
- Decisive lines for the fold (verbatim, stock 4.3.36, from the run log on the proof page; the restored qube is named e2e-l1-bk3 in the log, keep the lines as they are):
```
[14:25:40] [before] tags of restored e2e-l1-bk3: audiovm-dom0 backup-restore-mgmt created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-12 
[14:25:48] [before] from restored e2e-l1-bk3: qrexec-client-vm dom0 admin.vm.List => 0 dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000
debian-13-xfce class=TemplateVM state=Halted uuid=210c636a-66f5-42b6-a41e-29c16fe65 [rc=0]
```
