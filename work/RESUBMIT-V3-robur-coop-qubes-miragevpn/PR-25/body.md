Client qubes lose UDP replies that arrive through the tunnel as IPv4 fragments.  `ingest_public` ignores the reassembled packet returned by `Fragments.process` and passes each raw fragment separately to NAT. Pass the reassembled packet to `Nat.of_ipv4`, as `add_vif` does, and update the reproducible build hash.

<details><summary><strong>Testing and verification</strong></summary>

I tested on bare-metal Qubes OS 4.3.2 with Xen 4.19.6: a Fedora client qube used the unikernel as its net qube, and the unikernel connected to an OpenVPN 2.7.10 server qube that sent UDP replies of 2,500 and 3,500 bytes (2 and 3 fragments on its `tun0`). On `main`, 0/3 replies of each size arrived; the captures show fragments leaving the server's `tun0` but no reply at the client. With the fix, 3/3 replies of each size arrived intact, and ping, a small UDP echo, DNS through the tunnel and an HTTP GET work the same on both builds. Two builds of the tested source with the project's Dockerfile gave `d984370d...`, matching `qubes-miragevpn.sha256`. I tested the earlier two-commit version (`f9fcab55`), whose source tree matches this commit's. I didn't test IPv6, an external uplink behind the server, or outbound packets above the 1439-byte tunnel payload MTU, and I only ran the Docker build, not Podman. Full captures, console logs and build logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/robur-coop__qubes-miragevpn__25-rework/README.md

</details>

<details><summary>Before: main</summary>

Probe script `ovpn_client_probe.py` in the client qube (linked from the proof page):

```
1_ping_56B: rc=0 3 packets transmitted, 3 received, 0% packet loss, time 2040ms
5_udp_2500B_fragmented_reply: 0/3 intact (expected_sha=43ea62bb23bd61ba)
5_udp_3500B_fragmented_reply: 0/3 intact (expected_sha=a68ff9d803a79ee9)
```

</details>

<details><summary>After: with the fix, plus normal use</summary>

Same probe script:

```
1_ping_56B: rc=0 3 packets transmitted, 3 received, 0% packet loss, time 2036ms
2_udp_small_echo: OK(b'ECHO:hello-vpn')
3_dns_over_vpn: OK(len=42 ip=10.99.0.1)
4_tcp_http_over_vpn: OK('VPN_HTTP_OK!')
5_udp_2500B_fragmented_reply: 3/3 intact (expected_sha=43ea62bb23bd61ba)
5_udp_3500B_fragmented_reply: 3/3 intact (expected_sha=a68ff9d803a79ee9)
```

</details>

<details><summary>Build and hash check</summary>

Dockerfile build, then CI's `sha256sum ./dist/qubes-miragevpn.xen` against `qubes-miragevpn.sha256`:

```
Your unikernel binary is now ready in ./dist/qubes-miragevpn
CI_CHECK: SHA256 MATCHES
```

Tree check between the tested commit and this one:

```
$ git rev-parse f9fcab55^{tree} HEAD^{tree}
24db84bbb48fc349623af4167d55e1b7b50f6aa4
24db84bbb48fc349623af4167d55e1b7b50f6aa4
```

</details>

Fixes #24

Written with AI assistance: AI models found the bug, wrote the fix and this text, and ran the bare-metal test and the build, and no step was checked by hand.
