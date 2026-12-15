# Rudd-O/qubes-network-server: VERDICT

Recommendation: DO_NOT_SEND (reason: no real impact). `[low priority]`: n/a.

- Upstream https://github.com/Rudd-O/qubes-network-server `master` HEAD
  `4ca06ceae5b05eb55ed777cfafb1e611183a1208` (2026-08-24), unchanged since the audit. Maintained.
- The tracker patch (`c2-community-vpn-mirage-hardening/Rudd-O__qubes-network-server.patch`) was already
  labelled "defensive tidying, no security impact demonstrated on stock R4.3".
- Re-checked the most bug-like part, `on_domain_shutdown` iterating `self.connected_vms` (typo for
  `vm.connected_vms`, swallowed by `except AttributeError`): the fixed loop would call
  `reload_routing_for_vm(netvm=<the VM that is shutting down>, ...)`, which returns immediately because
  `netvm.is_running()` is false. So the typo has no observable effect (source reading,
  `qubesnetworkserver/__init__.py` lines 22-27 and 95-104).
- `open(m, "w+")` on sysctl files truncates before reading, so the "unchanged" check never fires and the
  value is always rewritten: harmless. The other parts (missing-table guard, ipaddress canonicalisation)
  cover states not reached on a normal install.
- Related open issue #16 by the maintainer ("Use oifgroup 2 in allow rules") is a different topic.
- Tracker note: "Not sent upstream: code tidying with no observable effect."
