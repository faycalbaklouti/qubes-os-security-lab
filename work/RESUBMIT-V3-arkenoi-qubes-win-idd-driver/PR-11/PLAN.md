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
