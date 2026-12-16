# arkenoi/qubes-win-idd-driver#11: rewrite

PR head read: `66b6a8721fa47d87cd0ecb5e0ca4eb324a0e1b6e` (one commit), base `main`. Current `main`:
`8f8725a583cc19636a9bf73dbb801a624af2e2f0`. No comments and no reviews, so nobody asked for a change and no reply
is owed. Kind `[sec:low]` (SEC-KIND-XFAM, confirmed by Claude Opus 5.5 on 14 Dec; unchanged here).

## Why rewrite, not keep

1. Gemini 4 Neon wrote the code and the commit message: the DEEP-ATTRIB entry for commit `66b6a872` found three
   gemini/gemini-4-neon messages in session ses_da7909c37ffe5Dsrj3QQ4YhLsW. Code we submit is written by Claude, so
   every changed line is written again in this lane by Claude Opus 5.5. No earlier rework of this PR exists, so no
   code is reused. The proof driver from lane L7-e2e-windows (Claude Opus 5.5) is reused as test tooling only.
2. On current `main`, the old diff regresses the owner's short cycle. `mgmt/harness/quick-upgrade.sh` gained
   `qvm-tags "$SUBJECT" add win-idd-subject || finish 1 "TERMINAL: ..."` on 12 Dec (`ce065255`), after the PR was
   opened. The old diff limits the management qube to setting `win-idd-testbed` only, so that call would be refused.
3. The old commit message is stale ("not tested on a live dom0", but it was) and it narrates the diff.
4. The PR fixes two independent bugs in one commit. The rewrite gives each its own commit (C1.6).

## Owner note (C1.2)

- Owner: the qrexec policy rules for `admin.vm.tag.*` in the two policy sources the kit ships. These are the heredoc
  in `dom0/12-install-policy-tagged.sh` (installed as `29-win-idd-testbed.policy`) and `mgmt/10-win-idd-all.policy`.
  For the screenshot bug, the owner is Pass 2 of the `local.WinWindowShot` service in
  `dom0/15-install-window-screenshot-service.sh`.
- Existing pieces that already do the job: 10 already has per-tag `tag.Get/List/Set/Remove` lines for the kit's
  three tags. Its `@anyvm` block only widens them to every qube. In 15, Pass 1 already selects by `_QUBES_VMNAME`,
  which qubes-gui-daemon's `mkwindow()` sets on every qube window.
- Siblings: every other rule in both policy files is scoped by `@tag:created-by-<dev>`, `@tag:win-idd-testbed` or
  `@tag:qwt-bench`. The other window services (04, 16, 19's vm-override rule) select by `_QUBES_VMNAME` only.
- Places this patch will change: the tag block of `dom0/12` (3 rules and their comment); `mgmt/10` (4 lines
  deleted); `dom0/15` (Pass 2, the two header sentences that describe it, and the no-match message that mentions it).

## Design (decided in PLAN.md, round 1)

Scope the tag rules by target, like every other rule in these files, instead of by tag name: the management qube
keeps full tag control over qubes it created or that carry `win-idd-testbed`, and loses it on every other qube.
This closes the demonstrated break (tag an unrelated qube, then get a shell there), keeps `win-idd-subject` and
any later harness tag working, and needs no dom0 policy edit for new tags. Remove the title fallback in 15.

## Must keep working (C1.5), each checked before and after in the end-to-end run

1. The management qube tags a qube it created with `win-idd-testbed`, then gets a shell there.
2. It tags that qube `win-idd-subject` (quick-upgrade.sh) and removes the tag again (the keeper path).
3. It removes `win-idd-testbed` from its own qube.
4. `local.WinWindowShot` returns a running testbed qube's own window.
5. `local.WinWindowShot` returns the window of an HVM with no GUI agent (the case the fallback was written for).
   Its stubdomain window carries `_QUBES_VMNAME`, so Pass 1 finds it.
6. The repository's CI offline suites give the same result on `main` and on the branch.

## Not in this PR (tracker note)

The unquoted heredoc in `dom0/12` runs the backtick-quoted command names in its comments at install time
(`line 20: -q: command not found` in both arms of the old proof). It is a separate, non-security bug in lines this
PR doesn't touch, so it stays in our tracker (see SUMMARY.md).
