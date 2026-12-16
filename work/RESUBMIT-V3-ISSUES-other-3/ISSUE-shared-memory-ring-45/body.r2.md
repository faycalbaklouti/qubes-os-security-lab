A client qube or the net qube can crash qubes-mirage-firewall and cut off every other client behind it, by writing an impossible producer index into a shared ring. The firewall then runs out of memory and Solo5 aborts.

`Ring.Rpc.Back.ack_requests` and `Ring.Rpc.Front.ack_responses` loop `while cons != prod` on the index the peer wrote, with no check that `prod - cons` is at most the number of ring slots ([ring.ml#L271-L279](https://github.com/mirage/shared-memory-ring/blob/8278e6ea61c49438831ec1a18793eb9fc3d81c67/lib/ring.ml#L271-L279), and the same loop at L176-L184). With an index behind the consumer, or far ahead of it, they process more entries than the ring can hold. In the firewall the peer is a client qube writing `req_prod`, or the net qube writing `rsp_prod`.

On bare-metal Qubes OS 4.3.2, a hostile client qube sent 3 valid TX requests and then wrote `req_prod = 1` while the firewall's `req_cons` was 3. On main (`8278e6e`) the firewall died and an innocent client lost ping, DNS, UDP and HTTP. A hostile net qube writing `rsp_prod = 0xfffffff0` on the firewall's RX ring crashed it the same way. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/mirage__shared-memory-ring__46/README.md

The 32-bit wraparound cases were not run live (that would take billions of requests); only the unit tests cover them.

I was wrong about the unit tests: they don't take `Ring.Rpc` across 2^32. A separate in-process test without Xen, in [my comment below](https://github.com/mirage/shared-memory-ring/issues/45#issuecomment-7741943121), shows that at the wrap the backend on main keeps consuming past the queued requests. An honest peer needs 2^32 requests on one ring to get there.

Both cases pass with #46: the firewall rejects the bad ring and keeps serving the other client, and the wrap test delivers every request once and in order.

<details><summary>Firewall console and innocent client, main and #46</summary>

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

Written with AI assistance: AI models found this by code reading, ran the bare-metal and in-process tests, and wrote this text, and nobody re-ran the tests by hand.
