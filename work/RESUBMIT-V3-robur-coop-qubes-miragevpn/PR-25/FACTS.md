# Facts for robur-coop/qubes-miragevpn#25 (kind bug:mid, no security claim)

Audience: the qubes-miragevpn maintainers (robur: hannesm, dinosaure, reynir; regular contributor palainp). They know Mirage, mirage-nat and this code; don't explain them. Their own PR bodies are one to three short sentences.

Title: `use the reassembled packet from the tunnel for NAT [bug:mid]` (the commit subject plus the tag).

## Visible (what and why, two or three sentences)

- Symptom: client qubes lose UDP replies that arrive through the VPN tunnel as IPv4 fragments (for example a UDP answer larger than the tunnel MTU). Ping, small UDP, DNS and TCP work.
- Cause: in `ingest_public` (packets from the OpenVPN tunnel), `Fragments.process` returns the reassembled packet, but the code binds it to `_packet` and passes the raw fragment's header and payload to `Nat.of_ipv4`. So the fragments go to NAT one by one, and none of the replies reach the client (observed; the exact point where they are dropped was not traced, so don't claim one).
- Change: pass the reassembled packet to `Nat.of_ipv4`, the same way the client side (`add_vif`) already does with `Option.bind`. One commit: two lines in `unikernel.ml` and the new hash in `qubes-miragevpn.sha256`.
- Issue line, after the folds: `Fixes #24`.

## Testing and verification (bold fold, three to five plain sentences)

- Where: bare-metal Qubes OS 4.3.2 with Xen 4.19.6. A Fedora client qube used the unikernel as its net qube, and the unikernel connected to an OpenVPN 2.7.10 server qube, which sent UDP replies of 2,500 and 3,500 bytes (2 and 3 fragments on its `tun0`).
- Before, on `main`: 0/3 replies of each size arrived. The server capture shows the fragments leaving `tun0`, and the client capture shows no reply.
- After, with the fix: 3/3 replies of each size arrived intact. Ping, a small UDP echo, DNS through the tunnel and an HTTP GET work the same on both builds.
- Build and hash: the tested source was built twice with the project's Dockerfile, both builds gave `d984370d...`, the value in `qubes-miragevpn.sha256` on the branch. The test ran on commit `f9fcab55` (the earlier two-commit version of this PR); this single commit has the same source tree, so the result applies unchanged (the proof page shows the tree check).
- Not tested: IPv6, an external uplink behind the server, outbound packets above the 1439-byte tunnel payload MTU. Only the Docker build was run (CI also runs Podman).
- Proof page link: PROOF_URL

## Plain folds (decisive lines only, each names what was run)

Fold 1, "Before: main". Run: the probe script `ovpn_client_probe.py` in the client qube (linked from the proof page). Lines, verbatim:
```
1_ping_56B: rc=0 3 packets transmitted, 3 received, 0% packet loss, time 2040ms
5_udp_2500B_fragmented_reply: 0/3 intact (expected_sha=43ea62bb23bd61ba)
5_udp_3500B_fragmented_reply: 0/3 intact (expected_sha=a68ff9d803a79ee9)
```

Fold 2, "After: with the fix, plus normal use". Same probe script. Lines, verbatim:
```
1_ping_56B: rc=0 3 packets transmitted, 3 received, 0% packet loss, time 2036ms
2_udp_small_echo: OK(b'ECHO:hello-vpn')
3_dns_over_vpn: OK(len=42 ip=10.99.0.1)
4_tcp_http_over_vpn: OK('VPN_HTTP_OK!')
5_udp_2500B_fragmented_reply: 3/3 intact (expected_sha=43ea62bb23bd61ba)
5_udp_3500B_fragmented_reply: 3/3 intact (expected_sha=a68ff9d803a79ee9)
```

Fold 3, "Build and hash check". Run: the Dockerfile build, then CI's comparison `sha256sum ./dist/qubes-miragevpn.xen` against `qubes-miragevpn.sha256`. Lines, verbatim:
```
Your unikernel binary is now ready in ./dist/qubes-miragevpn
CI_CHECK: SHA256 MATCHES
```
and the tree check:
```
$ git rev-parse f9fcab55^{tree} HEAD^{tree}
24db84bbb48fc349623af4167d55e1b7b50f6aa4
24db84bbb48fc349623af4167d55e1b7b50f6aa4
```

Every number above is on the proof page (PROOF_URL), which links the full captures, console logs and build logs.

## Not for the text

- Lab qube names, KSM state, dom0 package versions, how the bug was found, the PR's earlier history beyond the one clause about the tested commit.
- No disclosure sentence: the lane adds it after the writer.
