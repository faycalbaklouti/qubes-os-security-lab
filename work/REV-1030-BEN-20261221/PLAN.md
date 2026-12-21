# PLAN: reply to ben-grande on QubesOS/qubes-core-admin#1030 (issuecomment-7913286141)

skills loaded: clear-human-communication, qubes-description-quality, qubes-maintainer-review, qubes-submission-council 2026-12-21T13:20Z

## Problem
Ben asks why `chown` fails on immutable files when the backup is created, but not in restore
(`qubesadmin.backup.restore._handle_dom0()`). Otherwise he says the PR seems correct. No code change is asked.

## Verified facts
- qubes/backup.py (core-admin fb2b66d8, PR head 83931719 only removes the chown): dom0 home is archived with
  `tar -Pc --sparse -C <parent> --xform=... <home>` (no --dereference for dom0-home/, no --xattrs/--acls).
  The removed chown is `subprocess.check_call(["sudo","chown","-R",user,home])`, so a failure raises and qubesd
  returns an empty reply (proof A-2: CalledProcessError in the journal).
- qubesadmin/backup/restore.py (core-admin-client e0746d6f) _handle_dom0(): os.mkdir(home/home-restore-<time>),
  `tar -C <that dir> -x` from the stream, then `subprocess.call(["sudo","chown","-R",user,<that dir>])`;
  a non-zero exit only logs "*** Error while setting restore directory owner".
- GNU tar does not store ext4 inode flags (FS_IMMUTABLE_FL, chattr +i). Checked here with GNU tar 1.35 on ext4:
  chattr +i file, tar -c, tar -x -> restored file has no i flag; same with --xattrs on both sides.
- Proof log live/B-2-backup-immutable.log at tracker f9fb0954: original `----i---------e-------`, restored copy
  `--------------e-------`, owned user:user.

## Options
A. Two to four sentences: tar doesn't keep the immutable flag, so restore chowns fresh, non-immutable copies in a
   new home-restore dir; cite the B-2 lsattr lines by link. Add one sentence that the restore chown would only log
   an error anyway, while backup uses check_call.
B. As A without the check_call/log difference (shortest, answers only "why doesn't it fail").
C. As A plus a note that the flag is therefore not restored at all (user must chattr +i again), with or without the PR.

## Trade-offs
A answers the question and the implied "and if it did fail?" in one extra sentence. B is shortest but leaves the
second difference out. C adds a fact Ben didn't ask about; it doesn't change the PR (stock behaves the same).

## Maintainers' preference
Ben's own replies are short and direct; qubes-description-quality sets 2-5 sentences for replies and no
explanation of basics. ben asked a direct "why", so the answer goes first, with one link as evidence. Pick A.
No change to the PR, no argument; he said the PR seems correct, so no thanks or recap.
Post as a top-level comment (his question is a PR conversation comment, not an inline review comment,
so a review-thread reply id doesn't exist); kind "comment" or "reply" per post_apply.py.

## Decision (after council round 1)
Option B, per GPT 6.3 Astra round 1: answer only the why, one link to the flag lines, no restore-logging sentence, no chattr advice. kind "comment", no in_reply_to (post_apply.py refuses a non-int one).
