BLOCKING: none

NON-BLOCKING:
- The smallest fix is to save each local qube's firewall with expiring rules before any qube resumes. | `qubes/api/internal.py:413-421` does only that, reusing the [existing resume loop](https://github.com/QubesOS/qubes-core-admin/blob/e4f81ba169bc5cd467c26ab9cf7f2970497a07af/qubes/api/internal.py#L406-L418). Keep the exception handler so one unreadable firewall cannot prevent other qubes from resuming.
- `Firewall.save()` owns expiry filtering and scheduling (`qubes/firewall.py:517-560`). The only added selection is `qubes/api/internal.py:418`; line 419 delegates both operations. | No duplicate deadline calculation or scheduling code to remove. The existing `save()` schedules another callback without cancelling the old one, so repeated resumes can leave redundant callbacks pending.
- I searched for `_expire_rules`, `firewall.save()`, `firewall.rules`, expiry checks and task factories. | Keep `save()`. `_expire_rules()` additionally reloads the file. `on_firewall_changed()` and `reload_firewall_for_vm()` already propagate the update (`qubes/vm/mix/net.py:502-521,757-762`).
- `qubes/tests/api_internal.py:76,222-252` uses `create_mockvm()` and `call_mgmt_func()`. The negative assertion at line 249 checks the guard, but the test also checks ordering across qubes and actual resumption. | Delete no test or fixture. `TC_10_Firewall.test_004_save_skip_expired` already checks persistence of expired rules. The new test checks the suspend handler's responsibility.
- No existing operator, default, API contract or test assertion changes. The hook also reads halted and previously paused qubes' firewalls and saves those with expiring rules. | Keep the placement. Removing the save for still-valid temporary rules would leave their timers late after sleep.
- `commits.patch:35-38` gives an upper bound on enforcement delay that the timer alone cannot guarantee. The earlier live run recorded QubesDB removal at 0.9 seconds and enforcement about 30 seconds after wake-up. | Drop the precise enforcement bound. Keep the submission hold in `RESPONSES.md` until the revised tree has its own S3 evidence. This verdict covers code shape only.

CHOICE: n/a

VERDICT: ship
