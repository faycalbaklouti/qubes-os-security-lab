BLOCKING: none

NON-BLOCKING:
- Smallest fix | Default `anon-timezone` only on local, template-less Whonix gateways and workstations that lack an explicit value, excluding Kicksecure. The diff does only that.
- State ownership | `qubeswhonix/__init__.py:179-190` owns the default and its only write. Lines 204 and 212 cover existing roles; lines 252 and 271 cover newly assigned roles. Keep all four calls.
- Repeated filters | `qubeswhonix/__init__.py:181,187` repeat the checks at lines 195 and 198. The feature-set handlers bypass `apply_tags_and_features()`, so deleting either check would broaden the default. Keep both.
- Existing helpers | Searched `qubeswhonix/` and `test-packages/` for `anon-timezone`, `check_with_template`, `get_active_template`, `LocalVM` and `gui-events-max-delay`. Lines 213-214 already establish the unset-only idiom. No existing helper sets the timezone. The fixtures are pylint stubs.
- Deletions and scope | Delete no hunks, branches or tests. There are no new guard-only tests. No existing operator, unrelated default or test changes. An explicit empty value still opts out, and template-based qubes receive no persistent override.
- Verification | The recorded 4.3.7 run establishes domain-load behavior on a backport. Keep it distinct from verification of the reviewed tree `a19caf6a09053dc5ef4422205cb5c7fd04b3488d`. The supplied evidence does not establish feature-set, standalone or disposable behavior on that tree.

CHOICE: n/a

VERDICT: ship
