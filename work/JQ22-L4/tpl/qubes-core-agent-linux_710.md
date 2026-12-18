`network/qubes-iptables` checks `[ "$ipt" = "ip6tables" ]` inside a loop over `ipv4 ipv6`, so `qubes-ipv6-disabled.nft` never loads when IPv6 is disabled and `qubes-ipv6.nft` (`forward policy accept`) is loaded instead.

Compare against `ipv6`, preserve `established,related` and empty `custom-*` chains in `qubes-ipv6-disabled.nft`, and delete `table ip6 qbs-filter` when `qubes-ipv6.nft` loads.

Tested with `./run-tests` (`38/38`), `pytest qubesagent/test_qubes_iptables.py` (`3/3`), `shellcheck`, `nft -c`, and Linux network namespaces. Clean cherry-pick to `release4.3` and `0` merge conflicts across all 22 active PRs.

End to end on Qubes OS 4.3.2 nested in KVM (Xen 4.19.6): this commit was built into `qubes-core-agent` 4.3.48 RPMs and installed in a Fedora 44 template clone. The three runtime files are the same in `main` and `release4.3`, so they are identical to this head ([backport-equivalence.txt](@@LOG QubesOS__qubes-core-agent-linux__710 backport-equivalence.txt@@)). The NetVM had the `ipv6` feature unset (the default), and its upstream qube sent it IPv6 Router Advertisements for `2001:db8:f5::/64`.

| NetVM with IPv6 off | Stock 4.3.48 | With this PR |
|---|---|---|
| IPv6 filter loaded | `ip6 qubes`, forward `policy accept` | `ip6 qbs-filter`, input and forward `policy drop` |
| After the Router Advertisements | global `2001:db8:f5::` address and a default route | link-local address only, no route |
| Client IPv4 and DNS, `qubes-iptables`, `qubes-firewall` | work | work |
| Regression: NetVM with `ipv6` on | `ip6 qubes`, forward `policy accept` | same as stock |

```
# stock 4.3.48
[eth0 IPv6 after RA]
    inet6 2001:db8:f5:0:216:3eff:fe5e:6c00/64 scope global dynamic mngtmpaddr proto kernel_ra 
    inet6 fe80::216:3eff:fe5e:6c00/64 scope link proto kernel_ll 
[IPv6 default route after RA]
default via fe80::fcff:ffff:feff:ffff dev eth0 proto ra metric 1024 expires 1791sec hoplimit 64 pref medium
# with this PR
[eth0 IPv6 after RA]
    inet6 fe80::216:3eff:fe5e:6c00/64 scope link proto kernel_ll 
[IPv6 default route after RA]
(end)
```

No downstream IPv6 leak was shown on stock either; the test shows only the NetVM taking an address and route it shouldn't. The `table inet testcnt*` entries in the stock NetVM are packet counters added by the test harness (postrouting, `policy accept`). GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-agent-linux/-/pipelines/3187758345). Full logs: [proof](@@PROOF QubesOS__qubes-core-agent-linux__710@@). Qube names in the traces are shortened to `test-*`.

@@FOLD QubesOS__qubes-core-agent-linux__710 | Before: | Before: stock qubes-core-agent 4.3.48, NetVM with IPv6 off@@

@@FOLD QubesOS__qubes-core-agent-linux__710 | After: | After: qubes-core-agent 4.3.48 with this PR, same setup@@

@@FOLD QubesOS__qubes-core-agent-linux__710 | Regression: NetVM with the ipv6 feature on, stock + Regression: NetVM with the ipv6 feature on, with | Regression: NetVM with the ipv6 feature on, stock then this PR@@

Fixes QubesOS/qubes-issues#11375

Written with AI assistance.
