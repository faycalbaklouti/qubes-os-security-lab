BLOCKING: none

NON-BLOCKING:
- The first body paragraph writes the same call two ways: `"secret+x"` is the raw argument, and `"+secret"` is the qrexec policy form. A reader has to work out that `"+secret"` doesn't match `"+secret+x"` (W9, one term per referent). The second paragraph already uses the policy form (`"+NAME"`, `"+NAME+deferred"`). | Use the policy form throughout: `so the argument "+secret+x" returns the feature "secret". A policy rule that denies "+secret" doesn't match it, and a later allow rule lets the call through.` This also fixes the vague `it` in "lets it through" (W7).
- `take "+deferred" after the feature name and ignore any other option` only hints at the case that matters: everything after the first `+` is dropped, including `deferred+x` (scratch-forms.txt, main: `test-feature+deferred+x -> 'active'`). | `accept "+deferred" after the feature name and ignore anything else there`.
- `A feature is then readable only as ...`: "readable" is an odd adjective for an API argument (W1). | `A feature can then be queried only as "+NAME" or "+NAME+deferred", so a policy can deny both.`
- In the test, `test-template2` only exists so the two templates hold different values, and nothing says so. A reviewer may ask why the test sets up a second template. Other tests in this file get by without comments, so this is optional. | Optional: rename the values to show the intent, for example `"from-active"` and `"from-template"` instead of `"active"` and `"deferred"`. Don't add a comment.

Decisions checked, with the maintainers' side:
- **Where the change goes.** It goes in `_get_template_feature_options()`, the one parser both methods share (admin.py:1426, calls at 1450 and 1509). It isn't duplicated, and no sibling parser exists: c62902d2 added this parser only, and misc.py has no option parsing. Maintainers would agree (guide §8, "a second place that computes what an existing function already does", #999).
- **How it's done.** It uses `self.enforce()` with a reason in the form `vm_shutdown` uses (admin.py:1280-1282, Ben's 0843cf91). The guide's Reuse row lists `self.enforce()` first, and Ben asked for messages that explain why a request is invalid (https://github.com/QubesOS/qubes-core-admin/pull/790). Option A is right.
- **Moving `active = False` out of the `if`.** This is required, not extra: `enforce` raises, so the only path that reaches that line is `deferred`. No line is unnecessary. The diff has 5 non-test lines, and `style_check --kind shape` shows 0 FAIL and 0 WARN on tree f2dd29ee.
- **What it leaves out.** An empty feature name, the character set, the other `CheckWith*` methods. Correct under C3.3: on main and with the fix, `+deferred` with an empty name already answers `QubesFeatureNotFoundError` (scratch-forms.txt). The handlers' comment "validation of self.arg done by qrexec-policy is enough" still holds for the feature name.
- **The exception.** `ProtocolError` is the repository's answer to a malformed request (guide §2, "Errors on API-reachable paths").
- **The test.** It's one test in `TC_00_VMs` at the free number 313, beside 310-312, using `call_mgmt_func` and `assertFalse(self.app.save.called)` like its neighbours. The loop over methods is an existing idiom in this file (6 `for method in` loops on main). On main it fails for the right reason: the `+deferred` assertion passes first, then line 2036 raises "ProtocolError not raised". So the fixture is sound and only the missing rejection fails. Mutation 1 shows the `+deferred` half guards the moved line. 20 test lines for 5 code lines is within C4.3.
- **Commits.** One commit, no `tests:` split. That's right for a 20-line test: Ben's split on #1006 was for a large suite (C4.7, guide §5: 73% of merged PRs are one commit).
- **Commit message.**
  - Subject: 40 characters, imperative, unprefixed and capitalised, like 69% of this repository's subjects.
  - Body: two short paragraphs of what was wrong and what is now accepted, longest line 69 characters, `Fixes QubesOS/qubes-issues#11374` last (the form the builder's notifier counts).
  - It makes no security claim beyond the policy-matching mechanism, which suits marmarek's `P: minor` label. `style_check --kind commit-msg` gives 0 failures and 0 warnings. The spaCy detectors were skipped, so I read the D0 checks by hand; the only findings are the W1/W7/W9 points above.

Trade-offs and the maintainers' side:
- **`enforce()` vs an explicit `raise`:** maintainers would take `enforce()`, matching `vm_shutdown`.
- **One test vs a first commit with only the existing-behaviour assertion:** one test in one commit, because the suite is small.
- **Unit cases for `+` and `+deferred+x` vs covering them in the scratch and live runs:** leave them out of the unit test, because they go through the same comparison (C4.3, tests sized to the behaviour).
- **Also rejecting an empty feature name vs leaving it alone:** leave it. It would be a second behaviour change on a read path, and today it already returns "not found".

CHOICE: A, as committed. Rejecting inside the shared parser with `self.enforce()` reuses the helper the guide names first, and matches the nearest code in the same file that checks `+` options (`vm_shutdown`, by a maintainer). It keeps the diff to 5 lines and fixes both methods in one place. C would add a hand-written `raise` this file doesn't use for argument checks, and B repeats the character check `AbstractQubesAPI.__init__()` already does and changes the empty-name answer.

VERDICT: ready after the non-blocking changes
