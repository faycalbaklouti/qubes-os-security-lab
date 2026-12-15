# Context for the council on QubesOS/qubes-core-admin#1032

You may read these paths on this host. Do not modify anything under them.

- Repository at upstream `main` 54618967 (14 Dec 2026): /srv/lanes/RESUBMIT-CODE-core-admin/work/wt-main
- The pull request's current diff against its merge base: /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1032/pr-current.diff (commit message at the top)
- Our gate's numbers for the current head (diff checks of shape_check.py from the #999 root-cause study): /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1032/shape-before.txt
- The pull request as GitHub shows it (JSON, fetched 14 Dec 2026 13:52 UTC): /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1032/live/pr.json, issue-comments.json, reviews.json, review-comments.json. No person has reviewed or commented; the only comment is from the codecov bot.
- The rules this revision must meet: /srv/lanes/RESUBMIT-CODE-core-admin/ref/dup999-INSTRUCTIONS.md (CG1-CG7, RV1-RV5, P1-P6), written after marmarek said about our #999 "the amount of duplication" and "AI-assisted is one thing, but unfiltered LLM output is another".
- marmarek's two inline comments on #999 (11 Dec 2026), quoted in full:
  - on qubes/firewall.py: "This now iterates 3 times over the rules, and duplicates some of the code in `self.save()`. And the fragment below duplicates it even more. I think this could be improved by `_expire_rules()` doing just that - removing expired rules from `self.rules` and return some useful information (for example if any rule was expired, or maybe time of the next expiring rule) - to be used by the caller to call save, firing an event or similar when needed."
  - on qubes/vm/mix/net.py: "This looks like excessive micro-optimization. It's okay to simply always load firewall on domain load"
- The linked issue: /srv/lanes/RESUBMIT-CODE-core-admin/work/issues/qi-11358-issue.json (ours; no comments).
- The published live proof of the current head: /srv/lanes/RESUBMIT-CODE-core-admin/work/proofs-pub/QubesOS__qubes-core-admin__protect-backup-restore-tags/README.md
- The client code that sets these tags (qubes-core-admin-client main 9bd168a0, qubesadmin/backup/dispvm.py): `create_dispvm()` calls `self.dispvm.tags.add('backup-restore-mgmt')` in `run()`, `register_backup_source()` calls `self.backup_storage_vm.tags.add('backup-restore-storage')`, and `clear_old_tags()`, `invalidate_backup_access()` and `finalize_tags()` discard them, all through the Admin API from the qube that runs qvm-backup-restore.

What this round decides: which option of PLAN.md the code author implements. The author is Claude Fable 5.2 and replaces the PR's single commit; the PR text is written later by another step and is not part of this round.
