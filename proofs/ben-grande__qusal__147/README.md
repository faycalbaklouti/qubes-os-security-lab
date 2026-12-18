# ben-grande/qusal#147, items 1 and 3: `main` against the first fix, on bare-metal Qubes OS 4.3.2

The live test compared qusal main with the first head of ben-grande/qusal#148. Item 1: `qvm-wireguard` puts the `Endpoint` line from the WireGuard qube into the dom0 firewall without checking it, so `0.0.0.0/0:1-65535` opened the firewall to any host and port. Item 3: without a `DNS=` line, `50-sys-wireguard-var` drops every new client connection, not only DNS. The fix refused that endpoint, handled an IPv6 endpoint and dropped only DNS. The run was on 12 Dec 2026.

The issue is open on 18 Dec 2026, and its description links this page. The fix in #148 was revised on 16 Dec, and [its test record](../ben-grande__qusal__148-v3/README.md) covers the revision. Items 2 and 4, `qusal.SshAgent` and the policy, are not part of this run.

## Result

| Check | `main` `ec65bd82` | Fix `5d329b7` |
|---|---|---|
| Item 1: the WireGuard qube returns `Endpoint = 0.0.0.0/0:1-65535`, and dom0 runs `qvm-wireguard` | firewall: `accept` any host, udp and tcp `1-65535` | `Invalid Endpoint host/IPv4 address: 0.0.0.0/0`, firewall not changed |
| Item 1: `Endpoint = [2001:db8::1]:51820` | `line 55: ip: unbound variable`, exit 1, firewall not changed | `accept 2001:db8::1/128` udp/tcp 51820, then `drop` |
| Item 1 regression: `Endpoint = 198.51.100.7:51820` | `accept 198.51.100.7/32` udp/tcp 51820, then `drop` | same |
| Item 3: no `DNS=`, and the client sends 3 pings, a TCP connect to port 443 and 3 UDP packets to port 53 through the WireGuard qube | 0 / 0 / 0 packets leave (all new client connections dropped) | 3 / 3 / 0 (only DNS dropped) |
| Item 3 baseline: no qusal rules loaded | 3 / 3 / 3 | |

## Setup

- Trees: `main` = `ec65bd82b62600d336563e4462609b6831d3f84b`, fix = `5d329b7a163b64f1c02011f53eee2f5e10adc0e8`, the head of #148 at the time. Both trees supplied unmodified files. Their sha256 are at the top of `run.log`.
- Bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`. KSM was off in dom0, and nothing here depends on timing or memory.
- Two throwaway AppVMs of `fedora-44-xfce` (`qubes-core-agent-networking-4.3.48`, `nftables-1.1.6`): a WireGuard qube with `provides_network=True`, which stands in for `sys-wireguard`, and its client qube. Both were removed after the run.
- Driver: `run.sh`, run as root in dom0.

## How it ran

- Item 1: the client config is written to `/home/user/wireguard.conf` in the WireGuard qube. dom0 resets the firewall of that qube, runs `qvm-wireguard <qube>` from the tree under test, then `qvm-firewall <qube> list`. The qube has no `wg-quick`, so the last step of the script (restart the tunnel, run the network hook) exits 127 after the firewall rules are written.
- Item 3: inside the WireGuard qube, `/etc/wireguard/wireguard.conf` has no `DNS=` line. Then the tree's `50-sys-wireguard-var` runs, followed by `nft -f 55-sys-wireguard-tunnel` and `nft -f 60-sys-wireguard-nat`, in the same order and with the same files that the qusal network hook and qubes-firewall use. A dummy interface `wg0` with a route to `10.201.0.0/24` stands in for the tunnel. The client qube sends traffic to `10.201.0.5`. An nftables counter table at postrouting, before source NAT, counts per protocol the client packets that leave through `wg0`.

## Not covered

- No real WireGuard tunnel or `wg-quick` service.  Packets from the uplink side were not tested.
- `qvm-wireguard` was run from a root shell in dom0, not through the qusal Salt install.

## Files

- [`run.sh`](run.sh): the driver. [`run.log`](run.log): the unedited output of the run, 2026-12-12 12:16-12:18 UTC.
- An independent run of the same fix, including the audiovm policy part, is in [`../ben-grande__qusal__148/`](../ben-grande__qusal__148/README.md).

<!-- models: ben-grande/qusal#147 -->
## Models used for each step of ben-grande/qusal#147

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5 (bare-metal run of items 1 and 3); Claude Fable 5.2 and Gemini 4 Carbon (earlier review records) |
| fix | Claude Opus 5.5 and Gemini 4 Carbon (PR #148 patch, per attribution records) |
| review | Claude Opus 5.5 (earlier judge review) |
| earlier text | Gemini 4 Neon and Claude Opus 5.5 |
| plan | Claude Opus 5.5 (this lane, 16 Dec) |
| plan critique | GPT 6.3 Astra (council round 2) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context, then revisions by Claude Opus 5.5 in this lane after the plan round) |
| text critique | GPT 6.3 Astra (round 1 on the body, round 3 on title and body) |
<!-- /models: ben-grande/qusal#147 -->

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
