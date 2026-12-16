1. The revision compares firewall rules using `.rules`. The author explains why putting that comparison in `Firewall.save()` would break expired rule cleanup.

2. Not stated for the original problem. The rejected approach would leave expired rules in `firewall.xml` and suppress `firewall-changed` for qubes with expiring rules.

3. It compares `.rules`. The reply doesn't say where the comparison happens or what it skips.

4. Expired rules compare equal immediately after `load()` because their `api_rule` values are `None`. A check in `save()` would therefore prevent `_expire_rules()` from saving the cleanup.

5. I'd check where the comparison now runs, whether it skips only redundant writes, and whether a regression test covers expired rule removal and event delivery.

6. None.

7. Yes, if available. I'd want to see the expiry case pass with the proposed revision. The reply reports results for the rejected approach and stock code. There's no testing fold in the rendered reply.
