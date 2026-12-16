# Round 1 (plan) responses, author Claude Opus 5.5

## BLOCKING

1. State test (`state.single test.nop`) may not show the failure. ACCEPTED. The run uses
   `qubesctl state.sls qvm.default-guivm test=True` (a 3-line dom0 state, nothing changes in test mode),
   recording the pillar error lines, the state result and the exit status for every case and arm.
   `state.single` is dropped. The visible text claims state runs fail only if this run shows it.

2. Verification must use the packaged change. ACCEPTED. Host RPMs are built from the base (e0836d54) and
   the branch (00c910a5) the way qubes-builderv2's salt source plugin prepares them (yaml-dumper ->
   Makefile.vars, Makefile.install, generate-spec, then rpmbuild in fedora:41), and installed in dom0 of
   perf2bm (bare-metal Qubes OS 4.3.2, KSM off) under /root/e2e/LOCK. Arms: signed stock 4.3.19 as
   installed, branch RPM, base RPM (the fix reverted), then the signed stock RPM reinstalled with rpm -V
   clean. The isolated shadow fixture, both pillar tops and all five cases are kept.

3. The closing reference covers two problems. ACCEPTED in part. The pending issue edit
   RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389 already retitles QubesOS/qubes-issues#11389 to the render
   failure only ("qubesctl can't render the sys-gui pillar when the dom0 user's password is locked") and
   removes the 123456 claim except one sentence about #101. The queue item for this PR states the order:
   the issue edit goes first, with its sentence about #101 cut to "quotes the hash". If the issue edit is
   not applied, the judge replaces `Fixes` with `Related to`. With that order `Fixes` matches the issue scope.

4. Separate folds per run. ACCEPTED. The body gets the bold Testing and verification spoiler first, then
   plain folds: before (stock), after (branch build), revert (base build) with the regression cases, and
   the build. Full logs and the model list stay on the proof page.

## NON-BLOCKING

- "Every dom0 Salt run fails" exceeds the evidence. ACCEPTED: the claim stays out unless the state run
  shows it; the commit message is rewritten from the run's result before the shape round.
- "A crypt(3) field never holds a single quote." ACCEPTED as wording: the facts say single quotes cover
  hashes and the lock markers `!`, `!!`, `*` that passwd/usermod write. A field with an apostrophe can only be
  written by dom0 root on purpose; `yaml_squote` is not used, keeping the file's own idiom
  (`admin-global-permissions: 'rwx'`, `password: '!!'` in qvm/sys-gui-template.sls).
- "The GUI qube never receives this key" overstates. ACCEPTED: wording becomes "the pillar built for the
  GUI qube (`qubesctl --dom0-only --id=sys-gui-vnc pillar.items`, the command `qubesctl --targets` uses)
  had no such key with either file in the earlier run". The fallback stays untouched; the observation goes
  to a tracker note.
- One rewritten commit, imperative subject, identity, judge signs the shape-reviewed tree. AGREED, no change.
- Visible prose: no sentence-count targets; symptom and enabling condition first, then why quoting keeps
  the value; no revision history or fallback discussion; disclosure last; keep `[bug:low]` (issue has
  `P: minor`). ACCEPTED.

## CHOICE
Option B, as the critic also chose.
