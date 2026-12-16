# Qubes with IPv6 off load the IPv6-disabled rules again (QubesOS/qubes-core-agent-linux#710)

A qube with IPv6 off, which is the default, loads the IPv6-enabled rules instead of `qubes-ipv6-disabled.nft`, so it
takes an IPv6 address and a default route from Router Advertisements of its upstream (QubesOS/qubes-issues#11375).
Since commit 28b95535 `start()` in `network/qubes-iptables` is called with `ipv6`, but the check still compares
against `ip6tables`. With the fix the disabled rules load.

## The change

Two commits on main `573c5c05`, final tree `a0eb07b6e88ffcc57c2c65f4ddf2a9837129908c`, 5 files, +63 -1. The patches
are in `patch/`.

| Commit | What |
|---|---|
| `5bfa518c` | `qubes-iptables` compares against `ipv6`; `qubes-ipv6-disabled.nft` accepts established and related input and declares the `custom-input` and `custom-forward` chains of `table ip6 qubes`; `qubes-ipv6.nft` removes `qbs-filter` if it was loaded before |
| `2e875228` | `qubesagent/test_qubes_iptables.py` and its RPM `%files` line |

## Result

Chain: client qube -> net qube with IPv6 off -> uplink qube that sends Router Advertisements for 2001:db8:f5::/64
(`scripts/ra.py`). Logs: `logs/live/710-*.log`.

| Check in the net qube | Official 4.3.48 | Control build of v4.3.48 | v4.3.48 + the fix |
|---|---|---|---|
| IPv6 filter loaded | `ip6 qubes` (forward `policy accept`) | same | `ip6 qbs-filter` (input and forward `policy drop`) |
| global address after the advertisements | `2001:db8:f5:0:216:3eff:fe5e:6c00/64` | same | none, link-local only |
| IPv6 default route after the advertisements | via the uplink | same | none |
| client IPv4 through the net qube | 2 of 2 | 2 of 2 | 2 of 2 |
| `nft add rule ip6 qubes custom-input counter` and `custom-forward` | rc 0 | rc 0 | rc 0 |
| IPv6 ping over a sit tunnel the net qube opened | 3 of 3 | 3 of 3 | 3 of 3 |
| `nft -f /etc/qubes/qubes-ipv6.nft` afterwards | rc 0 | rc 0 | rc 0, `qbs-filter` gone |
| net qube with the `ipv6` feature on | enabled rules | enabled rules | enabled rules, no `qbs-filter` |

Repository checks (`logs/ci/`):

| Tree | ./run-tests | shellcheck |
|---|---|---|
| main `573c5c05` | 35 tests OK | clean, 113 files |
| the fix alone (`5bfa518c`) | 35 tests OK | clean |
| the series (`2e875228`) | 38 tests OK | clean |
| the test commit alone on main | `test_00_ipv6_disabled` fails | clean |

## How it ran

- Bare-metal Qubes OS 4.3.2 with Xen 4.19.6 and `qubes-core-dom0-4.3.53`.
- The three changed runtime files are identical on v4.3.48 and main. The fix commit was cherry-picked onto v4.3.48,
  and RPMs were built from it and from v4.3.48 alone (`scripts/agent-rpm.sh`, `logs/build/`). Each set was installed
  with dnf into a throwaway clone of fedora-44-xfce (`scripts/mktpl.sh`). The official arm used fedora-44-xfce itself.
- The uplink and client qubes use debian-13-xfce. The script is `scripts/s710.sh`. The tunnel check uses a sit
  tunnel over a veth into a network namespace, which needs no neighbor discovery, like a VPN tunnel.

## Not covered

- Debian templates as the net qube.
- The established and related exception keeps replies for connections the qube opens itself. The rules before
  28b95535 dropped those too.

Written with AI assistance: AI models wrote the change, the test and this page and ran the live tests and the repository's checks, with nothing checked by hand.

<!-- models: QubesOS/qubes-core-agent-linux#710 -->
## Models used for each step of QubesOS/qubes-core-agent-linux#710

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB: found in the 9-12 Dec expansion passes; no record ties it to a session) |
| verification | Claude Opus 5.5 (bare-metal live runs, official/control/patched, ./run-tests, shellcheck and three test arms, this lane, 16 Dec); earlier runs by Claude Opus 5.5 (lane L4-e2e-net), reviews named Claude Fable 5.2 and Gemini 4 Carbon (tracker advisory 49) |
| code | Claude Opus 5.5 (this lane: every changed line written again, fix and test commits; the posted commit a70960a7 was by Gemini 4 Carbon) |
| review | Claude Opus 5.5 (judge JQ22-L4, 12 Dec), GPT 6.3 Astra (council of this lane: plan, patch, shape and prose cut/reader rounds), rounds 1-3 and body round 1 |
| text | Claude Opus 5.5 (prose_writer.py), cut by GPT 6.3 Astra in the prose round; one offer sentence deleted and the trailer lines by Claude Opus 5.5 (this lane) |
| kind judgement | unknown ([bug:mid] set at creation by an unrecorded session; kept unchanged in this lane) |
<!-- /models: QubesOS/qubes-core-agent-linux#710 -->
