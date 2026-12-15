# CL-qi: clarity pass over open qubes-issues by faycalbaklouti (12 Dec)

49 open issues (#11318-#11397). 40 edited in place (logged in ../ACTIONS.md), 9 left as is.
Judgements: judgements/QubesOS__qubes-issues__<n>.md (also on AWS in /srv/qubes-lab/runs/completion-20261212/CL-qi/judgements/).

Main patterns fixed: decisive verbatim lines were only inside folds (now visible); shared trace files carried other
issues' tests (trimmed with a note); folds of compiler/pytest/git noise (replaced by links); bare-metal summary
folds hiding the key caveats (now visible); stale sentences ("not tested on a live dom0 display" next to dom0
screenshots, "Patch ready for PR" links next to the real PR, internal trace names).

Evidence problems found and stated plainly (claims not widened or narrowed beyond the logs):
- #11378: the "before" test fails on main for an environment reason (missing /run/qubes/policy.d), not at the token
  check. Body now says the main-branch behaviour comes from code reading. Needs a proper re-run.
- #11358: the fold labelled "regression check" actually shows stock keeping backup-restore-mgmt and the PR removing it
  (with a disclosed lab step). Now shown as such.
- #11387: harness labels the ebuild part "FIREWALL FAIL-OPEN" while the body says "fails closed"; noted as untested.
- #11372: the live trace's BEFORE/AFTER are workaround runs, not the PR; now explicit that the fix is unit-tested only.
- #11325: post-fix trace shows a domain_crash on one path; explained (patch's own domain_crash()).
- #11383 bundles four problems in one issue (not split here).

Media (#11395): MP4/GIF replaced by one inline WebM/VP9 attachment rebuilt from K3's frames with raw/overlay.py,
published in the proof folder (tracker fd09597); stale "56 s"/old README link gone. No other issue in the set had a
GIF or video link.
