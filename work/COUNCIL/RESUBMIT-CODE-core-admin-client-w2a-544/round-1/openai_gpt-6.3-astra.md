BLOCKING:
- `qubesadmin/tests/tools/qvm_start_daemon.py:817-824` | `test_044` creates a coroutine that the mocked `ensure_future` never schedules. Both tests pass on the reviewed tree, but Python 3.12.3 reports `RuntimeWarning: coroutine 'AsyncMockMixin._execute_mock_call' was never awaited`, traced to line 823 and the handler at line 899. | Drop the implicit asynchronous mock in favor of the existing plain mock idiom at lines 680-682. Keep the positive GUI assertion.

NON-BLOCKING:
- `qubesadmin/tools/qvm_start_daemon.py:887-888` | Keep both operator changes. Returning when the GUI service is disabled or the assigned GUI qube is elsewhere is the smallest fix. `main()` selects services at lines 1118-1129, `DAEMONLauncher.__init__()` stores them at line 549, and `on_domain_spawn()` owns this decision. The diff adds no second filter or scheduling site.
- Existing helpers and fixtures | I searched `enabled_services`, `guivm`, `on_domain_spawn`, `start_gui_for_stubdomain` and `ensure_future`. The [existing domain-start handler](https://github.com/QubesOS/qubes-core-admin-client/blob/e0746d6fe3540e4f0e8d62556d931290aa7f1511/qubesadmin/tools/qvm_start_daemon.py#L913-L919) uses the equivalent positive condition. No shared eligibility helper exists. The existing `QubesTestCase.expected_calls` fixture rejects unexpected requests at `qubesadmin/tests/__init__.py:201-202`.
- `qubesadmin/tests/tools/qvm_start_daemon.py:768-825` | Keep both behaviors. I reproduced `test_043` failing on the unchanged handler specifically on `CheckWithTemplate+gui`. `test_044` protects local HVM GUI startup against an unconditional return. Neither merely exercises a guard.
- Scope | No defaults, public interfaces, existing tests or GUI-enabled behavior change. The commit message incorrectly cites `on_domain_stopped()` as another service check. That handler performs cleanup without checking enabled services at lines 974-991. Drop that reference.

CHOICE: n/a

VERDICT: shrink
