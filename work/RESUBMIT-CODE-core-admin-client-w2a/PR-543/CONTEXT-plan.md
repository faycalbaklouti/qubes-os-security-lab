# Context for the plan round: QubesOS/qubes-core-admin-client#543

- The posted change (commit 8df821b6 on 9bd168a): pr-current.diff in this round's inputs.
- Read-only checkout to search: /srv/lanes/RESUBMIT-CODE-core-admin-client-w2a/work/repo at main e0746d6 (detached HEAD); the posted head is the
  local branch pr543. Don't edit it.
- The code: qubesadmin/backup/dispvm.py RestoreInDisposableVM (clear_old_tags() line 148, run() and its finally
  block, finalize_tags() line 251); qubesadmin/backup/restore.py tag loop (line 2186); qubesadmin/app.py clone_vm()
  tag loop (line 573); Marek's commit 5856be3.
- qubesd side, core-admin main fb2b66d8: qubes/ext/admin.py PROTECTED_TAG_PREFIXES (line 53) and
  on_tag_set_or_remove() (line 114); qubes-rpc-policy/85-admin-backup-restore.policy. A clone is at
  /srv/qubes-lab/repos/qubes-core-admin on the lab host (not on this host).
- Companion PR and its records (lab host): RESUBMIT-CODE-core-admin/PR-1032/DECISION.md and
  RESUBMIT-CODE-core-admin/TRACKER-NOTE-client-restore-backup-restore-tags.md, both in this round's inputs.
- Live proof of the posted head (4.3.36 port, bare metal): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fd4738b4c79bb6e577852dd62aece31ed8cc2d2c/proofs/QubesOS__qubes-core-admin-client__543/README.md
- PR state (15 Dec 09:56 UTC snapshot): open, no comment and no review. Title tag [bug:mid]; a cross-family check
  rated it sec:low (paranoid mode is opt-in and rarely used), a retitle to [sec:low] is held by a judge.
