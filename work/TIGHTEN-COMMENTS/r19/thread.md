# Thread https://github.com/QubesOS/qubes-issues/issues/8867 as read on 2026-12-14T15:51Z (GitHub API)

Issue "dom0 backup doesn't work if there are files with immutable attribute" by emanruse, open, created 2024-01-15T10:48:54Z, last update 2026-12-14T08:15:22Z. Labels: C: core, P: default, needs diagnosis, pr submitted, affects-4.1, affects-4.2, affects-4.3.

## Opening text by emanruse

### Qubes OS release

4.2.0 (also noticed in 4.1.2)



### Brief summary

Attempt to backup dom0 if the filesystem contains files with immutable attributes fails.



### Steps to reproduce

1. Because of [XFCE icons not preserving desktop positions](https://forum.qubes-os.org/t/xfce-desktop-icon-positions-not-remembered-after-reboot/21197/), based on [this workaround](https://askubuntu.com/questions/95104/how-to-lock-desktop-icons-on-xfce/103089):

```
user@dom0:~ > sudo chattr +i /home/user/.config/xfce4/desktop/icons.screen0-*
```

2. Try to backup dom0



### Expected behavior

Backup should work.



### Actual behavior

The backup tool shows a message:

```
Failed to get backup summary: insufficient permissions
```

Reverting the attributes of the same files (`chattr -i`) makes backup possible.

## comment 4763670315 by github-actions[bot], 2026-06-21T23:49:05Z, edited 2026-09-22T05:51:41Z

(bot comment, omitted)

## comment 5758994643 by rustybird, 2026-09-21T10:26:44Z

Affects R4.3

## comment 7659663119 by faycalbaklouti (ours), 2026-12-12T20:53:52Z

A dom0 backup fails if any file in the dom0 home directory is immutable (`chattr +i`). Backup runs `chown -R` on the home directory first, and `chown -R` exits with an error on an immutable file even when that file already has the right owner. `tar` runs as root and could still read the file, so the backup itself would work.

The call is in `Backup.__init__` in `qubes/backup.py` (`main` line 465, `release4.3` line 472): `subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])` whenever dom0 is included. It runs for both `admin.backup.Info` and `admin.backup.Execute`. `CalledProcessError` isn't a `QubesException`, so `qubesd` logs it as an unhandled exception and closes the connection (`qubes/api/__init__.py:518-541`). The client turns the empty reply into `QubesDaemonAccessError`, and `qubesmanager/backup.py` (`main` lines 419-421) shows that as "insufficient permissions". That's why the error message doesn't point at the real cause.

I found this by reading `qubes-core-admin` and `qubes-manager` (`main` and `release4.3`). I also confirmed that `chown -R` fails this way on ext4 with a `chattr +i` file. I didn't run a backup in a live dom0. One fix is to log a warning when `chown -R` fails and carry on, as `qubesadmin/backup/restore.py:1939-1942` already does for `chown` errors during restore. Note that `tar` doesn't keep the immutable flag, so a restored file won't be immutable. I can send a PR if you want that behaviour.

Written with AI assistance.

## comment 7672282903 by ben-grande, 2026-12-13T12:35:02Z

https://github.com/QubesOS/qubes-core-admin/blob/d6f47cb426bfe65aff8cc444d37cde7e147d5c3d/qubes/backup.py#L465

```
commit e0686e1e02a6362df7cd509283b8548fe573a415
Author: Marek Marczykowski-Górecki <marmarek@invisiblethingslab.com>
Date:   Thu Mar 10 11:22:52 2016 +0100

    backup: initial conversion to core3 API
```

The change is old, preceding core3, it might not hold true anymore (famous last words). Can you create a test that would fail if the file is root owned in dom0 user's home dir, and backup creation or restoration would fail?

Another option would be to save a list of files with immutable permissions, remove it, chown it, restore immutable permissions. Most people use immutable to preserve contents, not ownership.

## comment 7673053412 by rustybird, 2026-12-13T13:21:17Z, edited 2026-12-13T13:24:13Z

Is it even necessary to clobber the ownership of the actual files at all? Maybe just change `tar` to `[sudo] tar --owner=...` somewhere

## comment 7674254515 by emanruse, 2026-12-13T14:39:17Z

> Another option would be to save a list of files with immutable permissions, remove it, chown it, restore immutable permissions. Most people use immutable to preserve contents, not ownership.

Backup is not supposed to modify the data in any way, even temporarily.


## comment 7688858107 by faycalbaklouti (ours), 2026-12-14T05:40:04Z

Yes, QubesOS/qubes-core-admin#1030 adds two integration tests. Each one backs up dom0 and restores its home: one with a root-owned file, one with an immutable file. Both check that the original is unchanged and the restored copy belongs to the user. Without the chown both pass. With it, the root-owned test fails because the backup changes the file's owner, and the immutable test fails because the backup never starts. The root-owned test also fails if restore stops fixing ownership, so it covers restoration too.

The chown was added for #492 in 2012, when `qvm-backup` ran as the dom0 user and its tar couldn't read root-owned files. Now qubesd runs that tar as root, and restore runs its own `chown -R` on `home-restore-*`. So the PR removes the chown instead of saving and restoring the immutable flags. A backup then leaves dom0's home untouched, which is emanruse's point. Today even a failed backup, or just opening the backup summary, changes the owner of root-owned files there. This also answers rustybird's question: nothing needs to rewrite ownership, not even `tar --owner`, because restore sets the owner.

Written with AI assistance.

