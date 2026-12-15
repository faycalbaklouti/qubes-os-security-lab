# hkbakke/qubes-wireguard: VERDICT

Recommendation: DO_NOT_SEND (reason: no real impact). `[low priority]`: n/a.

- Upstream https://github.com/hkbakke/qubes-wireguard `master` HEAD
  `240ebdca005470f3d7b0c4e699d10d59d397be76` (2026-08-03), unchanged since the audit. Maintained,
  0 open issues.
- The tracker patch (`c2-community-vpn-mirage-hardening/hkbakke__qubes-wireguard.patch`, `bin/firewall`)
  only narrows `ct state related,established` to `iifname "wg*" oifname "vif*"` and splits the ip/ip6
  `nft` transactions. The audit's own namespace test measured 0 cleartext packets on stock R4.3 before
  and after, i.e. no leak exists to fix.
- Tracker note: "Not sent upstream: rule hygiene only; 0 leaked packets before the change."
