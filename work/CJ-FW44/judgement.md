# CJ-FW44 judgement: empty payload rejected by admin.vm.firewall.Set / admin.vm.notes.Set on core-admin main

## Upstream re-check (12 Dec 2026, ~14:40 UTC)
- core-admin `main` and `main-staging` are both still d6f47cb4 (committed 2026-12-11 18:48 UTC). Both methods still
  declare `wants_payload=True` (admin.py lines 2354 and 2730).
- No issue or PR about it: searches for "expected payload", wants_payload, firewall.Set empty, qvm-notes delete,
  qvm-firewall del last rule (org:QubesOS, since May 2026) find nothing related. The only wants_payload hit is #881,
  where a review says (inline r3913791073): "The `wants_payload needs to be false to allow empty value such as `b""`."
- 62 open core-admin PRs; only #1017 (ours) touches qubes/api/admin.py; checked for conflicts with git merge-tree
  before pushing.
- Regression commit 0843cf91 came in via PR #751 (merged 2026-05-05). release4.3 is not affected.

## Kind: bug, not sec
The fail-open is real in the narrow sense: after `qvm-clone` or `qvm-backup-restore` of a qube whose rule list is empty,
the new qube's list reads `action=accept`. But the claim bar for `sec` needs a realistic attacker and a demonstrated
isolation break. Here nobody but the dom0 user triggers it, the test qube had `netvm` none (the backup table shows `-`),
so no traffic was shown leaving, and the usual way to keep a qube offline is `netvm=none`, which this bug does not touch.
qvm-clone exits 1 with a traceback, and restore prints "Failed to set firewall", so it is not fully silent. Malware in
such a qube could reach the network only after the user cloned/restored it and only if it has a netvm; that is a
plausible consequence but not demonstrated. So: `bug`, and the texts state the accept-all outcome plainly without
claiming network access was observed.

## Priority: mid (Bug report template, P: default)
For mid: it is a regression on the branch that becomes 4.4; it breaks two documented CLI operations outright
(`qvm-notes --delete` always fails; deleting a qube's last firewall rule always fails), breaks a third-party tool's
flow (qusal qvm-wireguard, from its source), and makes clone/restore of a qube with an empty rule list end with an
accept rule. The fix is two lines and unblocks all of it; maintainers want such regressions before release.
For low: 4.4 is unreleased, empty rule lists are uncommon, and the fail-open cases need such a qube.
The CLI breakage alone (a documented option that can never succeed) is more than "minor" for a release branch, so
`[bug:mid]` stands, as the lane proposed.

## Clarity judgement (applied)
Issue draft: the title only named the firewall delete; it now names both methods. The two big folds carried the whole
stock run (with backup progress garbage like "2100.00%") and a failed restore attempt from a wrong command line plus a
"restored as: <none>" script artefact, which raises questions the issue doesn't answer. Now: the decisive lines are
visible (traceback tail, `action=accept`, `2 ProtocolError expected payload`, the restore warning and the restored
qube's rule), one table for clone/restore, one fold with the main run (steps 1-6 + the restore rerun + journal), one
proof link. Untested parts stated: bare metal, Qube Manager notes tab (source only), Salt `qvm.firewall` state, qusal
(source only), network traffic. The #881 remark is quoted briefly with no names. The Qubes-release line now leads with
4.4 development.
PR draft: 4 folds -> 3 (before, after incl. restore and regression steps 3-4, unit tests); the before fold no longer
contains the wrong-command restore attempt (rerun shown instead; noted once with the link to the full logs). Added the
untested list and the #881 quote. Kept the table. No blame wording ("declared", not "broke").

## Submitted
- Proof: tracker 19e5beba proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md
- Issue: https://github.com/QubesOS/qubes-issues/issues/11400 (Bug report template, P: default, type Bug)
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1019, signed 4ab58507 (key C639016166787AC6), tree 03e4a2f3 =
  tested commit 00b00ed5's tree; no conflict with open PR #1017 (other hunks). Rendered pages checked.
