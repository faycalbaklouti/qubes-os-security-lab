BLOCKING: none

NON-BLOCKING:
- The smallest fix is to save firewalls with temporary rules before resuming any qube. The diff does only that. | Keep the separate pass at `qubes/api/internal.py:410-419`. The filters repeat those at lines 319-323, 363-367, 423-427 and 437-441, but the separate pass makes the ordering explicit.
- `Firewall.save()` owns expiry filtering and scheduling at `qubes/firewall.py:525-533,552-560`. `qubes/api/internal.py:416-417` checks only whether a temporary rule exists. | Keep both lines. Unlike the duplication identified in [#999](https://github.com/QubesOS/qubes-core-admin/pull/999), the hook neither calculates a deadline nor schedules a timer.
- Searched for `_expire_rules`, `firewall.save`, `firewall-changed`, local domain selectors and `create_mockvm`. The existing event handler updates QubesDB at `qubes/vm/mix/net.py:757-762`. | Keep the existing helper and fixture. `_expire_rules()` additionally reloads the file, which the hook does not need.
- `qubes/tests/api_internal.py:76,222-246` checks selective saving and the order of calls on the expiring qube. The assertion at line 246 does not establish ordering across qubes. | Delete no test. The permanent-rule case protects against unnecessary writes. The recorded test fails before the fix, passes with it and fails on revert.
- Resume now loads firewalls for halted local qubes too. Saving a still-valid temporary rule schedules another callback without cancelling the original. The live proof distinguishes the QubesDB update from later nftables enforcement. | Keep these limits explicit. No operators, defaults, public API or existing test assertions change.

CHOICE: n/a

VERDICT: ship
