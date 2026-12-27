# RemoteVM calls to dom0 are attributed to the relay qube [sec:mid]

An untrusted RemoteVM behind a local relay qube reaches dom0 services attributed to the relay qube. The RemoteVM controls its qrexec calls, and a call to dom0 is allowed by policy, but the policy response carries no requested source, so `qrexec-daemon` falls back to the relay name. The dom0 service sees the relay qube as the caller, and so does `qubesd`. This affects every RemoteVM to dom0 call over the healthy policy service, with no race or outage needed. A RemoteVM is opt-in and not used on a default install. A unit test on the real policy parser confirmed the missing line.

## Setup

| Item | Value |
|---|---|
| Base | `QubesOS/qubes-core-qrexec` `origin/main` at `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770`, tree `91aeb9e1215c33073f19b513241135b1c946d93f` |
| Commit 1 (production fix) | `b300137a399b70066a7576f991dfeb30ff8e1d09`, tree `65d42efc576465884b88dc997ae3721816d27bd4` |
| Commit 2 (regression tests) | `711ae41a78bcc55d39bde8c177c9fdd67e64f812`, tree `ed0bfcef6c411751220024c3ab9f039f25c58909` |

Issue: [QubesOS/qubes-issues#ISSUE_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_NUM)

PR: [QubesOS/qubes-core-qrexec#PR_NUM](https://github.com/QubesOS/qubes-core-qrexec/pull/PR_NUM)

## What breaks

On `main`, the dom0 response is built, as shown below, and that response has no requested source line:

https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/qrexec/policy/parser.py#L808-L819

```python
        # Adminvm/dom0 special case
        if is_dom0(target):
            lines.extend(
                [
                    f"user={self.user or 'DEFAULT'}",
                    "result=allow",
                    "target=dom0",
                    f"autostart={self.autostart}",
                    f"requested_target={request.target}",
                ]
            )
            return "\n".join(lines)
```

The disposable, RemoteVM and regular VM branches of the same method emit `policy_source={request.source}` when the request has a requested source. Without the line, `qrexec-daemon` uses `remote_domain_name`, which for a RemoteVM is its local relay qube:

https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/daemon/qrexec-daemon.c#L1213-L1219

```c
    /* If source domain is not provided by policies, use remote domain name*/
    const char *source_domain = NULL;
    if (policy_source) {
        source_domain = policy_source;
    } else {
        source_domain = remote_domain_name;
    }
```

That source domain is passed to executable dom0 services as `QREXEC_REMOTE_DOMAIN` and to `qubesd` as the source argument of its socket protocol. With the shipped `90-default.policy`, a compromised RemoteVM can tamper with the relay qube's `.desktop` menu templates through the menu sync service. It can also set or clear updates-available on the relay qube or its template through the update notification service, and have registered argument policy and admin calls treat the relay qube as the caller. The same omission is on `origin/release4.3` at `205db68abd6d`.

The effect on `qubes.ReceiveUpdates` is bounded: a RemoteVM that matches the update qube gate still needs an active dom0 update run. The handler verifies every RPM with `rpmcanon` and `rpmkeys -K`, so this does not let a RemoteVM install unsigned packages.

The fix is in Commit 1. It adds the missing two lines to the dom0 branch so that the response carries `policy_source` whenever the request has a requested source, matching the other branches. Commit 2 adds a test for a RemoteVM call to dom0, the admin VM alias, the dom0 UUID, a redirect and an ask prompt. The test also checks a call without a requested source, which must still omit the line.

## What was verified

- On the base commit with only the test commit applied, `test_137_execute_remotevm_to_dom0_policy_source` fails because the response lacks `policy_source=test-remotevm1`. The rest of `qrexec/tests/policy/parser.py` passes: 1 failed, 108 passed.
- With Commit 1 alone, the policy and tools suites (without `qrexec_policy_daemon.py`) pass 174 tests and skip 6. The 6 skipped are async policy cache tests that need `pytest-asyncio`, which this host lacks.
- At HEAD, the same suites give 175 passed and 6 skipped, and the new test passes.
- `black -l80 --check qrexec` leaves 43 files unchanged on black 26.12.0. `pylint qrexec` reports the same two pre-existing messages as the base and none new.
- An independent review replayed both patches with matching trees and ran the three arms. It also compiled the C response parser with ASan and UBSan, and checked every RemoteVM to dom0 target, redirect and ask variant.

Not run: a live Qubes OS 4.3.2 RemoteVM end-to-end test. The PR stays a draft until one passes.

## Observed output

```text
$ cd /tmp/qubes-core-qrexec-base-with-tests && PYTHONDONTWRITEBYTECODE=1 pytest -o python_files=*.py -v qrexec/tests/policy/parser.py -k test_137 2>&1 | tail -32
        for policy_str, target, requested_target in cases:
            with self.subTest(target=target):
                result = asyncio.run(
                    self._execute_dom0_policy_source(
                        policy_str, target, "test-remotevm1"
                    )
                )
>               self.assertEqual(
                    result,
                    "\n".join(
                        [
                            "user=DEFAULT",
                            "result=allow",
                            "target=dom0",
                            "autostart=True",
                            f"requested_target={requested_target}",
                            "policy_source=test-remotevm1",
                        ]
                    ),
                )
E               AssertionError: 'user[42 chars]tart=True\nrequested_target=dom0' != 'user[42 chars]tart=True\nrequested_target=dom0\npolicy_source=test-remotevm1'
E                 user=DEFAULT
E                 result=allow
E                 target=dom0
E                 autostart=True
E                 requested_target=dom0
E               + policy_source=test-remotevm1

qrexec/tests/policy/parser.py:2812: AssertionError
=========================== short test summary info ============================
FAILED qrexec/tests/policy/parser.py::TC_40_evaluate::test_137_execute_remotevm_to_dom0_policy_source
====================== 1 failed, 108 deselected in 0.26s =======================

$ cd /tmp/qubes-core-qrexec-commit-1 && PYTHONDONTWRITEBYTECODE=1 pytest -o python_files=*.py -q qrexec/tests/policy qrexec/tests/tools --ignore=qrexec/tests/tools/qrexec_policy_daemon.py 2>&1 | grep -E 'pytest/python.py:183|anyio|pytest-asyncio|pytest-tornasync|pytest-trio|pytest-twisted|warnings.warn|Docs:|passed'
  /usr/lib/python3/dist-packages/_pytest/python.py:183: PytestUnhandledCoroutineWarning: async def functions are not natively supported and have been skipped.
    - anyio
    - pytest-asyncio
    - pytest-tornasync
    - pytest-trio
    - pytest-twisted
    warnings.warn(PytestUnhandledCoroutineWarning(msg.format(nodeid)))
-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
174 passed, 6 skipped, 16 warnings in 4.26s

$ cd /tmp/qubes-core-qrexec-head && PYTHONDONTWRITEBYTECODE=1 pytest -o python_files=*.py -v qrexec/tests/policy/parser.py -k test_137 2>&1 | grep -E 'collected|PASSED|passed'
collecting ... collected 109 items / 108 deselected / 1 selected
qrexec/tests/policy/parser.py::TC_40_evaluate::test_137_execute_remotevm_to_dom0_policy_source PASSED [100%]
====================== 1 passed, 108 deselected in 0.15s =======================

$ cd /tmp/qubes-core-qrexec-head && PYTHONDONTWRITEBYTECODE=1 pytest -o python_files=*.py -q qrexec/tests/policy qrexec/tests/tools --ignore=qrexec/tests/tools/qrexec_policy_daemon.py 2>&1 | grep -E 'passed'
175 passed, 6 skipped, 16 warnings in 4.22s

$ cd /tmp/qubes-core-qrexec-head && black -l80 --check qrexec 2>&1 | tail -1
43 files would be left unchanged.
$ cd /tmp/qubes-core-qrexec-head && pylint qrexec 2>&1 | grep -E 'W[0-9]{4}|rated'
qrexec/tools/qrexec_policy_exec.py:154:11: W0718: Catching too general exception Exception (broad-exception-caught)
qrexec/tools/qubes_policy_admin.py:38:18: W1508: os.environ.get default type is pathlib.Path. Expected str or None. (invalid-envvar-default)
Your code has been rated at 9.99/10 (previous run: 9.99/10, +0.00) -- below fail-under threshold (10)
```

<details><summary>Files</summary>

- `0001-policy-include-policy_source-in-dom0-allow-resolutio.patch`: Commit 1, the production fix.
- `0002-tests-cover-policy_source-for-RemoteVM-to-dom0-calls.patch`: Commit 2, the regression tests.
- `review-gemini-neon.md`: independent cross-family code review.

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery | Gemini 4 Carbon and Gemini 4 Neon |
| Adversarial QSB triage and verification | Gemini 4 Neon |
| Fix and test code | Claude Sonnet 5.6 |
| Independent code review | Gemini 4 Neon |
| Issue, PR and proof prose | Claude Sonnet 5.6 |
| Prose review | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon and Gemini 4 Neon found the issue, and Gemini 4 Neon triaged, verified and reviewed it. Claude Sonnet 5.6 wrote the code, tests and this text, and no step was checked by hand.
