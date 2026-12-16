# An impossible producer index from the peer crashes qubes-mirage-firewall [bug:mid]

### Qubes OS release

Qubes OS 4.3.2 with qubes-mirage-firewall 1c582c8, built against shared-memory-ring main 8278e6e (v3.2.1, the current HEAD).

### Brief summary

A client qube or the net qube can crash qubes-mirage-firewall and cut off every other client behind it. It only has to write an impossible producer index into a shared ring. The firewall then runs out of memory and Solo5 aborts.

`Ring.Rpc.Back.ack_requests` and `Ring.Rpc.Front.ack_responses` loop `while cons != prod` on the index the peer wrote, with no check that `prod - cons` is at most the number of ring slots ([ring.ml#L271-L279](https://github.com/mirage/shared-memory-ring/blob/8278e6ea61c49438831ec1a18793eb9fc3d81c67/lib/ring.ml#L271-L279); `ack_responses` is the same loop at L176-L184). With an index behind the consumer, or far ahead of it, they process more entries than the ring can hold. Any Mirage unikernel that uses `Ring.Rpc` against a peer domain is exposed the same way, block rings included. In Qubes the peer is a client qube on the backend side (`req_prod`) or the net qube on the frontend side (`rsp_prod`).

An honest peer reaches a milder form of the same bug when a counter wraps at 2^32. In an in-process test without Xen (program and output in [my comment below](https://github.com/mirage/shared-memory-ring/issues/45#issuecomment-7741943121)), the backend on main kept calling its request callback past the 200 queued requests. That takes 2^32 requests on one ring, about 50 days at 1,000 per second, and counters restart at 0 on reconnect.

PR #46 bounds `prod - cons` by the ring size and raises a `Failure` for an impossible index, so the caller drops that ring. Both cases pass with #46.

### Steps to reproduce

The hostile-peer runs need two qubes; the setup is on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/mirage__shared-memory-ring__46/README.md). There is no one-command reproducer for them.

The wrap test runs without Xen. The program and its commands are in [my comment below](https://github.com/mirage/shared-memory-ring/issues/45#issuecomment-7741943121): build it against main 8278e6e or #46 7b0bbbc with ocamlopt, then run `./wraptest`.

### Expected behavior

An impossible index is rejected for that ring; the unikernel keeps running and serving its other peers.

### Actual behavior

The loop runs until the unikernel runs out of memory.

### Additional information

Observed on bare-metal Qubes OS 4.3.2. A hostile client qube sent 3 valid TX requests, then wrote `req_prod = 1` while the firewall's `req_cons` was 3. On main the firewall died and an innocent client lost ping, DNS, UDP and HTTP; with #46 the firewall logged an error for that ring and stayed up, and the innocent client kept working. A hostile net qube wrote `rsp_prod = 0xfffffff0` on the firewall's RX ring (`rsp_cons` 7). On main the firewall died; with #46 it raised a `Failure` for that ring and stayed up. Full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/mirage__shared-memory-ring__46/README.md).

The 32-bit wraparound cases were not run live (that would take billions of requests); only the unit tests cover them. I was wrong about the unit tests; they don't take `Ring.Rpc` across 2^32. A separate in-process test without Xen, in the comment linked above, reproduced the wrap problem on main and passed with #46. Block rings were not fault-injected separately.

<details><summary>Decisive lines</summary>

```
main, client writes req_prod=1:
  Fatal error: allocation failure during minor GC
  Solo5: solo5_abort() called
  [after_attack] ping_198.51.100.7: rc=1 2 packets transmitted, 0 received, 100% packet loss
#46, same attack:
  [ERROR] [net-xen channel] [Backend-RX] Failed to read the ring: Failure("Ring.Rpc.Back.ack_requests: Netif.Backend.TX: impossible req_prod 1 (req_cons 3, 256 slots)")
  [after_attack] ping_198.51.100.7: rc=0 2 packets transmitted, 2 received, 0% packet loss
main, net qube writes rsp_prod=0xfffffff0:
  Fatal error: allocation failure during minor GC
#46, same:
  Failure("Ring.Rpc.Front.ack_responses: Netif.RX.0: impossible rsp_prod 4294967280 (rsp_cons 7, 256 slots)")
```

</details>

AI models (Claude) found this by code reading, ran the bare-metal and in-process tests, and wrote this text; nobody re-ran the tests by hand.
