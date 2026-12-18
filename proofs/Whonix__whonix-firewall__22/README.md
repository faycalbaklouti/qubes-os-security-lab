# Whonix/whonix-firewall#22: the workstation firewall rejects IPv6 UDP and ICMPv6 too (first test)

In its default mode, the Whonix-Workstation firewall let IPv6 UDP datagrams and ICMPv6 echo requests out to the gateway. The TCP-only rule, `ip protocol != tcp`, matches only IPv4 packets. With PR #22 the rule is `meta l4proto != tcp`, the workstation rejects those packets itself, and HTTPS over Tor still works. On Qubes OS 4.3.2, a capture on the gateway's downstream `vif` counted packets from the Whonix-Workstation qube.

The pull request is open on 18 Dec 2026, for Whonix/whonix-firewall#21. It now has three commits, and its description links [the test of that revision](../Whonix__whonix-firewall__22-rework/README.md). This page tested the first head, `ce33b36f`.

## Result

On the base package, the non-TCP rule in `inet filter output` is `ip protocol != tcp counter ... reject`. With the PR, `icmpv6 type { nd-... } accept` comes first, then `meta l4proto != tcp counter ... reject`. IPv6 was on in the workstation as shipped: `net.ipv6.conf.eth0.disable_ipv6` was `0` in `whonix-workstation-18`, with `fe80::216:3eff:fe5e:6c00/64` on `eth0`.

| Sent from the workstation | Base `919cbd69` | PR #22 `ce33b36f` |
|---|---|---|
| IPv6 UDP to `ff02::1%eth0:9999` and to the gateway's link-local address, port 9999 | sent without a local error, 3 UDP packets on the gateway `vif` | rejected locally, `0 matching packets` on the gateway `vif` |
| ICMPv6 echo request, `ping -6 -c 2 ff02::1%eth0` | 2 ICMPv6 `type=128` packets on the gateway `vif` | rejected in the workstation output chain, 0 on the gateway `vif` |
| IPv4 UDP to `10.152.152.10:9999`, as a control | rejected locally (`EPERM`) | rejected locally (`EPERM`) |
| HTTPS over Tor, `check.torproject.org/api/ip` | `"IsTor":true` | `"IsTor":true` |

With the PR, the local rejection printed `[Errno 1] Operation not permitted`, and the reject counter in the workstation showed `meta l4proto != tcp counter packets 5`. The HTTPS check returned `{"IsTor":true,"IP":"204.8.96.64"}` on the base package and `{"IsTor":true,"IP":"109.70.100.13"}` with the PR.

## How it ran

`whonix-firewall` `3:19.6-1` was built as Debian packages from the base and from the PR head. Each package was installed in turn in a `whonix-workstation-18` template clone.

```sh
# On Whonix-Gateway (capture on downstream vif):
python3 /tmp/sniff.py 30 L5WF22-MARKER

# On Whonix-Workstation (as unprivileged user):
python3 /tmp/udp6.py L5WF22-MARKER 10.152.152.10 fe80::fcff:ffff:feff:ffff

# Inspect workstation inet output counters and test normal Tor HTTPS:
sudo nft list chain inet filter output
curl --max-time 180 -sS https://check.torproject.org/api/ip
```

## Versions

- Base `master`: `919cbd6973baddadbe5de26a5b292d3c031c22db`. PR #22 head: `ce33b36f30ed5fabb7cab658104e68d33573d8d4`. PR: [Whonix/whonix-firewall#22](https://github.com/Whonix/whonix-firewall/pull/22).
- Qubes OS 4.3.2 nested under QEMU/KVM, Xen 4.19.6, dom0 `boot_id` `4d6f005e-c18b-4773-b40e-82a531d9513a`.
- Workstation and gateway: Whonix 18 on Debian 13.5, VM kernel `6.18.64-1.qubes.fc41.x86_64`, `nftables` `1.1.3-1`.
- KSM was on at the KVM host (`mem-merge=on`) for test capacity and off inside dom0. These are packet-filter checks, with no timing or memory claim.

The sha256 of each build:

- Base `919cbd69`: `.deb` `99a34c49b92a6a519a54daef86e7745d9eea322e9f088f92eb8c5b31b330f069`, `/usr/bin/whonix-workstation-firewall` `45af2b0d240db7c45f385fb46a75211ae565ae306346fae2ddcff007d347946d`
- PR #22 `ce33b36f`: `.deb` `9a11b7e42fa91c729a5f6e27960452548bcc12cdb178fdcba1f45aa4e31a2727`, `/usr/bin/whonix-workstation-firewall` `ff00497d02aee140350628667810b386492895324122e745880baf88ab5c0cf1`

## Not covered

The `TUNNEL_FIREWALL_ENABLE` mode and the `firewall_allow_udp=true` mode, where the rule is `meta l4proto != { tcp, udp }`, were not booted on a workstation. The 95-check dry-run suite of nftables rulesets (`nft --check`) covers them.

## Files

- [`logs/before-base.log`](logs/before-base.log): the run on the base package, with 5 non-TCP IPv6 packets reaching the gateway `vif`.
- [`logs/after-head.log`](logs/after-head.log): the run on the PR package, with a local `EPERM` and 0 packets reaching the gateway `vif`.
- [`logs/regression-tor-https.log`](logs/regression-tor-https.log): a `whonix-firewall` reload and the HTTPS check over Tor from the workstation.
- [`logs/unit-ci.log`](logs/unit-ci.log): the upstream `test_firewall_dry_run.sh` (`95 passed, 0 failed`) and `test_reloadfirewall_errexit.sh` output.
- [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces and test summary for the PR description.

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

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
