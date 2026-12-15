# tasket/Qubes-vpn-support: client traffic leaks at boot on templates without `iptables`

Recommendation: COMMENT_ON_EXISTING (one short comment on PR #71, text in `comment.md`). DO_NOT_SEND is also acceptable. No new issue or PR: the problem is a symptom of the already-reported Qubes 4.2+ breakage (#72), and the open community PR #71 fixes it. Title tag: n/a.

## Facts
- Upstream: https://github.com/tasket/Qubes-vpn-support, `master` HEAD `c1012e055067bc30d37042f5d63159ebcad49624` (20 Oct 2021), same as the 9 Dec audit. The last push to the repo was in Dec 2023. Not archived.
- Maintenance: tasket last replied in this repo in 2023 (on #71: "I will start reviewing this tomorrow", 29 May 2023). Nothing has been merged since. On #71, a user asked in May 2025 whether tasket still maintains the project, with no answer. A community fork (v-Nyo/qubes-vpn-support) merged #71. tasket is active on other projects (Wyng; he was e-mailed about Wyng only).
- Existing reports:
  - #72 "Qubes-vpn-support broken in Qubes R4.2" (open; DemiMarie confirmed it's the nftables port).
  - #71 "Replace iptables with nftables" (open PR by 1cho1ce, head `4141e94c8e6f`, 11 comments, users report it works).
  - #76 "Nftables" (open PR, reviewed as broken).
  - #67 "unsafe firewall loading mechanism risk of leaks" (closed). That one was about rc.local ordering; tasket replied that forwarding stays off until the firewall check passes. Nobody has reported that this assumption fails when the `iptables` binary is missing.
- Design intent: the project means to fail closed. `--check-firewall` exists so forwarding isn't enabled without the rules.

## Bug
`proxy-firewall-restrict` (installed as `/rw/config/qubes-firewall.d/90_tunnel-restrict`) only uses `iptables`/`ip6tables`. Qubes 4.2+ core-agent depends on `nftables`, not `iptables`. On a template without the `iptables` binary, every rule fails with "not found" and nothing is added, while the stock Qubes forward chain accepts client -> `eth0`.

Qubes' `network-proxy-setup.sh` (`qubes-network.service`, `Before=network.target`) then sets `ip_forward=1`. `qubes-vpn-handler.service` (`After=network.target`) only turns forwarding off after `--check-firewall` fails 3 times (about 4 s, plus service start time) and `ExecStopPost=--post-stop` runs. During that window, client traffic goes to the upstream network in cleartext. With `iptables-nft` installed, master fails closed (the VPN simply doesn't work, #72).

## Who is affected, threat model
Users still running master on Qubes 4.2/4.3 with a template that lacks `iptables`, who have client qubes connected while the VPN qube boots. They leak client traffic in cleartext to the upstream network for a few seconds per VPN-qube boot. After that, the VPN doesn't work at all, so users notice and stop using master. It's a third-party package, not a Qubes security issue. The impact is low: a short boot window on a setup that is visibly broken.

## Evidence (tier: harness, Linux network namespaces; not a live Qubes VM)
- Same topology as the other L3a kits: pristine `qubes-ipv4.nft`/`qubes-ipv6.nft`/`qubes-antispoof.nft` from `qubes-core-agent-linux` `origin/main` `573c5c05`, `vif5.0` in group 2, `eth0` in group 1, IPv6 forwarding on.
- The test replays the boot order. First it runs the project's `proxy-firewall-restrict`. Then `ip_forward=1`, then a probe. Then the project's `qubes-vpn-setup --check-firewall`, then `--post-stop` on failure, then a probe.
- "nft-only template" means `iptables`/`ip6tables` are replaced in a private mount namespace with a stub that prints "not found" and exits 127. `groupadd` is stubbed and `qvpn` is added to a private `/etc/group` copy, so the host isn't touched.

| Run | 90_tunnel-restrict rc | Window: eth0 IPv4 / IPv6 leaked | --check-firewall | After handler: leaked |
|---|---|---|---|---|
| master, nft-only | 127 ("iptables: not found") | 6 / 6 | rc=1 after 4.1 s | 0 / 0 (ip_forward=0) |
| master, iptables-nft | 0 | 0 / 0 | rc=0 | 0 / 0 |
| PR #71 `4141e94`, nft-only | 0 | 0 / 0 | rc=0 | 0 / 0 |

Logs: `logs/master-nft-only.log`, `logs/master-iptables-nft.log`, `logs/pr71-nft-only.log`, plus pcaps. Script: `tests/test_tasket_boot.sh`.

Not tested: a live Qubes 4.3 VPN qube (the dom0 transport timed out on 12 Dec, so live package freshness is unverified). Not checked: whether the current Qubes Debian/Fedora templates ship the `iptables` binary; the core-agent packaging only requires `nftables`. PR #71 was tested only for the boot window, not for VPN function.

## Patch
None proposed. PR #71 already does the nftables port and closes the window in the same test. The audit's own 133-line port would compete with it. The `filter_opts` and WireGuard-mark parts of the audit patch are separate, best-effort items and aren't kitted here.
