# REV-1030-BEN-20261221 notes

skills loaded: clear-human-communication, qubes-description-quality, qubes-maintainer-review, qubes-submission-council 2026-12-21T13:20Z (no compaction in this lane)
Host: aws2 for the agent, aws for the code and tracker reads.

## Question
ben-grande, QubesOS/qubes-core-admin#1030 issuecomment-7913286141 (2026-12-21T13:16:57Z): why does chown fail on immutable files during backup, but not in restore (qubesadmin.backup.restore._handle_dom0())? "Besides that, the PR seems correct."

## Verified code
- qubes-core-admin main fb2b66d8, qubes/backup.py get_files_to_backup() line 465: subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir]) on the live dom0 home (the line PR #1030 removes).
- Same file lines 711-722: dom0 home archived with ["tar", "-Pc", "--sparse", "-C", dirname, "--xform=...", basename] (no --dereference for dom0-home/, no --xattrs/--acls).
- qubes-core-admin-client e0746d6f, qubesadmin/backup/restore.py lines 1920-1944, _handle_dom0(): os.mkdir(home/home-restore-<time>), ["tar", "-C", <dir>, "-x"] from the stream, then subprocess.call(["sudo", "chown", "-R", local_user, <dir>]), a non-zero exit only logs "*** Error while setting restore directory owner".
- GNU tar 1.35 on ext4 (aws2 scratch, removed afterwards): chattr +i, tar -c, tar -x: extracted file "--------------e-------"; same with --xattrs on both sides. So tar doesn't carry FS_IMMUTABLE_FL.
- Proof log tracker f9fb0954 proofs/QubesOS__qubes-core-admin__dom0-home-chown/live/B-2-backup-immutable.log: line 60 original "----i---------e-------", line 92 restored copy user:user, line 97 restored copy "--------------e-------".

## Not said in the reply (council round 1 choice B)
The restore chown only logs on failure while backup uses check_call; the user must set chattr +i again after a restore. Both are true, but they don't answer the question.

## Thread re-check 2026-12-21T14:00:59Z (anonymous API)
Comments: codecov 7689148553, ben-grande 7913286141 (latest). No reviews. Head 839317192285edfaed3e566af1dd4236d5b9fa62, open, updated_at 13:18:14Z. No queue item answers it (only older RESUBMIT-*-1030 items).

## Queue kind
"comment", no in_reply_to: post_apply.py (OPS-POST-APPLY/post_apply.py line 131) refuses in_reply_to unless the item is a "reply" with an integer review-comment id, and Ben's question is a conversation comment, not an inline review comment.

## Style-check (final file)
INFO words: 57 visible words; result: 0 failures, 0 warnings. An earlier draft had W11 (identifier density), fixed before round 2.
