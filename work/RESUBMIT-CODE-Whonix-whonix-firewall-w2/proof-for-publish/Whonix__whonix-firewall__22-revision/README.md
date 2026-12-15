# Whonix/whonix-firewall#22 (revision): end-to-end test

In its default mode, the Whonix-Workstation firewall lets IPv6 UDP and ICMPv6 echo requests out to the gateway,
although it rejects IPv4 UDP. With this revision the workstation rejects them too. Neighbor discovery and IPv6 TCP
still leave the workstation, and DNS, HTTPS over Tor and the time-sync start-up still work.

PR: [Whonix/whonix-firewall#22](https://github.com/Whonix/whonix-firewall/pull/22). Base: master `919cbd69` (tag
`19.6-1`). Revision: one commit on master, tree `de77fa0442c6e5145f97d67458b36de484b050e4`.

## Result

Three runs on the same pair of throwaway qubes, a Whonix-Workstation 18 behind a Whonix-Gateway 18. Each run
installed a build into the running workstation and sent the same probes as `user`. The gateway recorded what arrived
on its interface to the workstation.

| | stock 3:19.6-1 | this revision | stock again |
|---|---|---|---|
| IPv6 UDP to `ff02::1` and to the gateway's link-local address | sent, 9 arrived | rejected locally, 0 arrived | sent, 9 arrived |
| ICMPv6 echo requests to `ff02::1` | 4 arrived | rejected locally, 0 arrived | 4 arrived |
| IPv4 UDP to the gateway (control) | rejected locally | rejected locally | rejected locally |
| IPv6 TCP SYN to the gateway's link-local address | 6 arrived | 6 arrived | 7 arrived |
| Neighbor solicitations from the workstation | 6 arrived | 6 arrived | 6 arrived |
| DNS lookup and HTTPS over Tor | works | works | works |

With the revision, the opt-in `firewall_mode=timesync-fail-closed` still works: the firewall loaded in that mode,
sdwdate succeeded through the gateway 12 s after it was restarted, and the firewall then reloaded in full mode
(`logs/2-revision-timesync.log`).

The gateway didn't answer the workstation's neighbor solicitations on this link, with any build. So the second probe
round in each run set a static neighbor entry for the gateway's link-local address, which puts unicast IPv6 on the
link without neighbor discovery. The first round, without it, shows that the solicitations themselves get out.

Stock, second probe round, and what reached the gateway (`logs/1-stock.log`):

```text
IPv6 UDP to ff02::1%eth0 port 9999 (all-nodes multicast): sent 3 datagrams (no local error)
IPv6 UDP to fe80::fcff:ffff:feff:ffff%eth0 port 9999 (gateway link-local): sent 3 datagrams (no local error)
IPv4 UDP to 10.137.0.23 port 9999 (control): send rejected locally: [Errno 1] Operation not permitted
15:42:20 vif213.0 IPv6 fe80::216:3eff:fe5e:6c00 -> fe80::fcff:ffff:feff:ffff UDP dport=9999 marker=yes
sniffer: done, 25 IPv6 packets arrived
```

This revision, the same round, and the workstation's output chain afterwards (`logs/2-revision.log`):

```text
IPv6 UDP to ff02::1%eth0 port 9999 (all-nodes multicast): send rejected locally: [Errno 1] Operation not permitted
IPv6 UDP to fe80::fcff:ffff:feff:ffff%eth0 port 9999 (gateway link-local): send rejected locally: [Errno 1] Operation not permitted
IPv4 UDP to 10.137.0.23 port 9999 (control): send rejected locally: [Errno 1] Operation not permitted
		icmpv6 type { nd-router-solicit, nd-router-advert, nd-neighbor-solicit, nd-neighbor-advert, nd-redirect } counter packets 6 bytes 432 accept
		meta l4proto != tcp counter packets 10 bytes 980 reject
sniffer: done, 12 IPv6 packets arrived
```

The 12 packets are the 6 neighbor solicitations and the 6 TCP SYNs.

## Repository tests

The dry-run suite ran as CI runs it, in a Debian 13 container with nftables 1.1.3. Its log is
`logs/unit-and-mode-checks.log`.

| tree | result |
|---|---|
| master with the revision's test | 94 passed, 1 failed (the new check) |
| the revision | 95 passed, 0 failed |
| the revision with the script reverted | 94 passed, 1 failed |
| the revision with the ND accept moved after the reject | 94 passed, 1 failed |

`tests/test_reloadfirewall_errexit.sh` passes on all of them. The workstation rulesets of master and the revision
differ by the same two lines in full mode, in timesync-fail-closed mode and with `outgoing_allow_ip_list`. They are
identical with `firewall_allow_udp=true` and in tunnel mode. `nft --check` accepts all of them.

## Build

`dpkg-buildpackage -b -us -uc` in a Debian 13 container (debhelper 13.24.2, dpkg 1.22.22; `build/`). The build of
master has the same files as the official `whonix-firewall_19.6-1_all.deb` from deb.whonix.org (trixie-developers,
sha256 `d6ecafca13a0a43f...`). The revision's build differs from it only in `/usr/bin/whonix-workstation-firewall`
(sha256 `e7dca9b017175c6a...`).

## Environment

- Qubes OS 4.3.2 as a KVM guest: `qubes-core-dom0` 4.3.53, Xen 4.19.6, dom0 kernel 6.18.66-2. KSM was on at the
  outer host and off in dom0. All checks here are functional, without timing or memory claims.
- AppVMs of the installed `whonix-workstation-18` and `whonix-gateway-18` templates (Debian 13.5, VM kernel
  6.18.66-2, nftables 1.1.3-1, helper-scripts 3:52.6-1). The gateway connected to Tor itself. The templates
  stayed unchanged: each build went into the running qube with `dpkg -i`, followed by a restart of the service.
- Both ends of the link between the two qubes have a link-local IPv6 address out of the box
  (`disable_ipv6 = 0`).
- In the published logs, `test-ws` is the workstation under test and `test-gw` its gateway.

## Not covered

- Non-Qubes-Whonix (KVM, VirtualBox), where the internal network has IPv6 addresses.
- An answered neighbor solicitation: the gateway answered none on this link with either build, so the run shows
  that solicitations leave the workstation, not that they get an answer.

## Files

- `logs/1-stock.log`: the stock run, with the output chain before and after the probes and what arrived.
- `logs/2-revision.log`: the same for this revision.
- `logs/3-reverted.log`: the same for the stock build installed again.
- `logs/2-revision-install.log` and `logs/3-reverted-install.log`: the package swaps.
- `logs/2-revision-timesync.log`: the time-sync check.
- `logs/unit-and-mode-checks.log`: the repository tests and the ruleset comparison per mode.
- `scripts/`: the dom0 driver and the scripts that ran in the qubes.
- `build/`: the build script, the container file and the file checksums.

Models used: finding by Gemini 4 Carbon, verification by Gemini 4 Carbon and Claude Opus 5.5, patch by Claude Opus 5.5, review by GPT 6.3 Astra and Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.
