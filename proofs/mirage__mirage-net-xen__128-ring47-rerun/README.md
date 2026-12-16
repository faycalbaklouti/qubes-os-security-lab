# mirage-net-xen ring harness against shared-memory-ring main (#47)

The mirage-net-xen ring harness was run again on stock mirage-net-xen 2.1.9 (`03d7ac1`) with shared-memory-ring main (`554881e`, which includes mirage/shared-memory-ring#47). The harness file and its setup are unchanged and are on [the earlier proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/mirage__mirage-net-xen__ring-and-ndpv6/README.md). The harness mocks grant tables, event channels and xenstore. It didn't run on Xen.

| Test | shared-memory-ring 3.2.1 (earlier page) | shared-memory-ring main (this run) |
|---|---|---|
| T1, second unanswered RX batch | consumed=512 | consumed=256 (the harness still prints FAIL because it expected an exception; #47 skips the batch instead) |
| T2, `NETIF_RSP_DROPPED` from the backend | async_exceptions=1 | async_exceptions=1 |
| T3, TX status 2 from the backend | listen ends | listen ends |
| T4, rx `req_prod = 9999` | spins (with #46: listen ends) | listen keeps running |
| T5, bad grant on the first of two TX fragments | rsp_prod=1 of 2 (with #46) | rsp_prod=1 of 2 |

Command, run in the build directory that `netif-harness-setup.py` creates: `dune exec harness/test_f01.exe`. Full output: [netif-harness-ring47.log](netif-harness-ring47.log).

```
[FAIL] T1_ring_rsp_prod_overflow: nr_ents=256 consumed=256 rejected_second_unresponded_batch=false
[FAIL] T2_uplink_dropped_no_async_crash: async_exceptions=1 (Failure("Netif: backend dropped our frame"))
[FAIL] T3_uplink_unknown_status_listen_alive: listen_exn=Failure("Invalid TX.Response.status 2")
[PASS] T4_client_corrupt_rx_ring_listen_alive: listen_exn=None
[FAIL] T5_multifrag_bad_gref_tx_rsp_sync: req_prod=2 rsp_prod=1 delivered=0
```

The last test, T6, sends a valid two-fragment frame next. It shows rsp_prod=3 of 4 only because the response T5 left out is still missing.

Written with AI assistance: an AI model ran the harness and wrote this page, and nobody re-ran it by hand.

<!-- models: mirage/mirage-net-xen#128 -->
## Models used for each step of mirage/mirage-net-xen#128

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (original #128 finding, RESUBMIT-ATTRIB/attribution.json) |
| verification | Claude Opus 5.5 (this lane): read mirage-net-xen main 03d7ac1 and shared-memory-ring main 554881e, and re-ran the harness against shared-memory-ring main (#47); earlier runs: Gemini 4 Neon and Claude Opus 5.5 |
| review | council round 1 and round 2 (cut and reader, both clean): GPT 6.3 Astra (openai/gpt-6.3-astra) |
| text | Claude Fable 5.1 (prose_writer.py, clean context; writer.log model=claude-fable-5-1); Claude Opus 5.5 added three code permalinks, corrected the disclosure and, for round 2, wrote the shared-memory-ring#47 references in full; recorded in round-1 and round-2 RESPONSES.md |
| kind judgement | not applicable (comment); the issue keeps [bug:mid] |
<!-- /models: mirage/mirage-net-xen#128 -->
