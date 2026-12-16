# qubes-miragevpn#25: proof for the revised branch

Client qubes lose UDP replies that arrive through the VPN tunnel as IPv4 fragments. With the fix they arrive intact, and ping, small UDP, DNS and HTTP work the same on both builds.

PR: https://github.com/robur-coop/qubes-miragevpn/pull/25

The revised branch has one commit instead of two. Its source tree is the same as the tree of commit `f9fcab55`, which was built and tested end to end. So the build and the results below apply to it unchanged. The full captures, console logs and build logs are in the original proof folder:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/64c342320cd1c1fe7fb9baa9aecb1cc7d9723892/proofs/robur-coop__qubes-miragevpn__25/README.md

## Same tree as the tested commit

Run in a clone that has fetched the PR head:

```text
$ git rev-parse f9fcab55^{tree} HEAD^{tree}
24db84bbb48fc349623af4167d55e1b7b50f6aa4
24db84bbb48fc349623af4167d55e1b7b50f6aa4
$ git diff --quiet f9fcab55 HEAD; echo "exit $?"
exit 0
```

## Results

Bare-metal Qubes OS 4.3.2 with Xen 4.19.6. A Fedora client qube used the unikernel as its net qube, and the unikernel connected to an OpenVPN 2.7.10 server qube. The probe script ran in the client qube:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/64c342320cd1c1fe7fb9baa9aecb1cc7d9723892/proofs/robur-coop__qubes-miragevpn__25/raw/ovpn_client_probe.py

| Test | `main` | Fix |
|---|---|---|
| 2,500-byte UDP reply (2 fragments on the server's `tun0`) | 0/3 delivered | 3/3 delivered intact |
| 3,500-byte UDP reply (3 fragments on the server's `tun0`) | 0/3 delivered | 3/3 delivered intact |
| 56-byte ICMP ping | 3/3 | 3/3 |
| Small UDP echo | pass | pass |
| DNS through the tunnel, redirected to `--resolver` | pass | pass |
| TCP HTTP GET | pass | pass |

On `main`, the server capture shows the fragments leaving `tun0`, and the client capture shows no reply.

Before, on `main` 102878042f (from raw/out/base/run.txt):

```text
1_ping_56B: rc=0 3 packets transmitted, 3 received, 0% packet loss, time 2040ms
2_udp_small_echo: OK(b'ECHO:hello-vpn')
3_dns_over_vpn: OK(len=42 ip=10.99.0.1)
4_tcp_http_over_vpn: OK('VPN_HTTP_OK!')
5_udp_2500B_fragmented_reply: 0/3 intact (expected_sha=43ea62bb23bd61ba)
5_udp_3500B_fragmented_reply: 0/3 intact (expected_sha=a68ff9d803a79ee9)
```

After, with the fix (from raw/out/head/run.txt):

```text
1_ping_56B: rc=0 3 packets transmitted, 3 received, 0% packet loss, time 2036ms
2_udp_small_echo: OK(b'ECHO:hello-vpn')
3_dns_over_vpn: OK(len=42 ip=10.99.0.1)
4_tcp_http_over_vpn: OK('VPN_HTTP_OK!')
5_udp_2500B_fragmented_reply: 3/3 intact (expected_sha=43ea62bb23bd61ba)
5_udp_3500B_fragmented_reply: 3/3 intact (expected_sha=a68ff9d803a79ee9)
```

## Build

The tested tree was built twice with the project's `Dockerfile`. Both builds gave `d984370d5068cfbaa429623cfe9aa879496111193a35fc669c73df17d35aebfb`, the value in `qubes-miragevpn.sha256` on the branch. The build of `main` gave 6277142f..., the hash in the upstream hash file. The build check is the comparison CI runs, `sha256sum ./dist/qubes-miragevpn.xen` against `qubes-miragevpn.sha256`. From `raw/build-head-tail.txt`:

```text
Your unikernel binary is now ready in ./dist/qubes-miragevpn
CI_CHECK: SHA256 MATCHES
```

Only the Docker build was run. CI also runs the Podman workflow.

## Not covered

- IPv6 traffic through the tunnel.
- An external uplink behind the OpenVPN server.
- Outbound packets above the 1439-byte tunnel payload MTU.
- Package freshness against `security-testing` on the test host was not checked.

Written with AI assistance: AI models found the bug, wrote the fix, ran the bare-metal test and the tree comparison, and wrote this page, and no step was checked by hand.

<!-- models: robur-coop/qubes-miragevpn#25 -->
## Models used for each step of robur-coop/qubes-miragevpn#25

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (audit session ses_d9bc18197ffeTlvZoRRrEif0cA, per RESUBMIT-ATTRIB/attribution.json) |
| verification | Claude Opus 5.5 (lane L6-e2e-mirage, bare-metal end-to-end run and proof folder, per attribution.json); tree-identity check of the rework by Claude Opus 5.5 (this lane) |
| code | Claude Opus 5.5 (this lane, rewritten in this session; the earlier patch by Gemini 4 Carbon in lane L6b is replaced; the resulting tree is identical) |
| review | earlier: Claude Opus 5.5 (review lane MV, per attribution.json), council (this lane): plan round 1, shape round 2 and cut-only prose round 3 by GPT 6.3 Astra (openai/gpt-6.3-astra) |
| text | Claude Fable 5.1 (prose_writer.py, clean context, WRITER-OUT model=claude-fable-5-1) wrote the body; GPT 6.3 Astra cut it in round 3; Claude Opus 5.5 (this lane) wrote FACTS.md, the commit message, the title and the disclosure sentence |
| kind judgement | [bug:mid] kept from the original filing (judge model unknown in attribution.json); confirmed as a functional bug with no security claim by the round-1 critic GPT 6.3 Astra |
<!-- /models: robur-coop/qubes-miragevpn#25 -->
