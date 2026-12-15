# QubesOS/qubes-core-admin#1017: decision

Decision: **rewrite**, as a smaller revision. Written by Claude Fable 5.2 on 14 Dec 2026 (first version 14:32
UTC, before any code; this version 2026-12-14T16:07:59Z, after council round 1 and with the code written).

## The PR today

Head `fc22566c` on base `d6f47cb4`, one commit, +35 -2 in 2 files (`qubes/api/admin.py` +4 -2,
`qubes/tests/api_admin.py` +31). No review, no comment by a person; one Codecov bot comment. The linked issue
QubesOS/qubes-issues#11374 was labelled `P: minor` by marmarek on 13 Dec 00:18 UTC. The attribution record
names Gemini 4 Carbon and Claude Opus 5.5 as the writers of that commit, so its code has to be written again in
any case.

Symptom: `admin.vm.feature.CheckWithTemplate` and `CheckWithTemplateAndAdminVM` accept `<feature>+deferred`.
Any other text after the first `+` is ignored, so `secret+x` returns the value of `secret`. A qrexec policy
rule that denies the argument `+secret` doesn't match `+secret+x`, and a later allow rule lets it through.

## Maintainer-view note

1. Owner: `QubesAdminAPI._get_template_feature_options()` (`qubes/api/admin.py`) is the only place that
   splits the argument of both methods. It was added by Ben Grande in c62902d2 (Aug 2026).
2. Existing helper: `self.enforce(predicate, reason=...)` (`qubes/api/__init__.py:345`) raises
   `ProtocolError`.
3. Siblings: `vm_shutdown` is the one handler that already checks `+` options, with `self.enforce(...,
   reason="Argument must match: ...")`. `CheckWithNetvm` and `CheckWithAdminVM` take no option and pass
   `self.arg` unchanged. All four `CheckWith*` handlers carry the comment "validation of self.arg done by
   qrexec-policy is enough".
4. Places this patch changes: that function only.

## Why the code doesn't stay as it is

- `_validate_feature_name(untrusted_feature)` was added to the parser. `AbstractQubesAPI.__init__()` already
  limits every argument to the same characters, so after the split it only changes the answer for an empty name
  (`+deferred`: `QubesFeatureNotFoundError` on `main`, `ProtocolError` with the PR). That is a second
  behaviour change on a read path that upstream leaves to qrexec-policy, so it goes (code skill C3.3).
- The rejection is written out as `raise qubes.exc.ProtocolError("Invalid feature option")` where the file has
  a helper and a sibling that uses it.
- The test is 31 lines: it re-checks the plain argument and loops over four bad arguments, one of them the empty
  name above.
- The commit message says the code raises `qubes.exc.QubesValueError` (it raises `ProtocolError`), has
  300-character lines, backticks, and test notes including "Not tested on a live dom0".

## The revision

One commit on current `main` (54618967), fb193ce6: in `_get_template_feature_options()` an option other than
`deferred` ends the call with `ProtocolError` through `self.enforce()`; one test,
`test_313_feature_checkwithtemplate_options`, next to the other CheckWithTemplate tests.

| | PR today | revision |
|---|---|---|
| `git diff --shortstat` against the base | 2 files, +35 -2 | 2 files, +25 -2 |
| `qubes/api/admin.py` | +4 -2 | +5 -2 |
| `qubes/tests/api_admin.py` | +31 | +20 |

Duplication count (code skill C3.7): the comparison `untrusted_options == "deferred"`: 1 place on base, 1 on
head. No new helper, no new loop outside the test.

## Must keep working (checked before and after)

1. `CheckWithTemplate+<feature>` and `CheckWithTemplateAndAdminVM+<feature>` return the value.
2. `<feature>+deferred` returns the value from the template (not the active template) on both methods.
3. A missing feature still answers `QubesFeatureNotFoundError`, also with `+deferred`.
4. `qvm-features`, `qvm-ls`, starting and stopping a qube from dom0.

## Found on the way (not part of this PR)

- `release4.3` doesn't have the option parser: c62902d2 is only on `main` (`git branch -r --contains`). Qubes
  OS 4.3 isn't affected. Issue #11374 says "Qubes OS 4.3" and carries `affects-4.3`; the issue text needs that
  corrected by a judge.
- After the fix, `secret+deferred` still reads the feature (from the deferred template). A policy that denies by
  argument has to name both forms. That is how the option is designed; the commit message says so.
