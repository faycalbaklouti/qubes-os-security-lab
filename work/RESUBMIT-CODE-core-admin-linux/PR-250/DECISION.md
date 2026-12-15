# QubesOS/qubes-core-admin-linux#250: decision

Decision: rewrite by removal. #250 becomes one commit, a6a034eaded9 (tree
997702d4ceba459ada53f493a7c5a3564b340d3c) on current main 2532b67d2b53, "vmupdate: accept only progress values from
0 to 100". The second commit, "vmupdate: print only the progress bar that changed", leaves the PR and goes to a
tracker note (PR-250/TRACKER-NOTE-print-changed-bars.md). Written by Claude Opus 5.5 on 15 Dec 2026 (writer gate
fell back from Fable 5.2 and 5.1 on provider errors).

## Why

- The PR as it stands (head c8d3742 on a2ff2c3, `[perf:low]`) breaks the 14 Dec rules: both commits carry a
  `Co-authored-by: sisyphus-dev-ai` trailer (C5.3), and its base is behind main by ben's 2532b67, which changes three
  of the files it touched (the orchestrator asked for the rebase).
- The second commit's issue line pointed at QubesOS/qubes-issues#10473. That out-of-memory crash comes from the
  updater GUI's details text view; qubes-desktop-linux-manager 571655e and c2981c3 fixed it and name the issue.
  Without that report the commit is a performance change found by code analysis, with no measured effect a user
  notices: marmarek asked to put such changes after user reports
  (http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html), and the user stopped new non-security
  submissions on 14 Dec. Council round 2 (Claude Opus 5.5) raised this; the facts were checked in both repositories.
- The first commit validates untrusted output of a qube where it enters dom0, in the function that owns it
  (`QubeConnection._collect_stderr()`), which the guide's "Input from qubes" norm asks for. It is 8+/9- in one
  function plus one parametrized test in the existing test file, and it fixes failures a broken or compromised
  template can cause (live run below).

## The change

`_collect_stderr()` takes as progress only a number from 0 to 100 at the end of a line; any other line goes on as
text. The two nested `try` blocks become one, so the commit removes one of the two copies of the "err" line
(`FormatedLine(self.qube.name, "err", line)`: 2 on main, 2 on the head; `same-stmt` counts 3 and 3 with the "out"
form). The agent reports 0.00 to 100.00, so normal progress is unchanged.

## Diff against main 2532b67

Before (the PR rebased, e07aaa1, two commits): 4 files changed, 162 insertions(+), 53 deletions(-).
After (a6a034e): 2 files changed, 49 insertions(+), 9 deletions(-).

## Evidence

- CI-equivalent checks (aws3, the GitLab CI image): `work/logs/ci-run-r3.log`: black, pylint 10.00/10, mypy clean;
  `run-tests.sh` 47 passed (main: 45); main's code with the new test file: 2 failed, 45 passed.
- Live run on bare-metal Qubes OS 4.3.2 (KSM off), RPMs built from main and from the commit, vmupdate loaded with
  `PYTHONPATH` beside core-admin-client main's qubesadmin (main imports `qubesadmin.utils.shutdown`, which
  python3-qubesadmin 4.3.36 lacks), three arms (main, the commit, main again): `PR-250/proof/logs/t250c1.log`,
  `t250c1-inf.log`. An agent that reports nan makes the terminal run of qubes-vm-update fail with "ValueError: cannot
  convert float NaN to integer" and leave the template running (main, twice), and finish normally with the commit; an
  "inf" reaches the GUI feed as "updating inf", on which the installed GUI's line handler raises OverflowError (main),
  and doesn't with the commit; a line of only spaces gives "done error" and exit code 26 (main) and "done no_updates"
  with the commit; normal 25/50/75/100 values print the same lines in all arms.

## Open for the judge

Non-security, no maintainer comment on the PR. This is a revision of an existing PR that applies the 14 Dec commit
rules, the requested rebase and the council's scope cut; it is not a new submission. The judge decides whether to
push it or to close #250 instead (marmarek's steer puts user reports first; ben's steer prefers fixing submitted PRs
over opening new ones, http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06014.html). My recommendation:
push it, because leaving the PR as it is keeps two rule breaks and a wrong issue reference in front of the
maintainers, and the remaining commit is a small fix at the trust boundary.
