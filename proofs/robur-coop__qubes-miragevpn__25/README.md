# robur-coop/qubes-miragevpn#25: end-to-end proof

On `main`, qubes-miragevpn drops UDP replies that arrive through the tunnel as IPv4 fragments, so none of them reach the client qube. With the PR head, the same replies are reassembled and delivered intact. Normal traffic (ping, small UDP, DNS, HTTP) behaves the same on both builds.

[robur-coop/qubes-miragevpn#25](https://github.com/robur-coop/qubes-miragevpn/pull/25) is open on 18 December 2026. On 16 December 2026 it was revised to one commit, `15cf74fd`, with the same source tree as the tested `f9fcab55`. The [record of that revision](../robur-coop__qubes-miragevpn__25-rework/README.md), which the PR description links, shows the tree check and points back to this page for the full captures and logs.

## Results

| Test | `main` | PR head |
|---|---|---|
| 2,500-byte UDP reply (2 fragments on `tun0`: 1480 + 1028 bytes) | 0/3 delivered | 3/3 delivered intact |
| 3,500-byte UDP reply (3 fragments on `tun0`: 1480 + 1480 + 548 bytes) | 0/3 delivered | 3/3 delivered intact |
| 56-byte ICMP ping | 3/3 | 3/3 |
| 17-byte UDP echo | pass | pass |
| DNS to 10.139.1.1 port 53, redirected to 10.8.0.1 port 53 | pass | pass |
| TCP HTTP GET | pass | pass |

With the PR head, the client received replies with SHA-256 hashes `43ea62bb23bd61ba...` (2,500 bytes) and `a68ff9d803a79ee9...` (3,500 bytes). On `main`, `client-eth0.pcap` has no reply packets for the fragmented tests, while `srv-tun0.pcap` shows the fragments leaving the server. So the replies are lost inside the unikernel.

## Builds

Commit, then the sha256 of `qubes-miragevpn.xen`:

- Base (`main`): `102878042f24c46479b418c4f2f0127b1fe9524d`, `6277142f106f139db020dc085b59a979bc521ca051c10555b0e161ad618bd2af`.
- PR head: `f9fcab55ba44ec763a3b70de390ea266c4ad5835`, `d984370d5068cfbaa429623cfe9aa879496111193a35fc669c73df17d35aebfb`.

The base hash matches upstream `qubes-miragevpn.sha256`. The PR head was built twice with the project's `Dockerfile` image. Both builds gave the same hash, and it matches the `qubes-miragevpn.sha256` in the PR.

## Environment

Bare-metal Qubes OS 4.3.2:

- `qubes-core-dom0-4.3.53-1.fc41`
- `xen-hypervisor-4.19.6-7.fc41`
- dom0 kernel `6.18.64-1.qubes.fc41.x86_64`
- KSM (Linux memory page merging) off (`ksm/run=0`)

## Topology

All three throwaway qubes were removed after the run. The client uses the VPN qube as its net qube, and the VPN qube uses the OpenVPN server qube. In the logs their names end in `-vclient`, `-vpn` and `-ovpnsrv`.

The client is a Fedora 44 AppVM at `10.137.0.67`.

The VPN qube runs `qubes-miragevpn` as a PVH StandaloneVM with 64 MB RAM. Kernel options are `--resolver=10.8.0.1 --config_key=/config.ovpn`, and `vpn.tar` is imported into `:root`.

The OpenVPN server qube is a Fedora 44 AppVM with `provides_network=True`. It runs `openvpn-2.7.10-1.fc44.x86_64` on `10.8.0.1/24` with `AES-256-GCM`, `tls-crypt` and `disable-dco`. It also serves DNS on `10.8.0.1:53`, HTTP on `10.99.0.1:8080`, and a UDP echo/payload server on `10.99.0.1:9999`.

## Raw files

- `raw/out/{base,head}/srv-tun0.pcap` and `.txt`: the capture on `tun0` in the OpenVPN server qube.
- `raw/out/{base,head}/client-eth0.pcap` and `.txt`: the capture on `eth0` in the client.
- `miragevpn-console.txt`: the unikernel console log.
- Build logs: the output of both Docker builds.

## Not covered

- An external internet uplink behind the OpenVPN server.
- IPv6 traffic through the tunnel.
- Outbound packets bigger than the 1439-byte tunnel payload MTU. Splitting those is done by the existing `mirage-nat` outbound MTU code, which is outside `ingest_public`.
- Package freshness against `security-testing` on the bare-metal host was not checked.

<!-- models: robur-coop/qubes-miragevpn#24 -->
## Models used for each step of robur-coop/qubes-miragevpn#24

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon |
| verification | Gemini 4 Carbon (code); bare-metal run in the proof |
| review | earlier: Claude Opus 5.5; council (this lane): plan, cut and reader critiques by GPT 6.3 Astra (openai/gpt-6.3-astra), rounds recorded in council_record |
| text | Claude Fable 5.1 (prose_writer.py, clean context, writer gate: Fable 5.2 constrained) wrote the draft; Claude Opus 5.5 (this lane) wrote the fact sheet and made the edits after the writer and after the cut, recorded in RESPONSES.md |
| kind judgement | [bug:mid] kept from the original filing; confirmed as a functional bug by the round-1 critic GPT 6.3 Astra |
<!-- /models: robur-coop/qubes-miragevpn#24 -->

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
