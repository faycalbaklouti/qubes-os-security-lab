# ben-grande/qusal#147, items 1 and 3: end-to-end run on bare-metal Qubes OS 4.3.2

Two of the four bugs in the issue were run live, on `main` and on the fix in ben-grande/qusal#148:
item 1 (`qvm-wireguard` trusts the `Endpoint` line from the WireGuard qube) and item 3
(`50-sys-wireguard-var` with no `DNS=` line). Item 2 (`qusal.SshAgent`) and item 4 (policy) are not part of this run.

Trees: `main` = `ec65bd82b62600d336563e4462609b6831d3f84b`, fix = `5d329b7a163b64f1c02011f53eee2f5e10adc0e8` (#148 head).
The real files from each tree were used unchanged; their sha256 are at the top of `run.log`.

Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel 6.18.64-1.qubes.fc41,
`qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, KSM off in dom0. Two throwaway AppVMs of
`fedora-44-xfce` (`qubes-core-agent-networking-4.3.48`, `nftables-1.1.6`): `e2e-tr2d-wg` (`provides_network=True`,
stands in for `sys-wireguard`) and `e2e-tr2d-cli` (its client). Both were removed after the run. Driver: `run.sh`, run as root in dom0.

## Results

| Check | main `ec65bd82` | fix `5d329b7` |
|---|---|---|
| Item 1: WireGuard qube returns `Endpoint = 0.0.0.0/0:1-65535`, dom0 runs `qvm-wireguard` | firewall: `accept` any host, udp and tcp `1-65535` | `Invalid Endpoint host/IPv4 address: 0.0.0.0/0`, firewall not changed |
| Item 1: `Endpoint = [2001:db8::1]:51820` | `line 55: ip: unbound variable`, exit 1, firewall not changed | `accept 2001:db8::1/128` udp/tcp 51820, then `drop` |
| Item 1 regression: `Endpoint = 198.51.100.7:51820` | `accept 198.51.100.7/32` udp/tcp 51820, then `drop` | same |
| Item 3: no `DNS=`; client sends 3 pings, a TCP connect to port 443 and 3 UDP packets to port 53 through the WireGuard qube | 0 / 0 / 0 packets leave (all new client connections dropped) | 3 / 3 / 0 (only DNS dropped) |
| Item 3 baseline: no qusal rules loaded | 3 / 3 / 3 | |

## How it ran

- Item 1: the client config is written to `/home/user/wireguard.conf` in the WireGuard qube, dom0 resets the qube's
  firewall and runs that tree's `qvm-wireguard <qube>`, then `qvm-firewall <qube> list`. The qube has no `wg-quick`,
  so the script's last step (restart the tunnel, run the network hook) exits 127 after the firewall rules are written.
- Item 3: inside the WireGuard qube, `/etc/wireguard/wireguard.conf` without `DNS=`, then the tree's
  `50-sys-wireguard-var`, `nft -f 55-sys-wireguard-tunnel`, `nft -f 60-sys-wireguard-nat` (the same order and files the
  qusal network hook and qubes-firewall use). A dummy interface `wg0` with a route to `10.201.0.0/24` stands in for the
  tunnel. The client qube sends traffic to `10.201.0.5`; an nftables counter table at postrouting (before source NAT)
  counts the client's packets that leave through `wg0`, per protocol.

## Not covered

- No real WireGuard tunnel or `wg-quick` service; item 3 uses a dummy `wg0`. Packets from the uplink side were not tested.
- `qvm-wireguard` was run from a root shell in dom0, not through the qusal Salt install.

## Files

- `run.sh`: the driver. `run.log`: verbatim output of the run (2026-12-12 12:16-12:18 UTC).
- An independent run of the same fix, including the audiovm policy part, is in `../ben-grande__qusal__148/`.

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
