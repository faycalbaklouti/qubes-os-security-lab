# REPLY-8867 investigation notes (2026-12-14 ~04:10Z)

Thread re-read live at 04:02Z: 6 comments, last emanruse 2026-12-13T14:39:17Z. No linked PR (timeline checked).
qubes-core-admin origin/main e4f81ba169bc5cd467c26ab9cf7f2970497a07af (2026-12-14 03:30Z).
qubes-core-admin-client origin/main 9bd168a0688eb48ff711a45994b393adcb1d9945.

## Backup side (qubes-core-admin qubes/backup.py at e4f81ba1)
- get_files_to_backup(), called from Backup.__init__ (so for admin.backup.Info AND admin.backup.Execute):
  lines 462-465: comment + subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir]).
- dom0 home archived by: tar -Pc --sparse -C /home --xform=s:^user:dom0-home/\0: user  (no --dereference for dom0-home),
  started by qubesd via asyncio.create_subprocess_exec (lines 711-758). qubesd.service has no User= -> runs as root,
  so tar reads root-owned files itself. The tar records real uid/gid of each file.
- unit test api_admin.py test_613 mocks subprocess.check_call and asserts it is called once when dom0 is included
  (it exists to keep the real chown from running in unit tests).

## Restore side (qubes-core-admin-client qubesadmin/backup/restore.py at 9bd168a0)
- dom0-home inner archive is piped through cat (or the decompressor) to _handle_dom0 (lines 1920-1942):
  mkdir ~/home-restore-<date>; tar -C ~/home-restore-<date> -x (runs as whoever runs qvm-backup-restore, normally user);
  then subprocess.call(['sudo','chown','-R', local_user, ~/home-restore-<date>]), error only logged.
- A non-root tar can't create root-owned files; a root tar gets fixed by that chown. So restored files end up owned by
  the user whatever the archive says.

## History
- b771cb9f (2012-05-01, Marek) "dom0/qvm-backup: chown user dir before backup (#492)" in dom0/qvm-core/qubesutils.py.
  qubes-issues#492 (joanna, 2012): ".bash_history is owned by root in Dom0 user's home, because of frequent use of
  sudo bash... Probably the best way to handle this is to run copying as sudo root." Marek (28 Apr 2012): "Perhaps
  better idea is to chown all files in user home to this user? ... This will prevent similar problem on restore."
  At that time qvm-backup ran as the dom0 user, so its tar could not read root-only files.
- 52dbedaa (2013-02-27, Marek) "dom0/backup-restore: chown dom0 home after restore": "It can happen that backup was done
  as different user (in terms of UID) than on restore system. Correct this by chown." Carried into qubesadmin in
  268a345 (2017-07-14) and d8af76e (2017-07-20).
- 3fb07543 (2016-03-14) / e0686e1e (2016-03-10) carried the backup chown into core3, where backup runs in qubesd (root).
- 853531e2 (2024-11-20, fepitre) only reformatted the line (black).
