# QubesOS/qubes-core-agent-linux#710: load qubes-ipv6-disabled.nft when IPv6 is off (live test)

**Result: the PR does what it says on a live Qubes OS 4.3.2 system, installed from the built RPM.** On a
NetVM with IPv6 disabled (the default), the stock agent loads the IPv6-enabled ruleset (`ip6 qubes` forward
`policy accept`) and the NetVM accepts a Router Advertisement from its upstream qube: it gets a global IPv6
address and a default route. With the PR the `qbs-filter` IPv6 table (input and forward `policy drop`) is
loaded instead and the same Router Advertisements leave the NetVM with only its link-local address and no
IPv6 route.

| Check (NetVM with IPv6 off, upstream qube sends RAs for 2001:db8:f5::/64) | Stock 4.3.48 | With #710 |
|---|---|---|
| IPv6 tables | `ip6 qubes` (input drop, forward **accept**), `ip6 qubes-firewall` | `ip6 qbs-filter` (input drop, forward drop), `ip6 qubes`, `ip6 qubes-firewall` |
| NetVM IPv6 addresses after the RA | `2001:db8:f5:0:216:3eff:fe5e:6c00/64` + link-local | link-local only |
| NetVM IPv6 default route after the RA | `default via fe80::fcff:ffff:feff:ffff dev eth0 proto ra` | none |
| Regression: client IPv4 through the NetVM, `qubes-iptables`/`qubes-firewall`/`qubes-network` | ok, active | ok, active |

No downstream IPv6 leak was shown on stock either: downstream forwarding stays blocked by `ip6 qubes-firewall`
(forward `policy drop`). The visible difference is that the IPv6-disabled NetVM itself takes an address and
route from its upstream.

## What was tested
- PR head tested: `a70960a736e6075a7d68b403f7b5475069bf4708`. The runtime files (`network/qubes-iptables`,
  `network/qubes-ipv6.nft`, `network/qubes-ipv6-disabled.nft`) are byte-identical in `main` and `release4.3`,
  so the commit was cherry-picked onto `v4.3.48` (what Qubes 4.3.2 templates run) and built as
  `qubes-core-agent*-4.3.48-1.l4pr710.fc44` RPMs (Fedora 44 container, `rpmbuild -bb` from the repo spec).
  The installed files have the PR head blob hashes (`backport-equivalence.txt`, sha256 in the logs).
- The RPMs were installed with `dnf upgrade` into a throwaway clone of `fedora-44-xfce` (`logs/template-install.txt`);
  the "before" NetVM uses the stock signed 4.3.48 packages from `fedora-44-xfce`.
- Environment: nested Qubes OS 4.3.2 lab on AWS (KVM; KSM on in the host, not relevant here), Xen 4.19.6,
  VM kernel 6.18.66-2, dom0 boot_id `7f0f933a`. Chain: client `e2e-l4-cl` -> NetVM under test
  (`e2e-l4-fws` stock / `e2e-l4-f710` patched) -> `e2e-l4-up` (sends the RAs with `logs/ra.py`).
  Script: `logs/s71x.sh` case `710`.

## Not covered
- Enabling IPv6 on a running qube. (A NetVM booted with the `ipv6` feature on loads the same IPv6-enabled ruleset as stock and no `qbs-filter` table: `logs/regression-ipv6-on-*.txt`.)
