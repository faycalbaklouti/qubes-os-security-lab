# Facts: mirage/shared-memory-ring#46 (revised branch)

Kind and title: [bug:mid]. Denial of service only: a client qube or the net qube can crash qubes-mirage-firewall (and with it the network of every other client). Under the Qubes threat model DoS is not a security issue, so no security grounds section. Title: "Ring.Rpc: reject impossible producer indices from the peer [bug:mid]" (the fix commit's subject).

Symptom: a peer that writes an impossible producer index into a shared Ring.Rpc ring makes the consumer revisit slots until the unikernel runs out of memory. In qubes-mirage-firewall a hostile client qube (TX ring, Ring.Rpc.Back) or the net qube (RX ring, Ring.Rpc.Front) crashes the firewall, and the other client qubes lose their network.

Who and when: anyone running a Mirage unikernel with Xen netfront/netback over this library (qubes-mirage-firewall, other Mirage net or block devices), whenever the peer writes a producer index behind the consumer or more than one ring ahead. The peer controls the shared index; no wrap is needed (palainp on #45: "the other end controls the value").

Cause: Back.ack_requests and Front.ack_responses loop "while cons != prod", where prod is the unsigned 32-bit index read from the shared page and cons our own counter. The other checks (unconsumed requests/responses, Front.to_string) subtract the two without reducing modulo 2^32.

Change (commit 2 of 3, d45e674; commits 11f3774, d45e674, d3dfeaf on base main 8278e6ea): one distance function, modulo 2^32 like RING_IDX in C, and one check that raises Failure with the ring name and both indices when the distance is larger than the ring; both consumer loops consume exactly that many slots. The same distance is used in has_unconsumed_requests/responses and Front.to_string. Our own counters and the event writes are unchanged. ring.mli documents the Failure. The caller (mirage-net-xen) already catches it: it logs "Failed to read the ring" and stops reading that ring, and the firewall keeps serving others.

Why this design: the bound sits next to slot, the one place that turns indices into slots, instead of a copy in each loop; only the places where a shared index meets our counter are reduced. The mask is Int64.to_int 0xffff_ffffL, so it still compiles where int has 31 bits (a 0xffff_ffff literal doesn't); there it is -1, the distance stays signed and negative values are rejected.

Other commits: commit 1 "test: fail lwt_test when a test case fails" (lwt_test discarded run_test_tt's result, so dune runtest passed even with failing cases; now run_test_tt_main). Commit 3 adds two OUnit cases (Back and Front): a full ring is consumed; a producer behind the consumer and one more than a ring ahead are rejected before any slot is consumed.

Compared with the PR as first posted: same behaviour, smaller; no masking of our own increments or event writes; one check instead of two copies; tests in their own commit. Don't mention this history in the body (current state only).

Verification (for the bold Testing and verification fold, three to five sentences):
- Built qubes-mirage-firewall 1c582c8 with the project's builder image, once against main (published earlier build, sha256 a2be6be5...) and once against the branch head d3dfeaf (tree 4bff1561, sha256 0ae29f1c...). Ran both on bare-metal Qubes OS 4.3.2 (16 Dec 2026, KSM off) as the firewall between an innocent client qube and the net qube.
- Backend: hostile client sends 3 requests then writes req_prod=1 (req_cons=3). main: firewall dies, innocent client loses ping, DNS, UDP, HTTP. Branch: Failure logged, same domain ID before and after, innocent client passes ping, DNS, UDP, HTTP.
- Frontend: hostile net qube writes rsp_prod=0xfffffff0 (rsp_cons=7). main: firewall dies. Branch: Failure logged, firewall keeps running (domain state -b----; on main --psc-, crashed).
- 2^32 wraparound of the shared indices, in one process without Xen: the program from our #45 comment pushed 4294977400 requests through Front and Back: main fails at the wrap (backend keeps consuming past the 200 queued requests); branch: all requests and responses once and in order. This does not cover event notifications across the wrap; no text may claim the ring keeps working after 2^32 requests in general.
- Unit: dune runtest exit 0 at every commit; the two new cases fail on main and with the fix reverted, pass on the branch.
- Not covered: block rings not fault-injected; the mask was not compiled or run on 32-bit OCaml (no 32-bit switch available). Event notifications across the 2^32 wrap are not checked or claimed.
- Proof link: PROOF_URL (the folder's README has all logs and hashes).

Decisive lines (for the plain trace folds, only these):
main, backend:   Fatal error: allocation failure during minor GC
main, frontend:  Fatal error: allocation failure during minor GC
branch, backend: [ERROR] [net-xen channel] [Backend-RX] Failed to read the ring: Failure("Ring.Rpc: Netif.Backend.TX: impossible producer index 1 (consumer 3, 256 slots)")
branch, frontend: [ERROR] [net-xen channel] [Frontend-RX] Failed to read the ring: Failure("Ring.Rpc: Netif.RX.0: impossible producer index 4294967280 (consumer 7, 256 slots)")
branch, innocent client after the attack: [after_attack] ping_198.51.100.7: rc=0 2 packets transmitted, 2 received, 0% packet loss; dns_query: OK; udp_echo: OK; http_get: OK('SMR_OK!')
wrap, main:   FAIL in round 21474837 after 4294967400 requests queued: backend kept consuming past the 200 queued requests
wrap, branch: OK: 4294977400 requests and 4294977400 responses in 21474887 rounds, all in order

References: Fixes #45.

Trailer (added by the lane, not the writer): last line "Written with AI assistance: ..." (do not write it).
