BLOCKING: none
NON-BLOCKING:
- Smallest fix | Replace `*` with `+444` in both single-port examples. The diff does only that.
- State ownership | The policy arguments in `user/security-in-qubes/firewall.rst:217` and `:251` control the permitted remote port. Both are necessary because the examples use different destination selectors. No function computes or schedules anything.
- Reuse | Searched both page versions for `qubes.ConnectTCP` and `qvm-connect-tcp`. Example 3 at `:271` already uses the exact-port form `+445`. The permanent binding at `:311` already requests `+444`. No helper, constant or fixture applies.
- Removals | Delete neither hunk. Removing either leaves an independent wildcard grant. There are no branches, tests or guard-only assertions.
- Scope | Only the two documented grants narrow. Example 1 no longer shadows the `+445` rule. No installed policy, default, client command, public interface or existing test changes.
CHOICE: n/a
VERDICT: ship
