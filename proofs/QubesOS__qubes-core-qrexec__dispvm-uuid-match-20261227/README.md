# A qrexec rule denying a disposable template by UUID is ignored when a call targets @dispvm [sec:low]

A compromised source qube controls the target of a qrexec call. When the target is a disposable VM, the call skips a policy rule that denies or asks on the source qube's default disposable template by UUID. The call runs under a later allow rule instead and reaches the template the rule tried to deny or ask about, with no prompt. The real policy parser confirmed the bypass.

## Setup

| Item | Value |
|---|---|
| Base | `QubesOS/qubes-core-qrexec` `origin/main` at `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770`, tree `91aeb9e1215c33073f19b513241135b1c946d93f` |
| Commit 1 (production fix) | `8dcc0ebeb0e96b083ab7c0a0fa8f6bf0b53e7ee2`, tree `738a3033cbe78d3d1e4c0c858b550e2e32e60543` |
| Commit 2 (regression tests) | `80a8e59df397b0636939b6ec7e214818475224e7`, tree `16cfb843f3b1696a9c6ea7413064d81637ae468a` |
| Affected release branch | `origin/release4.3` at `205db68abd6d89dff1bc03bce8ce0c88749b7248` (Qubes OS 4.3.2) |

Issue: [QubesOS/qubes-issues#11500](https://github.com/QubesOS/qubes-issues/issues/11500)

PR: [QubesOS/qubes-core-qrexec#275](https://github.com/QubesOS/qubes-core-qrexec/pull/275)

## What breaks

On main, the disposable template comparison passes the full rule and the resolved template to `match_strings` without stripping the `@dispvm:` prefix:

https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/qrexec/policy/parser.py#L651-L664

```python
        if isinstance(other, DispVM) and source is not None:
            other_template = other.get_dispvm_template(
                source, system_info=system_info
            )
            if other_template is None:
                return False
            return match_strings(
                system_info["domains"],
                self,
                other_template,
            )
        if not isinstance(other, DispVMTemplate):
            return False  # not a disposable VM template
        return match_strings(system_info["domains"], self[8:], other[8:])
```

`match_strings` resolves a UUID only when one of its arguments starts with `uuid:`:

https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/qrexec/policy/parser.py#L231-L244

```python
def match_strings(info: SystemInfo, self: str, other: str) -> bool:
    if self.startswith("uuid:"):
        if other.startswith("uuid:"):
            return self == other
        try:
            return self[5:] == info[str(other)]["uuid"]
        except KeyError:
            return False
    if other.startswith("uuid:"):
        try:
            return other[5:] == info[str(self)]["uuid"]
        except KeyError:
            return False
    return self == other
```

Both arguments keep the `@dispvm:` prefix in the first branch, so the UUID check never runs and plain string equality returns false for every UUID. The `DispVMTemplate` branch at line 664 strips the prefix on both sides and works.

Rules that name the template directly match it, and only the bare `@dispvm` target slips through. An ask rule above `@anyvm @dispvm allow` skips the prompt the same way. Seven shipped rules in `90-default.policy` allow `@anyvm @dispvm` on main and on the 4.3 release branch:

- `qubes.GetImageRGBA`
- `qubes.OpenInVM`
- `qubes.OpenURL`
- `qubes.StartApp`
- `qubes.VMShell`
- `qubes.VMExec`
- `qubes.VMExecGUI`

The same code is on the 4.3 release branch at `205db68abd6d`. Open PR [QubesOS/qubes-core-qrexec#250](https://github.com/QubesOS/qubes-core-qrexec/pull/250) filters ask targets through the same check, so this also affects it.

## Fix

Commit 1 resolves the template through the existing `get_dispvm_template()` call and lets the existing template branch handle it. The duplicate comparison is deleted, so the prefix is stripped on both sides for both branches:

```python
        if isinstance(other, DispVM) and source is not None:
            other = other.get_dispvm_template(source, system_info=system_info)
        if not isinstance(other, DispVMTemplate):
            return False  # not a disposable VM template
        return match_strings(system_info["domains"], self[8:], other[8:])
```

The parameter takes `Optional[str]` so the reassignment adds no new mypy errors, matching the `AdminVM.match` signature.

Commit 2 adds `TC_40_evaluate.test_056_eval_dispvm_uuid_rule_above_anyvm` in `qrexec/tests/policy/parser.py`. It runs five subtests with a deny, ask or allow rule for the UUID form above `@anyvm @dispvm allow`:

- deny with the default template's UUID, the call is denied
- ask with the default template's UUID, the call asks
- allow with the default template's UUID, the rule matches
- deny with a different UUID, the lower allow rule matches
- deny with the default template's UUID from a source without a default template, the rule does not match

Each subtest checks `find_matching_rule` against the expected rule before `evaluate`.

## What was verified

- The real policy parser on the base commit returns an allow resolution for a call to `@dispvm` under a deny rule for the default template's UUID. The UUID and name forms of the target are denied on the base and at HEAD. At HEAD the bare target is denied too.
- With only Commit 2 applied, the new test fails 3 of its 5 subtests, passes at HEAD, and fails again when Commit 1 is reverted. The passing subtests are the mismatched UUID and the source without a default template.
- The non-socket suites give 174 passed and 134 skipped on the base and 175 passed and 134 skipped at HEAD. The `--ignore` list drops four modules that need missing dependencies, and `SKIP_SOCKET_TESTS=1` skips the 128 socket tests.
- `black -l80 --check qrexec` leaves 43 files unchanged.
- `pylint qrexec/policy/parser.py` rates 10.00/10.
- `mypy qrexec` reports the same 42 pre-existing errors on the base and at HEAD, with the line shift only.
- `git apply` of both patches onto a fresh clone at the base commit reproduces the final tree `16cfb843f3b1696a9c6ea7413064d81637ae468a`.
- Replaying both patches on a fresh clone at the base commit produces trees `738a3033cbe7` and `16cfb843f3b1`.
- An independent cross-family review replayed both patches with `git am` and matched both commit trees. It checked the 24-case comparison matrix and confirmed the fix and tests pass.
- A live run on Qubes OS 4.3.2 dom0 with `qubes-core-qrexec-4.3.15-1.fc41.x86_64` showed the deny rule skipped on the stock package and the call denied once Commit 1's hunk was applied. See [Live Qubes OS 4.3.2 verification](#live-qubes-os-432-verification) for the exact scope and trace.
- Upstream GitLab CI passed.

## Observed output

```text
$ cd /tmp/qrexec-dispvm-uuid-check-20261227/base && PYTHONDONTWRITEBYTECODE=1 python3 -c 'from qrexec import exc
from qrexec.policy import parser
from qrexec.tests.policy.parser import _SYSTEM_INFO, patch_system_info
si = patch_system_info(_SYSTEM_INFO)
u = _SYSTEM_INFO["domains"]["default-dvm"]["uuid"]
p = parser.StringPolicy(policy=f"qubes.VMShell * test-vm3 @dispvm:uuid:{u} deny\nqubes.VMShell * @anyvm @dispvm allow\n")
for t in [f"@dispvm:uuid:{u}", "@dispvm:default-dvm", "@dispvm"]:
    req = parser.Request("qubes.VMShell", "+arg", "test-vm3", t, system_info=si)
    try:
        r = p.evaluate(req); print(f"{t}: {type(r).__name__} target={r.target}")
    except exc.AccessDenied as e:
        print(f"{t}: AccessDenied: {e}")'
@dispvm:uuid:f3e538bd-4427-4697-bed7-45ef3270df21: AccessDenied: denied by policy __main__[in-memory]:1
@dispvm:default-dvm: AccessDenied: denied by policy __main__[in-memory]:1
@dispvm: AllowResolution target=@dispvm:default-dvm

$ cd /tmp/qrexec-dispvm-uuid-check-20261227/head && PYTHONDONTWRITEBYTECODE=1 python3 -c 'from qrexec import exc
from qrexec.policy import parser
from qrexec.tests.policy.parser import _SYSTEM_INFO, patch_system_info
si = patch_system_info(_SYSTEM_INFO)
u = _SYSTEM_INFO["domains"]["default-dvm"]["uuid"]
p = parser.StringPolicy(policy=f"qubes.VMShell * test-vm3 @dispvm:uuid:{u} deny\nqubes.VMShell * @anyvm @dispvm allow\n")
for t in [f"@dispvm:uuid:{u}", "@dispvm:default-dvm", "@dispvm"]:
    req = parser.Request("qubes.VMShell", "+arg", "test-vm3", t, system_info=si)
    try:
        r = p.evaluate(req); print(f"{t}: {type(r).__name__} target={r.target}")
    except exc.AccessDenied as e:
        print(f"{t}: AccessDenied: {e}")'
@dispvm:uuid:f3e538bd-4427-4697-bed7-45ef3270df21: AccessDenied: denied by policy __main__[in-memory]:1
@dispvm:default-dvm: AccessDenied: denied by policy __main__[in-memory]:1
@dispvm: AccessDenied: denied by policy __main__[in-memory]:1

$ cd /tmp/qrexec-dispvm-uuid-check-20261227/base-tests && PYTHONDONTWRITEBYTECODE=1 python3 -m unittest -v qrexec.tests.policy.parser.TC_40_evaluate.test_056_eval_dispvm_uuid_rule_above_anyvm 2>&1 | grep -E '^FAIL:|^Ran |^FAILED'
FAIL: test_056_eval_dispvm_uuid_rule_above_anyvm (qrexec.tests.policy.parser.TC_40_evaluate.test_056_eval_dispvm_uuid_rule_above_anyvm) (action='deny', source='test-vm3', uuid='f3e538bd-4427-4697-bed7-45ef3270df21')
FAIL: test_056_eval_dispvm_uuid_rule_above_anyvm (qrexec.tests.policy.parser.TC_40_evaluate.test_056_eval_dispvm_uuid_rule_above_anyvm) (action='ask', source='test-vm3', uuid='f3e538bd-4427-4697-bed7-45ef3270df21')
FAIL: test_056_eval_dispvm_uuid_rule_above_anyvm (qrexec.tests.policy.parser.TC_40_evaluate.test_056_eval_dispvm_uuid_rule_above_anyvm) (action='allow', source='test-vm3', uuid='f3e538bd-4427-4697-bed7-45ef3270df21')
Ran 1 test in 0.001s
FAILED (failures=3)

$ cd /tmp/qrexec-dispvm-uuid-check-20261227/head && PYTHONDONTWRITEBYTECODE=1 python3 -m pytest -p no:cacheprovider -q -o 'python_files=*.py' qrexec/tests/policy/parser.py -k 'test_056_eval_dispvm_uuid_rule_above_anyvm' 2>&1 | tail -1
1 passed, 108 deselected in 0.08s

$ cd /tmp/qrexec-dispvm-uuid-check-20261227/base && SKIP_SOCKET_TESTS=1 PYTHONDONTWRITEBYTECODE=1 python3 -m pytest -p no:cacheprovider -q -o 'python_files=*.py' qrexec/tests --ignore=qrexec/tests/gtkhelpers.py --ignore=qrexec/tests/rpcconfirmation.py --ignore=qrexec/tests/server.py --ignore=qrexec/tests/tools/qrexec_policy_daemon.py 2>&1 | tail -1
174 passed, 134 skipped, 16 warnings in 3.73s

$ cd /tmp/qrexec-dispvm-uuid-check-20261227/head && SKIP_SOCKET_TESTS=1 PYTHONDONTWRITEBYTECODE=1 python3 -m pytest -p no:cacheprovider -q -o 'python_files=*.py' qrexec/tests --ignore=qrexec/tests/gtkhelpers.py --ignore=qrexec/tests/rpcconfirmation.py --ignore=qrexec/tests/server.py --ignore=qrexec/tests/tools/qrexec_policy_daemon.py 2>&1 | tail -1
175 passed, 134 skipped, 16 warnings in 3.65s

$ cd /tmp/qrexec-dispvm-uuid-check-20261227/head && black -l80 --check qrexec 2>&1 | tail -1
43 files would be left unchanged.
$ cd /tmp/qrexec-dispvm-uuid-check-20261227/head && pylint qrexec/policy/parser.py 2>&1 | grep rated
Your code has been rated at 10.00/10 (previous run: 10.00/10, +0.00)
$ cd /tmp/qrexec-dispvm-uuid-check-20261227/head && mypy qrexec 2>&1 | tail -1
Found 42 errors in 9 files (checked 22 source files)
```

## Live Qubes OS 4.3.2 verification

A live run on Qubes OS 4.3.2 dom0 with `qubes-core-qrexec-4.3.15-1.fc41.x86_64` used the installed package. It queried the running policy daemon over the policy socket. The call came from sys-firewall to a bare disposable target. The temporary deny rule for the default disposable template's UUID sat above the shipped allow rule for any source and any disposable target. On the stock package the call resolved to `result=allow` with `target=@dispvm:default-dvm`. The hunk from Commit 1 was then applied directly to the installed parser and the daemon was restarted. The call resolved to `result=deny`. An ask match also returns `result=deny` because `policy.EvalSimple` treats ask as deny. A deny on a different UUID and the `qubes.NotifyUpdates` call stayed `result=allow`. The temporary policy was removed and the pristine parser was restored, SHA-256 `15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e`.

This run applied the hunk directly to the installed file. It did not rebuild the RPM or boot `origin/main` live.

```text
=== BEFORE (stock qubes-core-qrexec-4.3.15-1.fc41) ===
  deny_match_full: user=DEFAULT | result=allow | target=@dispvm:default-dvm | target_uuid=@dispvm:uuid:9b573ec1-2b09-4d00-b24a-3ec237306359 | autostart=True | requested_target=@dispvm
  deny_match_eval: result=allow
  ask_match_eval: result=allow
  mismatch_ctrl_full: user=DEFAULT | result=allow | target=@dispvm:default-dvm | target_uuid=@dispvm:uuid:9b573ec1-2b09-4d00-b24a-3ec237306359 | autostart=True | requested_target=@dispvm
  normal_notifyupdates: user=DEFAULT | result=allow | target=dom0 | autostart=True | requested_target=dom0
=== AFTER (Commit 1 hunk applied to live qubes-qrexec-policy-daemon) ===
  deny_match_full: result=deny
  deny_match_eval: result=deny
  ask_match_eval: result=deny
  mismatch_ctrl_full: user=DEFAULT | result=allow | target=@dispvm:default-dvm | target_uuid=@dispvm:uuid:9b573ec1-2b09-4d00-b24a-3ec237306359 | autostart=True | requested_target=@dispvm
  normal_notifyupdates: user=DEFAULT | result=allow | target=dom0 | autostart=True | requested_target=dom0
RESTORED_PRISTINE_SHA: 15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e
```

<details><summary>Files</summary>

- `0001-policy-match-dispvm-uuid-rules-against-dispvm-target.patch`: Commit 1, the production fix.
- `0002-tests-cover-dispvm-uuid-rules-matching-dispvm-target.patch`: Commit 2, the regression tests.
- `live-qubes-4.3.2.log`: live Qubes OS 4.3.2 dom0 before/after trace.
- `review-r2-gemini-neon.md`: independent cross-family code review.

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery | Gemini 4 Carbon and Gemini 4 Neon |
| Adversarial QSB triage and verification | Gemini 4 Neon |
| Fix and test code | Claude Sonnet 5.6 |
| Independent code review (Round 1 and Round 2) | Gemini 4 Neon |
| Issue, PR and proof prose | Claude Sonnet 5.6 |
| Prose review | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon and Gemini 4 Neon found, triaged, verified and reviewed it, Claude Sonnet 5.6 wrote the code, tests and this text, and no step was checked by hand.
