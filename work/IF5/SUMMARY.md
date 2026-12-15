# Lane IF5 Summary — User-Reported Networking & Firewall Issue Fixes

- **Status:** `done` (2/2 user-reported networking/firewall bugs reproduced live on Qubes OS 4.3.2, fixed minimally after bird's-eye repository review, proven end to end with installed RPMs and before/after `tcpdump` `.pcap` captures, published to the public tracker, and queued in `JUDGE-QUEUE`; zero public GitHub/mail/Matrix posts made directly by this lane; private `aws3` `if5` lab destroyed).
- **Model execution note:** Executed end to end on `google/gemini-4-carbon` (high reasoning), zero usage-policy refusals encountered; planned public PR texts queued for the orchestrator's independent Opus 5.5 clarity/priority/code-review judges.
- **Triage record (21 candidates):** `/srv/qubes-lab/runs/completion-20261212/IF5/triage.md` (claims logged in `/srv/qubes-lab/runs/completion-20261212/ISSUE-FIX-CLAIMS.txt`).

## Delivered Fixes

### 1. `QubesOS/qubes-issues#9323` — `qvm-firewall` drops `dst6=::/0` and `dst4=0.0.0.0/0` (`QubesOS/qubes-core-admin-client`)
- **Root cause & fix:** `qubesadmin.firewall.DstHost.rule` returned `None` whenever `prefixlen == 0` (`51f77d5834cb`), silently turning `dst6=::/0` or `dst4=0.0.0.0/0` into an unrestricted dual-stack rule (`action=accept proto=tcp`). Removed the `/0` drop in `DstHost.rule` and handled pre-4.0 IPv4 `netmask="0"` wildcard entries directly in `Core2VM.rule_from_xml_v1`.
- **Patch & bundle (against `main` `9bd168a0688eb48ff711a45994b393adcb1d9945`, commit `75080fe1740ca4ec5cb7aa2b5dbde23926ac77d8`):**
  - `/srv/qubes-lab/runs/completion-20261212/IF5/artifacts/patches/qubes-core-admin-client-9323.patch`
  - `/srv/qubes-lab/runs/completion-20261212/IF5/artifacts/patches/qubes-core-admin-client-9323.bundle`
- **Unit & linter evidence:** Pre-fix `3` failures (`proof/QubesOS__qubes-core-admin-client__firewall-zero-prefix-9323/unit-before.log`) -> Post-fix `69/69` `firewall` + `qvm_firewall` tests pass, `22/22` slow `backupcompatibility` tests pass (`ENABLE_SLOW_TESTS=1`), `pylint` `10.00/10` (`proof/QubesOS__qubes-core-admin-client__firewall-zero-prefix-9323/unit-after.log`).
- **Live Qubes OS 4.3.2 E2E + `tcpdump` evidence (`KSM on at L0`, `dom0` `boot_id` `d9e207f4-f2f6-447d-bfee-1e5b4d2c7df7`):**
  - Before (`4.3.36-1.fc41`, `proof/...9323/before.log`, `9323-before.pcap`): `dst6=::/0` stripped to `action=accept proto=tcp`; both IPv6 (`10` pkts) and leaked IPv4 (`10` pkts, HTTP `200`) forwarded on `eth0`.
  - After (`4.3.36-1.if5.fc41`, `proof/...9323/after.log`, `9323-after-dst6.pcap`, `9323-after-dst4.pcap`): `dst6=::/0` preserved -> IPv6 HTTP `200` (`10` pkts), IPv4 blocked (`0` IPv4 pkts forwarded); `dst4=0.0.0.0/0` preserved -> IPv4 HTTP `200` (`10` pkts), IPv6 blocked (`0` IPv6 pkts forwarded).
  - Regression & restore (`proof/...9323/regression.log`): `198.51.100.10/32` allowed (`200`), `198.51.100.11` blocked (`rc=7`), stock RPMs restored (`rpm -V` empty).
- **Published tracker proof:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1f72d54be3bc14e36ca439b8ab40834c7ba3d430/proofs/QubesOS__qubes-core-admin-client__firewall-zero-prefix-9323/README.md
- **Queued judge manifest:** `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/IF5-9323-pr.json` (`planned/pr-9323-title.txt`, `planned/pr-9323-body.md`).

### 2. `QubesOS/qubes-issues#9582` — VPN ProxyVM `dnat-dns` selection & WireGuard disconnect (`QubesOS/qubes-core-agent-linux`)
- **Root cause & fix:** In `network/qubes-setup-dnat-to-ns`, `get_dns_resolved()` preferred `ifindex == 0` even when `systemd-resolved` ran in `ResolvConfMode == "foreign"` (mirroring `/etc/resolv.conf`, which lags behind dispatcher hooks and merges fallback `10.139.1.x` uplink servers behind single-DNS VPNs) and did not filter per-link DNS by `DefaultRoute` and `ScopesMask & 1`; meanwhile `network/qubes-nmhook` ignored `down` and `dns-change`. Updated `get_dns_resolved()` to ignore foreign `ifindex == 0` when per-link DNS exists (preserving `59736122` for non-foreign global DNS), select active `DefaultRoute` unicast-DNS links, and trigger `qubes-nmhook` on `down` and `dns-change`.
- **Patch & bundle (against `main` `573c5c057134b6966c2d507e671d7f55dfbd5e1b`, commit `33e5bd82`; clean cherry-pick `8baf16bd` on `release4.3` `e1cf5585`):**
  - `/srv/qubes-lab/runs/completion-20261212/IF5/artifacts/patches/qubes-core-agent-linux-9582.patch`
  - `/srv/qubes-lab/runs/completion-20261212/IF5/artifacts/patches/qubes-core-agent-linux-9582.bundle`
- **Unit & linter evidence:** Pre-fix `3` failures (`proof/QubesOS__qubes-core-agent-linux__dnat-dns-default-route-9582/unit-before.log`) -> Post-fix `39/39` `qubesagent` tests pass (`5` skipped), `shellcheck` clean across repo, `pylint --errors-only` clean (`proof/...9582/unit-after.log`). `git merge-tree` clean with `#711`; 1-line context overlap in `network/qubes-nmhook` with `#705` noted in PR body.
- **Live Qubes OS 4.3.2 E2E + `tcpdump` evidence (`KSM on at L0`, `dom0` `boot_id` `d9e207f4-f2f6-447d-bfee-1e5b4d2c7df7`):**
  - Before (`4.3.48-1.fc44`, `proof/...9582/before.log`, `9582-before-s{1,2}-wg0.pcap`, `9582-before-s3-eth0.pcap`): 1-DNS secondary `@10.139.1.2` timed out (`wg0` `> 10.139.1.1.53`); 2-DNS foreign race timed out on both `@10.139.1.1` and `@10.139.1.2`; post-`nmcli connection down wg0` primary `@10.139.1.1` timed out (`eth0` `> 10.64.0.1.53`).
  - After (`4.3.48-1.if5.fc44`, `proof/...9582/after.log`, `9582-after-s{1,2}-wg0.pcap`, `9582-after-s3-eth0.pcap`): all `6/6` downstream DNS queries across Scenarios 1-3 resolved (`A 10.64.0.99`, `A 10.64.0.98`, `A 198.51.100.99`) with zero misrouted `10.139.1.x` or post-disconnect `10.64.0.1` packets; stock RPMs restored (`proof/...9582/restore.log`, `rpm -V` empty).
- **Published tracker proof:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/762446f8b237f06c1d22a34c4f78cea6cf181740/proofs/QubesOS__qubes-core-agent-linux__dnat-dns-default-route-9582/README.md
- **Queued judge manifest:** `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/IF5-9582-pr.json` (`planned/pr-9582-title.txt`, `planned/pr-9582-body.md`).

## Still Open (Judge Queue)
- Independent judge review, PGP signing (`C639016166787AC6`), fork branch push, and upstream PR submission for `IF5-9323-pr.json` and `IF5-9582-pr.json`.
