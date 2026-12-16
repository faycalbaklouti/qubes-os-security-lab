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
