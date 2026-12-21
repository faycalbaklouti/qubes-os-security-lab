# Responses, REV-1030-BEN-REPLY round 3 (critic GPT 6.3 Astra, cut + reader)

Cut 1 ("GNU tar doesn't save inode flags, so restored copies aren't immutable"): accepted. True for GNU tar 1.35 (checked with chattr +i, tar c/x, also with --xattrs) and shown in proof log B-2 lines 60 and 97.
Cut 2 ("Backup chowns the live dom0 home, including the immutable original"): accepted. Matches qubes/backup.py on main (check_call sudo chown -R user home) that Ben asked about.
The cut text is taken byte for byte. Round 3 is the last allowed round, so I didn't rewrite it in my own words: the cuts only shorten my sentences and keep their structure and facts.
Reader 3-4 ("fix not stated"): a reply to a question on the PR; the PR body states the fix. Reader 5: the PR body and proof page already cover ordinary-file ownership. No change.
