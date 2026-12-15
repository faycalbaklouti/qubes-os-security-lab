Target: https://github.com/mirage/mirage-net-xen/issues/128 (no comments; checked 14 Dec 2026)
Current visible words: 543, a five-row table of different problems, and 8 links. Proposed: see the count in GAP-REPORT.md.
What changes: the issue covers one problem, the row the old text itself called the one "I'd look at first" (D3.8). The four other harness results become one sentence, and can be filed separately if the maintainer wants them. The evidence tier stays explicit: harness with the Xen layer mocked, nothing reproduced in a running unikernel.

--- TITLE ---
Netif backend can queue more RX requests than the ring has slots [bug:mid]

--- BODY ---
A misbehaving netfront, for example a client qube when `Netif` is the backend as in qubes-mirage-firewall, can make the backend queue more RX requests than the ring has slots. When the frontend moves the RX `req_prod` forward again before the backend has responded, 512 requests end up in `rx_grants` on a 256-slot ring.

`post_receive` ([netif.ml#L581](https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L581)) and `backend_get_n_grefs` (#L181) move every new RX request into `rx_grants` on each wake-up, and the comment there says the list is bounded by the ring. `ack_requests` only checks `req_prod - req_cons`, not `req_prod - rsp_prod_pvt` (Xen's `RING_REQUEST_PROD_OVERFLOW`), so each new batch is accepted while the earlier ones are still unanswered. The bound I proposed in mirage/shared-memory-ring#46 doesn't cover this: the 512 is the same with and without it.

This comes from a harness that compiles the real mirage-net-xen 2.1.9 (`03d7ac1`) and shared-memory-ring 3.2.1 with the Xen layer mocked. It stops after two batches, so it didn't run the backend out of memory, and nothing was reproduced in a running unikernel. The same harness found four smaller cases where peer-written ring values end `listen` or leave the TX ring a response behind. They are in the record, and I can file them separately if you want them.

Record, harness and the patches I used as notes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6a6436421ae6baa7648d140ff70ef8725ce5a610/proofs/mirage__mirage-net-xen__ring-and-ndpv6/README.md

Written with AI assistance.
