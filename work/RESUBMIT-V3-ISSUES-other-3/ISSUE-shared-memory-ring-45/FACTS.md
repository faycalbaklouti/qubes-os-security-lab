# FACTS: mirage/shared-memory-ring#45

Kind and tag: bug, [bug:mid] (kept). Not a security claim: a crash of the firewall unikernel is denial of service only. No security-grounds paragraph.

Title (new): An impossible producer index from the peer crashes qubes-mirage-firewall [bug:mid]
Lead (round 1): open with the practical effect: a client qube or the net qube can crash the firewall and cut off its other clients; then the missing check.

What the user sees: a qubes-mirage-firewall unikernel dies (out of memory, Solo5 abort) and every client qube behind it loses network, when one client qube or the net qube writes an impossible producer index into a shared ring.

Who hits it and when: any Mirage unikernel that uses `Ring.Rpc` (netfront/netback through mirage-net-xen, also block rings) facing a peer domain that writes a bad index. In Qubes, a client qube (backend side, `req_prod`) or the net qube (frontend side, `rsp_prod`) of qubes-mirage-firewall.

Cause (one sentence): `Ring.Rpc.Back.ack_requests` and `Ring.Rpc.Front.ack_responses` loop `while cons != prod` on the producer index the peer wrote, with no check that `prod - cons` is at most the number of ring slots, so with an index behind the consumer or far ahead of it they process more entries than the ring can hold.
Cause permalink: https://github.com/mirage/shared-memory-ring/blob/8278e6ea61c49438831ec1a18793eb9fc3d81c67/lib/ring.ml#L271-L279 (ack_requests; ack_responses is the same loop at L176-L184)

Observed (live, bare-metal Qubes OS 4.3.2, qubes-mirage-firewall 1c582c8 built with its Dockerfile against main 8278e6e and against #46 7b0bbbc):
- Backend: a hostile client qube sent 3 valid TX requests, then wrote `req_prod = 1` while the firewall's `req_cons` was 3. On main the firewall died; an innocent client lost ping, DNS, UDP and HTTP. With #46 the firewall logged an error for that ring and stayed up; the innocent client kept working.
- Frontend: a hostile net qube wrote `rsp_prod = 0xfffffff0` on the firewall's RX ring (rsp_cons 7). On main the firewall died; with #46 it raised a Failure for that ring and stayed up.

Decisive lines (for the one fold, verbatim from the proof page and the old body):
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

Expected: an impossible index is rejected for that ring; the unikernel keeps running and serving its other peers.
Actual: the loop runs until the unikernel runs out of memory.

Second effect, honest peer at the 32-bit wrap (from our comment on this issue, https://github.com/mirage/shared-memory-ring/issues/45#issuecomment-7741943121, program and output in its fold): an in-process test that pushed just over 2^32 requests through Ring.Rpc.Front and Ring.Rpc.Back sharing one page (no Xen): at the wrap, the backend on main kept calling its request callback past the 200 queued requests; with #46 every request and response arrived once and in order. An honest peer needs 2^32 requests on one ring to get there (about 50 days at 1,000 per second); counters restart at 0 on reconnect.

Sentence palainp quoted on 15 Dec, which MUST appear word for word in the body:
"The 32-bit wraparound cases were not run live (that would take billions of requests); only the unit tests cover them."
Current state to add right after it, as a plain correction (no "EDIT"): I was wrong about the unit tests; they don't take Ring.Rpc across 2^32. A separate in-process test without Xen, in the comment linked above, reproduced the wrap problem on main and passed with #46.
Use the proof page link only for the live firewall runs; its last sentence ('The unit tests cover that arithmetic') is outdated (follow-up for the orchestrator).

Do not repeat: the retracted claim that `Int32` comparisons break at 2^31 (wrong: OCaml ints hold the full unsigned 32-bit range on 64-bit builds).

Steps a maintainer can paste: the wrap test program and its exact commands are in the comment linked above (build against main 8278e6e or #46 7b0bbbc with ocamlopt, run `./wraptest`). The live hostile-peer runs need two Qubes qubes and are described on the proof page; no one-command reproducer for them.

Not covered: block rings were not fault-injected separately; the wrap was not run live (only in-process).

Fix (say 'Both cases pass with #46'): our PR #46 (https://github.com/mirage/shared-memory-ring/pull/46, "Fixes #45", open): bounds `prod - cons` by the ring size and raises a Failure for an impossible index, so the caller drops that ring.
Workaround: none.
Affected: shared-memory-ring main 8278e6e (v3.2.1), the current HEAD.
Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/mirage__shared-memory-ring__46/README.md

Disclosure facts: AI models (Claude) found the bug by code reading, ran the bare-metal tests and the in-process wrap test, and wrote the text; nobody re-ran the tests by hand.
