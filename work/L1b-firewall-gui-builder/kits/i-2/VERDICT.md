# i-2 qubes-core-agent-linux: IPv6 `proto=` firewall rules bypassed with an extension header

Recommendation: **SUBMIT as a PR only** (no separate issue; the PR carries the explanation, per ben's steer).
Suggested title suffix `[bug:low]` (the priority judge may consider `[sec:low]`: a qube gets past its own
dom0-configured firewall rule, but only with opt-in IPv6 and "drop, then accept" rule lists).

## Facts (checked 2026-12-12)
- Upstream `main` 573c5c057134 and `release4.3` (e1cf558) both emit `ip6 nexthdr <proto>` in
  `NftablesWorker.prepare_rules()`; the installed 4.3.48 file is byte-identical (md5 afb7ff8b...).
- No duplicate: no issue or PR in QubesOS mentions `nexthdr` in qubes-firewall or IPv6 extension headers.
- Fix: one line, `meta l4proto`, already used by `network/qubes-ipv6.nft`. Branch `i2-l4proto` (commit e76a512,
  unsigned, author faycalbaklouti noreply) in `src/qubes-core-agent-linux`; patch in `patch/`.
- Cherry-picks cleanly to `release4.3`; `git merge-tree` clean against our open #704 #705 #710 #711 (and #703 #712);
  #592 (other author) already conflicts with `main`.
- Correction to the advisory: setting IPV6_DSTOPTS needs CAP_NET_RAW (unprivileged gets EPERM,
  `logs/unprivileged-setsockopt.log`). The attacker is root in the qube (the default in Qubes), not any process.

## Evidence
- Live, bare metal (perf3bm, Qubes 4.3.2, Xen 4.19.6, KSM off): stock lets the UDP packet with a Destination
  Options header through `drop proto=udp` (1), the fix blocks it (0); plain packets and accept-only traffic
  unchanged. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9a2d096a0c060caea4774f7903480d92276a06fe/proofs/QubesOS__qubes-core-agent-linux__ipv6-meta-l4proto/README.md
- Harness: rules generated from both trees in netns with nft 1.0.9 (UDP, TCP:80, ICMPv6 echo: 1/1/1 -> 0/0/0);
  nft 1.0.6/1.1.3/1.0.9/1.1.1 (Debian 12/13, Fedora 41/42) load the new rules (`meta load l4proto`).
- Unit: upstream test_firewall.py 22 pass; updated test_003 fails on `main`.
- Not covered: RPM build of the branch (changed line applied to the installed file); Debian template live.

## Threat model
A compromised qube (root inside it) on an IPv6-enabled net qube, whose dom0 firewall uses "drop X, then accept",
reaches destinations that rule should block. Default installs (IPv6 off, GUI allow-lists) are not affected.

## Planned text
`pr.md` (title + body with live traces in <details>), `commit-msg.txt`. `issue.md`: none planned.
