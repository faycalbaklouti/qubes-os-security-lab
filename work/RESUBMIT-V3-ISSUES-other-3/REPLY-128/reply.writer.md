Yes, with one update to point 1 since your #47 landed.

- Point 1: with shared-memory-ring 554881e the oversized RX batch and req_prod = 9999 no longer end listen. The only peer value that still does is a TX response status the code doesn't know: `TX.Response.read` raises `Failure "Invalid TX.Response.status 2"` from inside `Lwt_ring.Front.poll`, and listen's `Lwt.catch` only handles `Netback_shutdown`.
- Point 2: right. On the failed grant copy the backend writes an ERROR response for that fragment and then fails, so the `Lwt_list.iter_s` in `assemble_packet` stops there and the second fragment never gets a response. `rx_poll` catches and logs it. Still happens with #47.
- Point 3: neither, I think. Status 2 is not a missing variant: `int_to_status` only knows DROPPED, ERROR, OKAY and NULL, so it returns None and `read` calls failwith. DROPPED is matched explicitly: `check_reply` calls failwith on DROPPED, NULL and ERROR, and the frontend write re-raises it from `Lwt.on_failure`, which is what puts it into `Lwt.async_exception_hook`. Still happens with #47.

We won't send a PR. When yours is up, we can run these reproducers against it as we did on mirage/shared-memory-ring#47. Log of today's run against #47: PROOF_URL.

Written with AI assistance (code reading and harness re-run, Claude Opus 5.5; text, Claude Opus 5.5).
