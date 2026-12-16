# Whonix/whonix-firewall#22 end-to-end test

I built `whonix-firewall` (`3:19.6-1`) as Debian packages from base `919cbd69` and PR head `ce33b36f`, installed each into a Qubes `whonix-workstation-18` template clone on Qubes OS 4.3.2, and sent non-TCP IPv6 and IPv4 packets from a Whonix-Workstation AppVM while sniffing the Whonix-Gateway's downstream `vif` interface. Note that `net.ipv6.conf.eth0.disable_ipv6` in `whonix-workstation-18` was `0` out of the box (`fe80::216:3eff:fe5e:6c00/64` configured on `eth0`). On the base package, `ip protocol != tcp` in `inet filter output` rejected IPv4 UDP (`EPERM`) while allowing 3 IPv6 UDP datagrams and 2 ICMPv6 Echo Requests out to the gateway `vif`. With PR #22, `meta l4proto != tcp` rejected the IPv6 UDP and ICMPv6 Echo Request packets locally (`EPERM`, `5 packets` on the reject counter, `0 matching packets` on the gateway `vif`), while normal HTTPS over Tor (`check.torproject.org/api/ip`) returned `{"IsTor":true}`.

## What was tested

PR: [Whonix/whonix-firewall#22](https://github.com/Whonix/whonix-firewall/pull/22)

| Revision | Commit SHA |
|---|---|
| Base (`master`) | `919cbd6973baddadbe5de26a5b292d3c031c22db` |
| PR #22 head | `ce33b36f30ed5fabb7cab658104e68d33573d8d4` |

## Environment and versions

| Component | Version / Details |
|---|---|
| Host environment | Nested Qubes OS 4.3.2 lab under QEMU/KVM (`boot_id` `4d6f005e-c18b-4773-b40e-82a531d9513a`, Xen `4.19.6`) |
| Workstation & Gateway OS | Whonix 18 (Debian 13.5, VM kernel `6.18.64-1.qubes.fc41.x86_64`) |
| `nftables` | `1.1.3-1` |
| `whonix-firewall` | `3:19.6-1` `.deb` built from base and PR head |

KSM was enabled on the outer KVM host (`mem-merge=on`) for test capacity and disabled inside dom0. All checks here are deterministic packet-filtering tests, with no timing or memory-accounting claims.

| Build | `.deb` SHA-256 | `/usr/bin/whonix-workstation-firewall` SHA-256 |
|---|---|---|
| Base `919cbd69` | `99a34c49b92a6a519a54daef86e7745d9eea322e9f088f92eb8c5b31b330f069` | `45af2b0d240db7c45f385fb46a75211ae565ae306346fae2ddcff007d347946d` |
| PR #22 `ce33b36f` | `9a11b7e42fa91c729a5f6e27960452548bcc12cdb178fdcba1f45aa4e31a2727` | `ff00497d02aee140350628667810b386492895324122e745880baf88ab5c0cf1` |

## Reproduction commands

```sh
# On Whonix-Gateway (capture on downstream vif):
python3 /tmp/sniff.py 30 L5WF22-MARKER

# On Whonix-Workstation (as unprivileged user):
python3 /tmp/udp6.py L5WF22-MARKER 10.152.152.10 fe80::fcff:ffff:feff:ffff

# Inspect workstation inet output counters and test normal Tor HTTPS:
sudo nft list chain inet filter output
curl --max-time 180 -sS https://check.torproject.org/api/ip
```

## Results

| Check | Base `919cbd69` DEB | PR #22 `ce33b36f` DEB |
|---|---|---|
| `inet filter output` non-TCP rule | `ip protocol != tcp counter ... reject` | `icmpv6 type { nd-... } accept` then `meta l4proto != tcp counter ... reject` |
| IPv6 UDP (`ff02::1%eth0:9999` and gateway link-local `:9999`) | Sent without local error; `3` UDP packets captured on gateway `vif` | Rejected locally (`[Errno 1] Operation not permitted`); `0` packets on gateway `vif` |
| ICMPv6 Echo Request (`ping -6 -c 2 ff02::1%eth0`) | `2` ICMPv6 `type=128` packets captured on gateway `vif` | Rejected in workstation output (`meta l4proto != tcp counter packets 5`); `0` on gateway `vif` |
| IPv4 UDP control (`10.152.152.10:9999`) | Rejected locally (`EPERM`) | Rejected locally (`EPERM`) |
| Normal HTTPS over Tor (`check.torproject.org/api/ip`) | `{"IsTor":true,"IP":"204.8.96.64"}` | `{"IsTor":true,"IP":"109.70.100.13"}` |

## What was not covered

- `TUNNEL_FIREWALL_ENABLE` and `firewall_allow_udp=true` (`meta l4proto != { tcp, udp }`) modes were verified through the 95-check dry-run nftables suite (`nft --check`) rather than a separate UDP-enabled workstation boot.

## Files

- [`logs/before-base.log`](logs/before-base.log): live Qubes-Whonix run on base `919cbd69` DEB showing 5 non-TCP IPv6 packets reaching the gateway `vif`.
- [`logs/after-head.log`](logs/after-head.log): live Qubes-Whonix run on PR #22 `ce33b36f` DEB showing local `EPERM` rejection and `0` packets reaching the gateway `vif`.
- [`logs/regression-tor-https.log`](logs/regression-tor-https.log): `whonix-firewall` reload and live Tor HTTPS check from the workstation.
- [`logs/unit-ci.log`](logs/unit-ci.log): upstream `test_firewall_dry_run.sh` (`95 passed, 0 failed`) and `test_reloadfirewall_errexit.sh` output.

<!-- models: Whonix/whonix-firewall#21 -->
## Models used for each step of Whonix/whonix-firewall#21

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon |
| verification | unknown (RESUBMIT-ATTRIB) |
| review | this rework: plan and prose council by GPT 6.3 Astra; earlier reviews: unknown (RESUBMIT-ATTRIB: no pre-posting review record) |
| text | this rework: drafted by Claude Fable 5.1 (prose_writer), pre-council fixes by Claude Opus 5.5, cuts by GPT 6.3 Astra; earlier versions: Gemini 4 Neon (first body) |
| kind judgement | unknown for the original tag; kept bug:low by this lane (Claude Opus 5.5) |
<!-- /models: Whonix/whonix-firewall#21 -->
