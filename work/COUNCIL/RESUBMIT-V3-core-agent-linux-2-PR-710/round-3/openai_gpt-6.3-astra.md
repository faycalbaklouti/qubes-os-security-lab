BLOCKING: none

NON-BLOCKING:
- Smallest fix | `network/qubes-iptables:38` must compare against `ipv6`; the remaining runtime hunks prevent regressions from activating the disabled ruleset.
- State ownership | `start()` at `network/qubes-iptables:29-46` reads both QubesDB keys and selects the ruleset. `network/qubes-ipv6-disabled.nft:7,19-22` handles replies and reserves the custom chains. `network/qubes-ipv6.nft:2-4` removes the previous drop policy. None recomputes the selection.
- Existing helpers | I searched for `ipv6_enabled`, both QubesDB keys, `qbs-filter`, the custom chains and subprocess fixtures. `qubesagent/test_firewall.py:23,112-133` mocks Python workers, not shell commands. `qubesagent/test_tools.py:27-38` provides the closest subprocess pattern. No existing fixture runs this selector.
- Deletions | None. `qubesagent/test_qubes_iptables.py:39-49` checks the files passed to `nft` with neither key and each key independently. All three test observable behaviour. Only the disabled case fails on the base. Keep the RPM entry at `rpm_spec/core-agent.spec.in:1110`.
- Behaviour beyond the symptom | IPv6-off qubes now drop forwarded IPv6 traffic and unsolicited input. The custom chains remain writable but the disabled ruleset does not invoke them. The supplied live results confirm tunnel replies and re-enabling IPv6 still work. No operator, feature default, IPv4 rule or existing test changes. Debian templates remain untested.

CHOICE: n/a
VERDICT: ship
