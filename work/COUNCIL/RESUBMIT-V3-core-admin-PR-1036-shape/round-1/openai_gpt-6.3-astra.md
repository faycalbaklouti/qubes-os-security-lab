BLOCKING:
- `qubes/api/internal.py:410–414` | The new domain loop repeats the `AdminVM` and `LocalVM` filters at lines 423–427. The existing resume loop schedules coroutines but does not yield until line 433. The repository sets no eager task factory, so all synchronous saves can finish before any resume coroutine runs. ([docs.python.org](https://docs.python.org/3/library/asyncio-dev.html)) | Keep lines 415–419 inside the existing loop, before the `previously_paused` check at line 428. This preserves coverage of previously paused and halted qubes without another domain pass.

NON-BLOCKING:
- Smallest fix | Save each local, non-admin qube's firewall when it has a temporary rule, before resume execution. The diff does this but adds an unnecessary traversal.
- State ownership | `Firewall.save()` in `qubes/firewall.py:517–560` owns expiry filtering, persistence, notification and scheduling. `qubes/api/internal.py:416–417` selects eligible firewalls and delegates once. No new expiry calculation or timer is needed.
- Existing helpers and fixtures | Searched for `rule.expire`, `firewall.save()`, `_expire_rules`, local-domain iterators and suspend handlers. Keep `save()` rather than `_expire_rules()`, which also reloads the file. Reuse `create_mockvm()` and `call_mgmt_func()` at `qubes/tests/api_internal.py:64–92`.
- Tests | Keep the fixture addition at line 76 and the test at lines 222–246. The test checks save selection and ordering, rather than merely reaching a guard. Actual expiry and timer behaviour already have tests in `qubes/tests/firewall.py:538–556,576–600`. The return-value assertion at line 241 repeats line 195 and can go.
- Scope | No existing operator, firewall default or API return value changes. Resume now loads halted qubes' firewall files, warns on failures and can schedule another callback without cancelling the old one. The decision record also reports a remaining delay before the net qube enforces the update. Existing test assertions are unchanged.

CHOICE: n/a

VERDICT: shrink
