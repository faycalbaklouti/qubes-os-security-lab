Title: settings: do not save the firewall again after Apply

After Apply, the firewall model kept its "changed" flag and the old temporary full access deadline. So every later Apply or OK in the same Qube Settings window saved the firewall again. Each save started a new "Allow full access for N min" period from that moment, even when the first one had already ended.

The model now updates `allow`, the deadline and `fw_changed` after a successful save, so later saves only write real changes. A failed save leaves them alone, so a retry still writes everything (#466).

Live test in dom0 (qubes-manager 4.3.25-1 with this change copied in, throwaway qube, "Limit outgoing connections", 1 min full access). Steps: click Apply, wait 75 s, click OK, then check `qvm-firewall` and reopen Qube Settings:

| | `qvm-firewall` after OK | Reopened Qube Settings |
|---|---|---|
| Before | new `action=accept expire=...` (59 s left) | ![before](<URL>/before-3-reopened-after-ok.png) |
| After | no `expire=` rule | ![after](<URL>/after-3-reopened-after-ok.png) |

Normal use behaves the same before and after (same throwaway qube): ticking access + OK grants it, unticking after Apply revokes it, switching between "Allow all" and "Limit" with Apply, deleting a rule with Apply, and OK with no changes all give the same rules.

Tests: the new `test_306a_firewall_apply_then_ok` fails on `main` for the "keep full access ticked" case (two saves instead of one) and passes with this change. The full suite passes (424 passed, 1 skipped), and pylint gives the same result as on `main`.

Fixes QubesOS/qubes-issues#<ISSUE>

Written with AI assistance.
