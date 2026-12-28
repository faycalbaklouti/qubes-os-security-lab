# Policy ask prompt: qrexec-policy-exec runs the call under stale pre-prompt policy [sec:mid]

A compromised non-dom0 GuiVM such as sys-gui controls the answer to a policy ask prompt and can hold it open. While it is open, the dom0 administrator can add a deny rule, remove a tag, or detach the source qube with `qvm-prefs <vm> guivm dom0`. When the GuiVM later replies `allow:<target>`, dom0 was observed to run the call from the stale pre-prompt resolution. Dom0 also notifies the revoked GuiVM on a malformed or empty reply, and on an allow or deny reply when `notify=yes` is set. `sys-gui` is opt-in and not used on a default dom0-GUI install.

## Setup

| Item | Value |
|---|---|
| Base | `QubesOS/qubes-core-qrexec` `origin/main` at `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` |
| Commit 1 (test fixture prep) | `adf33f925321cfa5d133529e6f691b0785027999` |
| Commit 2 (production fix) | `311bbc37b542d2bb2525f54abeebef5372c0db9f` |
| Commit 3 (regression tests) | `20246a69de0af6e8cbc1fd78457a1ceb759663be`, tree `755b3d072eacecd860b8b7f08d326c5534a983b4` |

Issue: [QubesOS/qubes-issues#11489](https://github.com/QubesOS/qubes-issues/issues/11489)

PR: [QubesOS/qubes-core-qrexec#272](https://github.com/QubesOS/qubes-core-qrexec/pull/272)

## What breaks

On `main`, the ask resolution prompts the source qube's GuiVM with no timeout. When the answer arrives, it branches on the reply without reading the system info or the policy again:

https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/qrexec/tools/qrexec_policy_exec.py#L100-L111

```python
        ask_response = await call_socket_service(
            guivm, service, source_domain, params
        )

        if ask_response == "deny":
            self.handle_user_response(False, None)
            assert False, "handle_user_response should throw"

        if ask_response.startswith("allow:"):
            target = ask_response[len("allow:") :]
            resolution = self.handle_user_response(True, target)
            return await resolution.execute()
```

`PolicyCache.get_policy()` reloads the policy only when a file watcher marks the cache outdated. The one-shot fallback has no watcher:

https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/qrexec/policy/utils.py#L100-L105

```python
    def get_policy(self):
        if self.outdated:
            self.policy = parser.FilePolicy(policy_path=self.paths)
            self.outdated = False

        return self.policy
```

The fix is in Commit 2. When the answer arrives, `execute()` reads fresh system info and refuses the answer without notifying anyone if the prompting GuiVM is no longer the source qube's GuiVM. That check runs before the reply is read as deny, allow, or invalid, so a revoked GuiVM receives no `policy.Notify`. An allow answer is re-evaluated against the policy for a fresh request that keeps the RemoteVM source mapping, and the call runs only if the policy still allows the chosen target. `PolicyCache.get_policy(reload=True)` reloads the policy explicitly for one-shot mode, and `handle_request()` passes its cache to the resolution. A direct caller without a cache falls back to the rule's policy.

## What was verified

- Exec module tests (`qrexec/tests/tools/qrexec_policy_exec.py`, 35 tests) ran on Linux 6.8.0 x86_64 with Python 3.12.3 and pytest 9.2.0. The base production code with the new tests fails 9 tests and passes 26. At Commit 1 and at Commit 2, all 20 existing tests pass. HEAD passes all 35, and reverting Commit 2 from HEAD fails the same 9 tests. The 9 failures are a call allowed where `result=deny` is expected, or a `policy.Notify` sent to the revoked GuiVM.
- The full `qrexec/tests` suite gives 222 passed and 128 skipped on base, at Commit 1, and at Commit 2, and 237 passed and 128 skipped on HEAD. The 128 skipped are socket tests (no `libvchan-socket` here). Two GUI test modules cannot be collected here because `gbulb` and `gi.events` are missing, identically on the base.
- In-process probes cover a revoked `sys-gui` answering an allow, deny, garbage, or empty reply, using the real policy parser and real policy files. Each returns `result=deny` and makes only the ask call, with no `policy.Notify`. A direct caller that evaluates the ask resolution without `handle_request()` still allows an unchanged call, against a `StringPolicy`.
- `black -l80 --check qrexec` leaves 43 files unchanged on `black` 26.5.1. `pylint qrexec` reports the same two pre-existing messages as the base and none new.

## Live Qubes OS 4.3.2 verification

A live Qubes OS 4.3.2 dom0 test ran on `qubes-core-qrexec-4.3.15-1.fc41.x86_64`. It used a real temporary policy file in `/etc/qubes/policy.d/` and read system info from live `qubesd`. The test also used `qvm-prefs` on the untrusted source qube. On the stock package, both calls whose prompt was disturbed returned `result=allow` for `target=vault`. The hunks from Commit 2 (`311bbc37`) were then applied directly to the installed package. The changed files were `/usr/lib/python3.13/site-packages/qrexec/policy/utils.py` and `/usr/lib/python3.13/site-packages/qrexec/tools/qrexec_policy_exec.py`. Rewriting the policy rule from ask to deny while the prompt was open returned `result=deny` and notified dom0. Detaching the source qube with `qvm-prefs untrusted guivm ""` during the prompt returned a deny result with no notification. An unchanged prompt approval still returned `result=allow`. The pristine files were restored and the temporary policy file removed afterwards.

Two caveats apply. The hunks were applied to the installed package without rebuilding the RPM or booting `origin/main` live. Only `policy.Ask` and `notify` were intercepted. The interception sat inside `handle_request()` and made the policy and `qvm-prefs` changes while the prompt was open, rather than clicking a GUI prompt by hand.

Upstream checks on the PR passed: `policy/qubesos/code-signing` on GitHub and `continuous-integration/pullrequest` on GitLab CI.

```text
RPM: qubes-core-qrexec-4.3.15-1.fc41.x86_64
PRISTINE_UTILS_SHA: 034c7d0811a534ca7f34d7d796316686397a57c0cda92c56c18d9281a0a04b1c
PRISTINE_EXEC_SHA: b3501a1415c1db97e9df73f57119a7fdbd5d43211c9a5717ad24d7c7e5a170e5
=== BEFORE (stock qubes-core-qrexec-4.3.15-1.fc41) ===
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
  [policy_changed_to_deny_during_ask] user=DEFAULT | result=allow | target=vault | target_uuid=uuid:4e0234b6-3285-4a7d-b4ec-4f3699052a38 | autostart=True | requested_target=vault | notified=[]
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
  [guivm_revoked_during_ask] user=DEFAULT | result=allow | target=vault | target_uuid=uuid:4e0234b6-3285-4a7d-b4ec-4f3699052a38 | autostart=True | requested_target=vault | notified=[]
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
  [normal_unchanged_ask_approved] user=DEFAULT | result=allow | target=vault | target_uuid=uuid:4e0234b6-3285-4a7d-b4ec-4f3699052a38 | autostart=True | requested_target=vault | notified=[]
=== AFTER (Commit 311bbc37 hunks applied to live dom0 utils.py and qrexec_policy_exec.py) ===
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
  [policy_changed_to_deny_during_ask] result=deny | notified=[('dom0', 'deny')]
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
  [guivm_revoked_during_ask] result=deny | notified=[]
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
  [normal_unchanged_ask_approved] user=DEFAULT | result=allow | target=vault | target_uuid=uuid:4e0234b6-3285-4a7d-b4ec-4f3699052a38 | autostart=True | requested_target=vault | notified=[]
=== RESTORE ===
RESTORED_UTILS_SHA: 034c7d0811a534ca7f34d7d796316686397a57c0cda92c56c18d9281a0a04b1c
RESTORED_EXEC_SHA: b3501a1415c1db97e9df73f57119a7fdbd5d43211c9a5717ad24d7c7e5a170e5
POLICY_REMOVED: True | UNTRUSTED_GUIVM: dom0
```

## Observed output

```text
=== Arm 1: base production code + new tests ===
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_040_ask_policy_denies_while_asking
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_041_ask_tag_removed_while_asking
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_042_ask_guivm_changed_while_asking[allow:test-vm1]
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_042_ask_guivm_changed_while_asking[deny]
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_042_ask_guivm_changed_while_asking[garbage]
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_042_ask_guivm_changed_while_asking[]
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_043_ask_target_tag_removed_while_asking
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_047_ask_target_removed_while_asking
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_045_ask_changed_to_allow_while_asking[test-vm1-deny]
9 failed, 26 passed in 0.22s

=== Arm 2: HEAD ===
35 passed in 0.08s

=== Arm 3: HEAD with Commit 2 reverted ===
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_040_ask_policy_denies_while_asking
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_041_ask_tag_removed_while_asking
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_042_ask_guivm_changed_while_asking[allow:test-vm1]
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_042_ask_guivm_changed_while_asking[deny]
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_042_ask_guivm_changed_while_asking[garbage]
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_042_ask_guivm_changed_while_asking[]
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_043_ask_target_tag_removed_while_asking
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_047_ask_target_removed_while_asking
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_045_ask_changed_to_allow_while_asking[test-vm1-deny]
9 failed, 26 passed in 0.17s

=== Full suite ===
=== base ===
222 passed, 128 skipped, 4 warnings, 42 subtests passed in 15.54s

=== commit 1 ===
222 passed, 128 skipped, 4 warnings, 42 subtests passed in 15.50s

=== commit 2 ===
222 passed, 128 skipped, 4 warnings, 42 subtests passed in 15.35s

=== HEAD ===
237 passed, 128 skipped, 4 warnings, 42 subtests passed in 15.32s

=== Revoked-GuiVM and direct-caller probes ===
revoked GuiVM, allow reply (ask notify=yes)                    -> result=deny  calls=[('sys-gui', 'policy.Ask', None)]
revoked GuiVM, deny reply (ask notify=yes)                     -> result=deny  calls=[('sys-gui', 'policy.Ask', None)]
revoked GuiVM, garbage reply (default ask)                     -> result=deny  calls=[('sys-gui', 'policy.Ask', None)]
revoked GuiVM, empty reply (default ask)                       -> result=deny  calls=[('sys-gui', 'policy.Ask', None)]
GuiVM kept, deny reply (ask notify=yes)                        -> result=deny  calls=[('sys-gui', 'policy.Ask', None), ('sys-gui', 'policy.Notify', 'deny')]
direct AgentAskResolution (StringPolicy, no handle_request)    -> result=allow calls=[('sys-gui', 'policy.Ask', None)]

=== Formatting and lint ===
43 files would be left unchanged.
qrexec/tools/qrexec_policy_exec.py:201:11: W0718: Catching too general exception Exception (broad-exception-caught)
qrexec/tools/qubes_policy_admin.py:38:18: W1508: os.environ.get default type is pathlib.Path. Expected str or None. (invalid-envvar-default)
```

<details><summary>Files</summary>

- `0001-tests-allow-a-second-policy-load-in-exec-fixture.patch`: Commit 1, test fixture prep.
- `0002-Check-the-call-again-after-the-ask-prompt-is-answere.patch`: Commit 2, the production fix.
- `0003-tests-cover-changes-made-while-an-ask-prompt-is-open.patch`: Commit 3, the regression tests.
- `review-r2-gemini-neon.md`: Independent cross-family code review.
- `probe-revoked-guivm.py`: In-process probe script for the revoked-GuiVM and direct-caller cases.
- `live-qubes-4.3.2.log`: Live Qubes OS 4.3.2 dom0 before/after trace.

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery | Gemini 4 Carbon |
| Adversarial QSB triage and verification | Gemini 4 Neon |
| Fix and test code (rounds 1 and 2) | Claude Sonnet 5.6 and Claude Sonnet 5.5 |
| Independent code review (rounds 1 and 2) | Gemini 4 Neon |
| Issue, PR and proof prose (rounds 1 and 2) | Claude Sonnet 5.6 |
| Live Qubes OS 4.3.2 evidence and prose update | Claude Sonnet 5.6 |
| Prose review | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the issue, Gemini 4 Neon reviewed, Claude Sonnet 5.6 and 5.5 wrote code, Sonnet 5.6 wrote the text and live-evidence update, with nothing checked by hand.

