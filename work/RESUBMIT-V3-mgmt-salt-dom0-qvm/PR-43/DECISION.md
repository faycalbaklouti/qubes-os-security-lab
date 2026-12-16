# PR-43 decision: rewrite (same behaviour, same layout)

PR: https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/pull/43, head 35d4876ae5dff75d068c728179f7174fc5d16093 (tree ab09c9f9), base main 763d186 (upstream main has not moved). No reviews, no comments, no labels (GitHub snapshot taken 2026-12-16T05:11:57Z).

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-16T06:07Z
guide read: qubes-mgmt-salt-dom0-qvm 2026-12-16T06:07Z

## Order of work

The rewritten commit existed as a draft before the plan round. Council round 1 asked for it to be treated as a draft. The plan was reviewed (round 1), then the diff and commit message went to a patch round (round 2), then the removal-only shape round on the final tree (round 3).

## Why rewrite

RESUBMIT-ATTRIB/attribution.json (item QubesOS/qubes-mgmt-salt-dom0-qvm#43) records the patch as written by Gemini 4 Neon in lane EXP-U17-ver (refusal fallback from Fable; self-report, no session record). The brief requires code written by a Gemini model to be written again in this lane. So every changed line was written again in this session by Claude Opus 5.5 (lane RESUBMIT-V3-mgmt-salt-dom0-qvm, transcript /srv/lanes/RESUBMIT-V3-mgmt-salt-dom0-qvm/out.jsonl on aws2).

## Owner note (C1.2)

1. Owner: `prefs()` and `devices()` in `_modules/ext_module_qvm.py`. They make the qubesadmin calls that change the qube (`setattr`/`delattr`, `devices[...].assign`/`unassign`). Salt sets `__opts__['test']` for state runs. The state wrapper `_state_action` only finalizes the status and never stops a module call.
2. Existing idiom: `if not __opts__['test']:` around the changing call, while the status still reports the predicted change. This is what `service()` (l.1372), `features()` (l.1598), `tags()` (l.1720) and `firewall()` (l.1832) do. 11 uses of `__opts__['test']` in `_modules/ext_module_qvm.py` on main, and none of `__opts__.get('test')`.
3. Siblings: all four siblings guard at the mutation site. No shared mutation helper exists to put the guard in once.
4. Places this patch will change: `prefs()` pcidevs branch (unassign, assign), `prefs()` property branch (`delattr`/`setattr`, with its "Setting" log line), `devices()` attach (unassign, assign), `devices()` detach (unassign). That makes 6 guards, one per mutating call and no other.

Duplication count: `__opts__['test']` guard expression, 11 on base, 17 on head in `_modules/ext_module_qvm.py`. The 6 new ones guard 6 distinct blocks (the property block covers both `delattr` and `setattr`). Each sibling function holds its own guard the same way, and no helper exists or is warranted (a one-call helper would be new machinery, C3.2).

## What changed against the old head

- `__opts__.get('test')` became `__opts__['test']` in all 6 places, the file's own idiom (the earlier judge noted this nit and left it). Behaviour is the same, because Salt always sets `test` in opts.
- Same hunks, same size: `git diff --shortstat origin/main` gives 1 file changed, 16 insertions(+), 10 deletions(-) before and after.
- Commit subject: "qvm: honor test mode in qvm.prefs and qvm.devices" became "Honor test mode in qvm.prefs and qvm.devices". The repository's log uses plain capitalized imperatives (20/22 unprefixed, guide section 5), and `qvm:` is not a prefix it uses. The body was rewritten. The issue line is the bare `QubesOS/qubes-issues#9279` form the guide lists for related work, because the issue's own steps use a direct module call that this commit does not change. The PR title follows the subject.

## Tests and commit layout

The PR has no tests, and the repository has no automated tests: CI only builds. `tests/tests-salt-call` is a manual script that needs a live dom0. Its preferences case is disabled, it has no devices case, and it never checks the qube between the test-mode run and the real run (council round 1 corrected my first reading here). A harness entry would only print output a person reads, so there is no test to split out and no automated fixture to add one to. The layout stays one fix commit, as before. Verification is the end-to-end run of the built RPM (stock, patched, stock reinstalled, plus live-apply regression), re-run in this lane because the tree changed.

## Kept from earlier work

- The finding (Gemini 4 Carbon, EXP-U17) and the user report qubes-issues#9279.
- The detach note: `devices()` detach calls `DeviceAssignment(backend, port, devclass=...)`, and `DeviceAssignment.__init__` takes `(device, frontend_domain, options, mode)` in core-admin-client (checked at 1b6f690). So detach raises `TypeError` before `unassign()`. That is a separate bug and stays tracker-only. The guard on its `unassign()` stays, so that every mutating call in `devices()` honours test mode.
- Priority `[bug:mid]` from the earlier judge (JQ-EXP-U17-ver, Claude Opus 5.5): a user-reported bug, triaged P: default, no trust boundary crossed.
