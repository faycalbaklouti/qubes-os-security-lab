### Tested

I tested this on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off). The setup was a Fedora client qube behind this unikernel, connected to a real OpenVPN 2.7.10 server qube. The server sent UDP replies big enough to be fragmented on `tun0`. On `main`, none of them reached the client. With this PR, all of them arrived intact, and ping, small UDP, DNS and HTTP worked the same on both builds. Captures, console logs and reproducible build hashes are in the proof folder: <PROOF_URL>.

```
2500-byte UDP reply (2 fragments):  main 0/3 delivered   PR 3/3 intact (sha256 43ea62bb23bd61ba...)
3500-byte UDP reply (3 fragments):  main 0/3 delivered   PR 3/3 intact (sha256 a68ff9d803a79ee9...)
ping / UDP echo / DNS / HTTP GET:   main pass            PR pass
```

IPv6, an external uplink behind the server, and outbound packets above the 1439-byte tunnel MTU were not tested.
