# Context for the patch round: arkenoi/qubes-win-idd-driver#11

Base: origin/main 8f8725a583cc19636a9bf73dbb801a624af2e2f0. Head: 668c052e510a9276218aa3c8aadb7ebbb4aa10c0, tree 1196cab04bc264c3dd0c445cdd4bf5c32ac01926.
git diff --shortstat origin/main HEAD:  3 files changed, 16 insertions(+), 38 deletions(-)
Old PR head 66b6a872 against its base: 3 files changed, 23 insertions(+), 38 deletions(-)

## PLAN.md (with the decision after round 1)
# PLAN: rewrite of arkenoi/qubes-win-idd-driver#11 (code and text)

## Problem
The optional testbed policy lets the management qube set any tag on any qube (`admin.vm.tag.Set * $DEV @anyvm`),
and every other grant is keyed on the `win-idd-testbed` tag. So a compromised management qube can tag an unrelated
qube and then get a shell in it. Separately, `local.WinWindowShot` falls back to title matching on windows without
`_QUBES_VMNAME`, which are dom0's own windows, so it returns dom0 windows whose title names a halted testbed qube.

## Code options
1. As the old PR did: allow only `+win-idd-testbed`, and only on `@tag:created-by-<dev>`; drop tag.Set on testbed
   and qwt-bench qubes. Pro: the management qube also can't give its own children a tag that some other policy
   trusts. Con: on current main it breaks `quick-upgrade.sh`, which sets `win-idd-subject` on the qube it created
   (added 12 Dec, ce065255) and stops "TERMINAL" when refused. Every later harness tag would need a dom0 policy edit,
   which the owner's CLAUDE.md keeps for the owner only ("Off-limits: ... qrexec policy edits").
2. Scope by target, as every other rule in both files is scoped. In mgmt/10, delete the 4-line `@anyvm` tag block:
   the per-tag Get/List/Set/Remove lines above it already cover the kit's qubes. In dom0/12, replace the three
   `@anyvm` rules with the same three verbs on `@tag:created-by-$DEV` and `@tag:win-idd-testbed`, and rewrite the
   comment that says "Deliberately NOT restricted". Pro: it closes everything the proof showed (tag, untag or shell
   an unrelated qube), keeps every harness flow, and 10 shrinks by 4 lines. Con: the management qube can still set
   any tag on qubes it already controls. Qubes' generated `include/admin-local-rwx` grants tag.Set as well
   (`scope="local"` in qubes/api/admin.py), and qubesd refuses `created-by-*` from any qube but dom0, so the scope
   can't be forged.
3. Keep `@anyvm` and add deny lines for chosen targets or tags. Con: a denylist, and the owner's files have none.

For 15: (a) delete Pass 2 and the sentences that describe it; or (b) keep a fallback with a stricter match. No
stricter match exists: qubes-gui-daemon's `mkwindow()` sets `_QUBES_VMNAME` on every window it makes, so any
window without it is dom0's own. The fallback's purpose, an agent-less guest, is already met by Pass 1, because an
HVM's stubdomain window carries the property too. This is checked in the e2e run.

Commits: (i) one commit as now; (ii) two commits, one per bug. No tests are added, in either case: the owner's
CLAUDE.md says "No new suites". CI's offline suites run on `main` and the branch.

## Maintainers' preference (evidence)
- Target scoping is the repository's own idiom. 10 scopes every grant by the kit's tags, and its header says
  "Nothing else on the system is touched". 12's header says "Everything stays scoped to that tag: untagged qubes are
  unaffected", and CLAUDE.md says "Control every qube tagged win-idd-testbed. Create + tag immediately."
- The owner's reason for the `@anyvm` rules was "so a newly created test qube can be admitted to the testbed
  without another dom0 visit". `created-by-<dev>` is on that qube from creation, so option 2 keeps the reason.
- The owner adds harness tags as needed (`win-idd-subject`, 12 Dec), which argues against an allow-list of names.
- The owner's commits are one topic each, with path prefixes ("dom0/12: ...", "policy: ...", "dom0/04, dom0/15:
  ..."), so two commits fit his log.

## Text options
What the owner needs first: what a compromised management qube could do, and that only the optional testbed
scripts are affected; then the two changes in behaviour terms. Visible: security grounds, the cause and the change
for each bug, and the one behaviour that stays (tags on its own qubes). Fold: where it ran, before and after,
regression checks, untested scope (no Windows guest), proof link. Plain folds: the decisive lines of each arm.
Left out: the parser and Xvfb runs from 12 Dec, old commit history, our tooling. The text is written by
prose_writer.py from FACTS.md, with the maintainer's merged PRs #4, #3 and #2 as examples. The title is checked
against the final scope.

