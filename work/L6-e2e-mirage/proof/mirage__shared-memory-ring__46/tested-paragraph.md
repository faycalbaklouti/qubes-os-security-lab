### Tested

I built `qubes-mirage-firewall` `1c582c8` reproducibly against this PR (`7b0bbbc2`) and against `main` (`8278e6ea`). I then ran it on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off) with a hostile client qube writing `req_prod` behind `req_cons`, and a hostile NetVM writing `rsp_prod=0xfffffff0`. On `main` the firewall ran out of memory and crashed, taking an innocent client offline with it. With this PR it rejected both rings, stayed up, and the innocent client kept passing ping, DNS, UDP and HTTP. Full logs, hashes and setup are in <PROOF_URL>.

```
main, backend:   Fatal error: allocation failure during minor GC
main, frontend:  Fatal error: allocation failure during minor GC
PR,   backend:   Failure("Ring.Rpc.Back.ack_requests: Netif.Backend.TX: impossible req_prod 1 (req_cons 3, 256 slots)")
PR,   frontend:  Failure("Ring.Rpc.Front.ack_responses: Netif.RX.0: impossible rsp_prod 4294967280 (rsp_cons 7, 256 slots)")
```

The block rings weren't fault-injected separately, and 32-bit index wraparound is covered only by the unit tests (`dune runtest`, 3/3).
