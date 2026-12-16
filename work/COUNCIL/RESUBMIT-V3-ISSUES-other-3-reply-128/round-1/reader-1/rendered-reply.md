Yes. Your #47 changed only point 1.

- Point 1: with shared-memory-ring 554881e the oversized RX batch and req_prod = 9999 no longer end listen. Only an unknown TX response status still ends `listen`: `TX.Response.read` raises `Failure "Invalid TX.Response.status 2"` ([tX.ml#L114](https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/tX.ml#L114)) from `Lwt_ring.Front.poll` in `listen` ([netif.ml#L882-L884](https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L882-L884)), whose `Lwt.catch` only handles `Netback_shutdown`.
- Point 2: when the grant copy fails, the backend replies ERROR for that fragment, then fails. This stops `Lwt_list.iter_s` in `assemble_packet`, leaving the second fragment unanswered. `rx_poll` catches and logs it. 
- Point 3: neither. Status 2 is not a missing variant: `int_to_status` only knows DROPPED, ERROR, OKAY and NULL, so it returns None and `read` calls failwith. `check_reply` explicitly matches DROPPED, NULL and ERROR and calls failwith ([netif.ml#L238-L245](https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L238-L245)), and the frontend write re-raises it from `Lwt.on_failure`, which sends it to `Lwt.async_exception_hook`. Still happens with #47.

We won't send a PR. We can run these reproducers against your PR as we did for mirage/shared-memory-ring#47. Log of today's run against #47: PROOF_URL.

Written with AI assistance (code reading and harness re-run, Claude Opus 5.5; text, Claude Fable 5.1; review, the council critic).
