# Planned in-place edit: mirage/shared-memory-ring#45

Verdict: CONTRADICTS one word of the impact. The body claims only `dune runtest` results (stated plainly), but says
the unbounded loop is "freezing a single-threaded unikernel such as `qubes-mirage-firewall`". The live bare-metal run
(published for #46) shows the stock firewall does not hang: it runs out of memory and aborts
(`Fatal error: allocation failure during minor GC`, `Solo5: solo5_abort() called`), the firewall domain is gone, and the
other client behind it loses network. Correct "freezing" to "crashing" and add the live result.

No maintainer reply on #45; nothing quoted.

## Replace (What breaks, item 1)

Old:
> `ack_requests` / `ack_responses` loops over all 50 million indices instead of rejecting `pending > nr_ents`, freezing a single-threaded unikernel such as `qubes-mirage-firewall`.

New:
> `ack_requests` / `ack_responses` walks the whole bogus range instead of rejecting `pending > nr_ents`. In `qubes-mirage-firewall` this runs the unikernel out of memory and it aborts, so every qube behind that firewall loses network.

## Add (after the `dune runtest` paragraph, before the reference diff links)

> Tested end to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off) with `qubes-mirage-firewall` `1c582c8` built with its Dockerfile against this library's `main` (`8278e6e`) and against #46 (`7b0bbbc`). A client qube (root in its own qube) sent 3 valid TX requests and then set `req_prod = 1` while the firewall's `req_cons` was 3; separately the netvm set `rsp_prod = 0xfffffff0` on the firewall's RX ring. Full record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/879db18236544e602e9d2f84774adcf4c06699a4/proofs/mirage__shared-memory-ring__46/README.md
>
> ```text
> main, client writes req_prod=1:
>   Fatal error: allocation failure during minor GC
>   Solo5: solo5_abort() called
>   e2e-l6-sfw is an invalid domain identifier (rc=-6)
>   [after_attack] ping_198.51.100.7: rc=1 2 packets transmitted, 0 received, 100% packet loss
> #46, same attack:
>   [ERROR] [net-xen channel] [Backend-RX] Failed to read the ring: Failure("Ring.Rpc.Back.ack_requests: Netif.Backend.TX: impossible req_prod 1 (req_cons 3, 256 slots)")
>   [after_attack] ping_198.51.100.7: rc=0 2 packets transmitted, 2 received, 0% packet loss
> ```
>
> The 32-bit wraparound cases were not run live (that would take billions of requests); only the unit tests cover them.

## Fold

None: the lines above are the proof. Front-direction run, versions and full consoles are in the linked record
(`raw/out/{back,front}-{base,head}/`).

## Source of the run

Lane L6 (L6-e2e-mirage) on perf2bm, 12 Dec 2026 10:38-10:41 UTC, published at tracker `879db18` as the #46 proof.
TR2b re-checked the raw `run.txt` files (`back-base`, `back-head`, `front-base`, `front-head`); the quoted lines are
verbatim from `raw/out/back-base/run.txt` and `raw/out/back-head/run.txt` (timestamps trimmed).
