# Plan: revision of QubesOS/qubes-core-admin#1017

Author: Claude Fable 5.2. Base: `main` 54618967. Current PR: head fc22566c, +35 -2 (`pr-1017-current.patch`).
Revised on 2026-12-14T16:07:13Z after council round 1; the decision is at the end.

## Problem

`admin.vm.feature.CheckWithTemplate` and `CheckWithTemplateAndAdminVM` take `<feature>+deferred`. Any
other text after the first `+` is ignored, so `secret+x` returns the feature `secret`. A qrexec policy rule
that denies the argument `+secret` doesn't match `+secret+x`, and a later allow rule lets it through. The
parser (c62902d2) is absent from `release4.3` (d092db8b), so Qubes OS 4.3 isn't affected.

## Options

A. Reject in the parser with the existing helper, nothing else. In `_get_template_feature_options()`:

       self.enforce(
           untrusted_options == "deferred",
           reason="Option must match: deferred",
       )
       active = False

B. The current PR: `if untrusted_options != "deferred": raise qubes.exc.ProtocolError("Invalid feature
   option")`, plus `_validate_feature_name(untrusted_feature)` for every call, and a 31-line test with four
   bad arguments.

C. As A, with `else: raise qubes.exc.ProtocolError(...)` under the existing `if` instead of the helper.

## Trade-offs

- Both methods already share the option parser, so one check there covers both.
- B's `_validate_feature_name()` repeats the character check that `AbstractQubesAPI.__init__()` runs on
  every argument (`qubes/api/__init__.py:207-219`). After the split it only adds a rejection of an empty
  name, which is a second behaviour change on a read path whose handlers say "validation of self.arg done by
  qrexec-policy is enough".
- A vs C: C adds two lines and leaves the existing two alone. A uses `self.enforce()`, as the one handler that
  already checks `+` options does: `vm_shutdown`, "Argument must match: ..." (Ben Grande, 0843cf91). A moves
  `active = False` out of the `if`, so the test has to show that `+deferred` still selects the template.
- The exception: `ProtocolError` is what the repository uses for a malformed request; qubesd logs it and
  answers the caller (`qubes/api/__init__.py:485`).

## What the maintainers would prefer, with evidence

A. The guide's reuse row names `self.enforce()` first, and the nearest code doing the same job in this file
uses it with a reason in the same form:
https://github.com/QubesOS/qubes-core-admin/blob/54618967645f712a6cab3f412b29584d8a2a75d1/qubes/api/admin.py#L1274-L1285
The reason text follows Ben Grande's "Please adjust the message to explain why the request is invalid."
(https://github.com/QubesOS/qubes-core-admin/pull/790). All three critics of round 1 chose A.

## Test

One test in `TC_00_VMs`, `test_313_feature_checkwithtemplate_options`: the qube's active template and its
template hold different values; on both methods `+deferred` returns the template's value and `+invalid`
raises `ProtocolError`; nothing is saved. On `main` it fails with "ProtocolError not raised".

## Commit

One commit on current `main`, replacing fc22566c. Subject "Reject unknown CheckWithTemplate options" (40
characters, no prefix). Body: what is accepted today and what that does to a deny rule; then that only
`deferred` is accepted, so a feature is readable as `+NAME` and `+NAME+deferred` and a policy can deny
both. `Fixes QubesOS/qubes-issues#11374` last.

## Verification

- Unit: the test in three arms (fix, `qubes/api/admin.py` from `main`, fix again) and two mutations.
- CI's commands on `main` and on the commit: `./run-tests`, `black -l80 --check --diff qubes`,
  `python3 -m pylint qubes`, `mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes`.
- Live: `qubes-core-dom0` RPMs built from the repository's spec for the tree without the commit, with it, and
  without it again, installed in turn on a Qubes OS 4.3.2 dom0. A qube calls both methods through qrexec under a
  policy with a deny rule for `+<feature>` followed by an allow rule: `<feature>`, `+deferred`, `+x`,
  `+`, `+deferred+x`, a missing feature. Regression: `qvm-features`, `qvm-ls`, start and stop of a qube.

## Not in this revision

Nothing about `+deferred` itself, the feature-name character set, an empty feature name, or the other
`CheckWith*` methods.

## Decision (after round 1)

Option A, one commit, one test. Every point of the round is answered in
`/srv/lanes/council/RCW2B-1017/round-1/RESPONSES.md`. Rejected with reasons there: a separate first commit for
the `+deferred` assertion, and a new rejection of an empty feature name.
