BLOCKING: none

NON-BLOCKING:
- Smallest fix | Default both `qubes` forward chains to drop while preserving downstream forwarding, bridge traffic and NetworkManager sharing. The diff does that. Dropping group 1 alone misses forwarding between physical interfaces, as [HW42 explained](https://github.com/QubesOS/qubes-issues/issues/11320#issuecomment-7369112054).
- State ownership | `network/qubes-ipv4.nft:23,30-32` and `network/qubes-ipv6.nft:29,36-38` own the forwarding verdict for their respective families. `network/qubes-nmhook:10-24` determines sharing from the applied connection once per event; lines 25-27 assign or clear group 3. Neither chain repeats that calculation.
- Existing helpers and fixtures | Searched for `GetAppliedConnection`, `GetDeviceByIpIface`, `netdev_group`, interface group assignments, `iifgroup`, `iifkind` and `custom-forward`. `network/setup-ip:42,99` assigns group 1 and `network/vif-route-qubes:233` assigns group 2. No existing helper identifies shared connections. `qubesagent/test_firewall.py:317-355` checks the separate `qubes-firewall` table.
- Deletions | None. Removing `reapply` leaves stale group membership when the applied method changes without a profile change. The final counters follow the existing input chains at `network/qubes-ipv4.nft:19` and `network/qubes-ipv6.nft:25`. No tests were added or changed; none exercise only a guard.
- Behaviour beyond the reported case | Both defaults change from accept to drop. Incoming connections to published container ports now require an explicit `custom-forward` rule. The bridge exception covers every group-0 bridge, and sharing either address family admits both through these chains. The supplied live results cover IPv4 with an emulated bridge, not real Docker, IPv6 traffic or Debian. Keep those limits explicit.

CHOICE: n/a
VERDICT: ship