## Choice (after round 1; answers in COUNCIL/<item>/round-1/RESPONSES.md)
Option 2, narrowed to the callers found. dom0/12: tag.Set and tag.Remove on `@tag:created-by-$DEV` only, tag.List
on `@tag:created-by-$DEV` and `@tag:win-idd-testbed`, tag names `*`. mgmt/10: delete the `@anyvm` block, keep the
owner's per-tag rules. 15(a): delete the title fallback. Two commits in PR #11 (one per bug), no split into two PRs
(the maintainer merges combined PRs, #2 and #3; #11 fixes issue #10, which reports both). The PR text states the
authority that remains.

## Round-1 RESPONSES.md
# Round 1 (plan) responses, author Claude Opus 5.5

Critic: openai/gpt-6.3-astra, 5 blocking and 8 non-blocking points. `git diff --shortstat` against `main`: no branch
yet (this round judged the plan only); the old head has `3 files changed, 23 insertions(+), 38 deletions(-)`.

## Blocking

1. Split into two PRs. Rejected, with evidence; the commit split is accepted. This repository's maintainer merges PRs
   that combine topics: [#3](https://github.com/arkenoi/qubes-win-idd-driver/pull/3) "Denser rules + recreate-goldens
   procedure + evidence requirements" and [#2](https://github.com/arkenoi/qubes-win-idd-driver/pull/2) "Grok/dense
   prose and procedure gate", both his and merged by him. Both bugs are one reported problem, issue #10: "Testbed policy
   lets win-idd-mgmt open a shell in another qube and capture dom0 windows". PR #11 is the existing PR for that issue
   ("Fixes #10"). Splitting it would add a new submission, outside the brief (rework of #11), and leave #11 fixing only
   half of #10. Each bug gets its own commit.
2. Narrowest authority. Accepted in part, after checking every caller. All 12 harness calls that tag a qube
   (`clone-guest.sh:43`, `clone-to-template.sh:37,60`, `checkpoint.sh:67`, `matrix.sh:1538,2981`, `prime-run.sh:279`,
   `quick-upgrade.sh:469,473`, `stability-e2e.sh:338`, `prime-selftest.sh:41`, `reprovision-usb.sh:91`,
   `clean-shot-template.sh:39`) tag a qube that the same script has just created with `qvm-create`. The one documented
   removal (`quick-upgrade.sh:472`, `del win-idd-subject`) is on such a qube. Tag reads go to testbed qubes
   (`rig-cleanup.sh:82,98`, `seed-private-job.sh:48`, `serial-rig.sh:82`). So dom0/12 now grants Set and Remove only on
   `@tag:created-by-$DEV` (not on testbed qubes, as the plan had it), and List on `@tag:created-by-$DEV` and
   `@tag:win-idd-testbed`. Tag names stay `*`. mgmt/10's per-tag rules with `*` (lines 100-105) are the owner's own
   explicit grants for the kit's qubes (commit 29a68293) and not the bug. Narrowing them would change behaviour beyond the
   bug, and Qubes' generated `include/admin-local-rwx` grants the same tag authority (`scope="local"`). The residual
   authority goes into the PR text in plain words: the management qube can still set other tags on its own qubes, and
   a policy elsewhere that trusts such a tag would then reach them.
3. Regression plan. Accepted. No existing fixture can host these checks: no suite in `tools/tests` reads the three
   files, the CI runners have no qrexec policy engine and no dom0 X server, and the owner forbids new suites (CLAUDE.md
   "No new suites"). The end-to-end run on a real Qubes OS 4.3.2 dom0 covers, in three arms (main, branch, branch with
   both commits reverted):
   - dom0/12 alone, mgmt/10 alone, and both together;
   - tag Set and Remove on an unrelated qube, and a shell there (refused with the fix);
   - the management qube creating its own qube through the Admin API (mgmt/10);
   - both harness tags set on it, and removed again;
   - a shell in its admitted qube and in a testbed qube that dom0 tagged;
   - for 15: a title-only match (refused with the fix), a running guest's window, and an agent-less HVM's window
     (both captured in every arm).
   CI's offline suites are compared on main and the branch.
4. Screenshot rationale. Accepted. The comment and the text say that a window's title doesn't establish which qube owns
   it. The run shows the fallback returning a dom0 window. The text separates this from `local.WinFullScreen`
   (dom0/07), which returns the whole screen by design when it is installed.
5. Approval recorded before review. Accepted. PLAN.md's last section now records the choice after this round.

## Non-blocking

1. Accepted: mgmt/10 deletes the redundant block, dom0/12 reuses the creator and testbed selectors, no denylist, and
   the two installers keep different target sets.
2. Accepted. The new dom0/12 comment separates admission of the qubes it created from control of admitted qubes. Line
   10 of its header ("untagged qubes are unaffected") is qualified for the created qubes. mgmt/10's header ("Nothing
   else on the system is touched") becomes true and needs no edit.
3. Accepted for the text: "The upgrade harness sets both the testbed and subject tags", without "every harness flow".
4. Accepted, except one item. Pass 2, the "Pass 1" label, the fallback paragraphs and the no-match diagnostic are
   removed, and the manifest's rule column stays. Rejected: rewording "(dom0-set, unforgeable from a VM)". After the
   fix, the management qube can set the tag only on qubes it created, which it already drives. So no qube can extend
   the gate to a qube it doesn't control. The same phrase gates 04 ("same gate as 04"), so changing it is its own
   comment cleanup across the services, not this bug.
5. Accepted for FACTS.md: consequence and installation condition first.
6. Accepted for FACTS.md.
7. Accepted: the layout follows D2.1 and D2.6.
8. Accepted. The word range is dropped from PLAN.md. Commit-prefix evidence:
   [16b84a7b](https://github.com/arkenoi/qubes-win-idd-driver/commit/16b84a7b) "dom0/04, dom0/15: ...",
   [9a8ad6e1](https://github.com/arkenoi/qubes-win-idd-driver/commit/9a8ad6e1) "dom0/12: ...",
   [7073c295](https://github.com/arkenoi/qubes-win-idd-driver/commit/7073c295) "policy: ...". Title checked against the
   final scope: it still names both changes, and the kind stays `[sec:low]` (SEC-KIND-XFAM, cross-family, 14 Dec), so
   it is kept.

## Decision

Option 2, narrowed as in point 2, with 15(a) and two commits in PR #11. Recorded at the end of PLAN.md.

## Rendered policy dom0/12 installs for DEV=win-idd-mgmt, main vs branch
```diff
--- /srv/lanes/RESUBMIT-V3-arkenoi-qubes-win-idd-driver/work/render/29.main.policy	2026-12-16 04:04:03.389805684 +0000
+++ /srv/lanes/RESUBMIT-V3-arkenoi-qubes-win-idd-driver/work/render/29.fix.policy	2026-12-16 04:04:03.410805257 +0000
@@ -38,12 +38,14 @@
 admin.vm.Console      *  @adminvm  @tag:win-idd-testbed  allow target=dom0
 admin.vm.Console      *  win-idd-mgmt      @tag:win-idd-testbed  allow target=dom0
 
-# Let the dev qube tag/untag qubes itself, so a newly created test qube can be
-# admitted to the testbed without another dom0 visit. Deliberately NOT restricted
-# to the tag (a qube cannot yet carry the tag it is about to be given).
-admin.vm.tag.Set      *  win-idd-mgmt  @anyvm  allow target=dom0
-admin.vm.tag.Remove   *  win-idd-mgmt  @anyvm  allow target=dom0
-admin.vm.tag.List     *  win-idd-mgmt  @anyvm  allow target=dom0
+# Let the dev qube tag/untag the qubes it created, so a newly created test qube can be
+# admitted to the testbed without another dom0 visit. Qubes tags each of them
+# created-by-win-idd-mgmt, a tag no qube can set. Never @anyvm: every rule above is keyed on
+# win-idd-testbed, so tagging any qube would extend all of them to it.
+admin.vm.tag.Set      *  win-idd-mgmt  @tag:created-by-win-idd-mgmt  allow target=dom0
+admin.vm.tag.Remove   *  win-idd-mgmt  @tag:created-by-win-idd-mgmt  allow target=dom0
+admin.vm.tag.List     *  win-idd-mgmt  @tag:created-by-win-idd-mgmt  allow target=dom0
+admin.vm.tag.List     *  win-idd-mgmt  @tag:win-idd-testbed  allow target=dom0
 
 # dom0 helper services already installed by 04/07/10-install-*.sh. The services
 # themselves resolve their target from the qrexec argument, so a tag-scoped rule
```

## Not yet run when this round started: the end-to-end run on bare-metal Qubes OS 4.3.2 (planned checks in RESPONSES point 3) and CI's offline suites on each commit (main: 100 green, 4 red, all 4 because pwsh is not installed on this host).
