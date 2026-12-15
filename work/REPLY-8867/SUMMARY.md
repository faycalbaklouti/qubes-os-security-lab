# REPLY-8867: answer to ben-grande on QubesOS/qubes-issues#8867 (dom0 backup chown)

Status: done. A PR (fix plus the test ben asked for) and one reply are queued for the judge as `REPLY-8867-pr`.
Nothing was posted, pushed upstream, mailed or sent to Matrix by this lane. The only public action is the proof
commit in our tracker.

## Answer in one paragraph

The `sudo chown -R <user> <home>` in `Backup.get_files_to_backup()` is no longer needed. It came from 2012
(`b771cb9f`, QubesOS/qubes-issues#492), when `qvm-backup` ran as the dom0 user and its tar could not read root-owned
files. Today qubesd runs as root and starts the dom0-home tar itself, and restore already gives the restored files
to the user: a restore run as the user can't create root-owned files, and `qubesadmin` runs its own `chown -R` on
`home-restore-*` (added in `52dbedaa`, 2013). The fix deletes the 5 lines. The new integration tests show that
backup and restore with a root-owned file and with an immutable file work without the chown, and that the restored
copies belong to the user.

## Evidence (each line points to a file in the proof or the lane dir)

| Claim | Where |
|---|---|
| Thread state: 6 comments, last emanruse 2026-12-13T14:39:17Z, no linked PR (checked 04:02Z and again 05:24Z) | GitHub API reads in this session; `notes` of the queue item |
| History of both chowns (2012 #492, 2013 restore, 2016 core3) | `logs/investigation-notes.md`; proof `README.md` "Why the chown was there" |
| qubesd runs as root (`User=` empty, `ps` shows root) | proof `live/00-env.log` |
| Stock 4.3.53: wizard's `admin.backup.Info` gets an empty reply (`QubesDaemonAccessError`); the real wizard shows "Failed to get backup summary: insufficient permissions" | proof `live/A-1-info.log`, `screenshots/before-4.3.53-wizard-summary.png` |
| Stock: `qvm-backup ... dom0` exits 1 ("Got empty response from qubesd"); qubesd logs `CalledProcessError` from `chown -R` for Info and Execute | proof `live/A-2-backup-immutable.log` |
| Stock: even the failed backup, and the summary call alone, changed `root:root` files in the home to `user:root` | proof `live/A-1-info.log`, `live/A-2-backup-immutable.log` ("--- after:") |
| Fix: summary returned, `qvm-backup` exit 0, restore exit 0, home unchanged (owners and immutable flag), restored copies `user:user` and identical | proof `live/B-1-info.log`, `live/B-2-backup-immutable.log`, `live/B-3-backup-root-owned.log`, `screenshots/after-fix-wizard-summary.png` |
| Fix reverted (signed stock reinstalled): the same failures again | proof `live/C-0-swap.log`, `live/C-1-info.log`, `live/C-2-backup-immutable.log`, `live/C-3-backup-root-owned.log`, `screenshots/reverted-4.3.53-wizard-summary.png` |
| Integration tests 100-103: stock `test_102` FAIL (`1000 != 0`), `test_103` ERROR (`CalledProcessError`); fix 4/4 ok; reverted same as stock | proof `live/A-5-integ.log`, `live/B-5-integ.log`, `live/C-5-integ.log` |
| Restore mutant: with restore's own chown disabled, `test_102` fails `0 != 1000`, so the test also guards restoration | proof `live/B-7-mutant.log` |
| Backup without dom0 still works (backup, remove, restore, `qvm-ls`) | proof `live/A-4-nodom0.log`, `live/B-4-nodom0.log` |
| Unit: `test_613` fails with main's `backup.py`, passes with the fix, fails with the hunk reverted; black -l80 clean; pylint 10.00/10 | proof `unit/unit-three-arms.log`, `unit/lint-and-unit-branch.log` |
| Patched RPM differs from the signed stock RPM only in `backup.py`, `tests/integ/backup.py`, one man-page date | proof `live/rpm-content-diff.log` |
| Commit cherry-picks cleanly onto `release4.3` (`d092db8b`); upstream `main` still `e4f81ba1`; our #1024 merges cleanly with it | this session's git runs; `notes` of the queue item |
| Lab destroyed (qemu stopped, overlay removed) | proof `live/lab-teardown.log` |

Proof (published with `publish_and_push.py`, tracker commit `a20963d204f8b77f4859dc74369a9a8a5b65ec62`):
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a20963d204f8b77f4859dc74369a9a8a5b65ec62/proofs/QubesOS__qubes-core-admin__dom0-home-chown/README.md

## Decisions

- Drop the chown rather than rustybird's `tar --owner`: restore already sets the owner, so normalising archive
  entries changes nothing for users (the PR offers `--owner` in one sentence if a maintainer prefers it). It also
  follows emanruse's point (no change to user data, not even temporary), which ben's save/clear/restore of the
  immutable flags would not.
- Tests: two integration tests in `qubes/tests/integ/backup.py`, next to the existing dom0 backup tests, because
  only a real backup and restore can show what ben asked for. The existing unit `test_613` asserted the chown call;
  it now asserts that `admin.backup.Info` makes no `check_call`. One commit (tests are small), unsigned, author
  faycalbaklouti, with the `Co-authored-by: sisyphus-dev-ai` trailer that our #1024 and #1026 carry.
- Title suffix proposed `[bug:mid]` (user report from 2024, still `P: default`; the whole backup fails when dom0 is
  selected). The judge's priority check decides.
- Screenshots: the bug is what users see in the Qubes Backup wizard, so the PR shows the real wizard before and
  after (full lab display). No video: there is no sequence to show beyond the two pages.

## Files

| Path (lane dir `/srv/qubes-lab/runs/completion-20261212/REPLY-8867/`) | What |
|---|---|
| `drafts/pr-title.txt`, `drafts/pr-body.md` | PR text: lead, table, screenshots, 5 folded traces, untested scope, `Fixes`, AI line (45 KB, 3.6 KB visible) |
| `drafts/reply-8867.md` | reply on #8867 (`PR_NUMBER` placeholder) |
| `branch/qubes-core-admin-fix-8867.bundle`, `branch/0001-*.patch` | commit `515a5bc9` on `main` `e4f81ba1`, tree `54a5114e` |
| `proof/QubesOS__qubes-core-admin__dom0-home-chown/` | the published proof folder |
| `logs/` | investigation notes, raw unsanitised lab logs and drivers (`aws4-workdir-raw.tar.gz`; internal only, contains lab qube names) |
| `../JUDGE-QUEUE/items/REPLY-8867-pr.json` | queue manifest |

## Duplicate check (user rule, 14 Dec: "mustnt do duplicate submissions in general")

Done at 2026-12-14T05:3xZ, after the item was queued and before any judge claimed it. Nothing exists that the
queued PR or reply would duplicate:

| Where | Searched | Found |
|---|---|---|
| GitHub, all states | `repo:QubesOS/qubes-core-admin is:pr` chown / immutable / "dom0 home" / backup home owner; `repo:QubesOS/qubes-core-admin-client is:pr chown`; `org:QubesOS is:pr 8867`; `org:QubesOS "qubes-issues#8867"`; `author:faycalbaklouti 8867` | no PR removes or reworks the chown or references #8867; the "dom0 home" hits are other backup changes (#988, #943, #731, #459, ...) |
| Duplicate issues | `repo:QubesOS/qubes-issues` chattr backup / immutable backup | #8867 is the only one |
| #8867 timeline | cross-references, connected and referenced events | no linked PR; only our #11402 cross-reference and our tracker proof commit |
| `ACTIONS.md` | 8867, chown, immutable, dom0 home | our 12 Dec diagnosis comment and the #11402 follow-up only; the reply answers ben's later question and doesn't repeat the diagnosis |
| Judge queue, claims, lanes | items/claimed/done/held, `ISSUE-FIX-CLAIMS.txt`, all lane dirs | only this item; COMMENTS-20261214 skipped #8867 for this lane; IF1 listed it as a candidate but never claimed or queued it |
| Tracker | 8867, chown in backup context | no other proof or kit for this bug |
| Upstream `main` | head and `qubes/backup.py` history since 13 Dec | still `e4f81ba1`, no new commit |
| Mail (lore) | | not applicable, no mail in this item |

The queue manifest's notes carry the same record and ask the judge to repeat the searches right before posting.

## Not covered

Real hardware, a dom0-included backup to a qube, the Qubes Manager restore wizard, Qubes OS 4.2, and openQA itself
(the new integration tests ran in the lab dom0 the way openQA runs them). The independent clarity, priority and
maintainer-view reviews are for the judge (this lane cannot start subagents).

## Notes

- Four first attempts failed because of the harness (unreadable helper path, unittest loader, leftover immutable
  fixture, wrong Xauthority). They are kept in the proof's `live/attempts/` and explained in its README.
- The lab dom0 first stopped in emergency mode (`/boot` device timeout under host load); Ctrl-D continued the boot.
- The patched-arm screenshot was retaken after removing six leftover internal test qubes from the throwaway lab,
  because the first capture listed their names. The first capture stays internal in `logs/aws4-workdir-raw.tar.gz`.
- Publishing the proof added a "referenced" entry on #8867's timeline (tracker commit message names the issue).
- Model: all steps ran on Opus 5.5 in this session, with no refusals and no fallback model.
