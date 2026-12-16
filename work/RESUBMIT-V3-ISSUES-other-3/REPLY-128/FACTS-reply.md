# FACTS for the reply to palainp on mirage/mirage-net-xen#128 (his comment of 2026-12-16 12:48 UTC)

Context: palainp asked "can I summarise as the following" with three points, and said he will write the PR himself. He asked for less fluff. All code below is mirage-net-xen main 03d7ac1 (v2.1.9, current HEAD) and shared-memory-ring main 554881e (his #47, merged 2026-12-16 12:30 UTC).

Answer to his question: yes, his three summaries are right, with one update to point 1 caused by his own shared-memory-ring#47.

Point 1 (which peer values end listen, and where the exception comes from):
- Source: harness re-run today, stock mirage-net-xen 03d7ac1 + shared-memory-ring 554881e (log: PROOF_URL, run D).
- With #47, the backend takes 256 RX requests and leaves the second, unanswered batch alone (T1: consumed=256, was 512 on shared-memory-ring 3.2.1). The harness line still says FAIL only because the harness expected an exception; #47 skips instead, which is fine.
- With #47, rx req_prod = 9999 no longer ends listen (T4: listen_exn=None).
- So after #47 the only peer value we saw end listen is a TX response status the code doesn't know (point 3). TX.Response.read raises Failure "Invalid TX.Response.status 2" (https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/tX.ml#L114), called from Lwt_ring.Front.poll inside listen (https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L882-L884); listen's Lwt.catch handles only Netback_shutdown (https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L888-L892).

Point 2 (bad grant on the first of two TX fragments): his summary is right. Mechanism, read at main: on a failed grant copy the backend writes an ERROR response for that fragment and then fails (https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L530-L541); assemble_packet walks the fragments with Lwt_list.iter_s (https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L836-L840), so it stops there and the second fragment never gets a response. rx_poll catches and logs the exception (https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L870-L873). Still fails with #47 (T5: req_prod=2 rsp_prod=1).

Point 3 (status 2 ends listen, NETIF_RSP_DROPPED reaches Lwt.async_exception_hook): neither of his two guesses.
- Status 2: not a missing variant. The netif statuses are DROPPED 0xfffe, ERROR 0xffff, OKAY 0, NULL 1 (https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/tX.ml#L82-L93), so int_to_status returns None for 2 and read calls failwith (https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/tX.ml#L114).
- DROPPED: matched explicitly. check_reply calls failwith on DROPPED, NULL and ERROR (https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L238-L245), and the frontend write re-raises it from Lwt.on_failure (https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L826-L829), which puts it into Lwt.async_exception_hook. Still fails with #47 (T2: async_exceptions=1).

PR: we won't send one; he writes it. Offer: when his PR is up, we run these reproducers against it, as we did on mirage/shared-memory-ring#47 (our comment there, 2026-12-16 11:36 UTC).

Proof link (one): PROOF_URL (README + log of the run against #47; the earlier runs are on the issue's existing proof page).

Disclosure steps and models: code reading and harness re-run, Claude Opus 5.5; text, Claude Fable 5.1 via prose_writer.py if the writer gate picks it, else Claude Opus 5.5 (fill in from writer.log); critique, the council model. Ends: "Written with AI assistance (<steps and models>)."
