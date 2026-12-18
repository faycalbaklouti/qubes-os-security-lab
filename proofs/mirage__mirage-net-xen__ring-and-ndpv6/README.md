# mirage-net-xen ring handling and mirage-tcpip Ndpv6 parsing: harness record

Test harnesses compiled the real upstream source and reproduced both issues. Nothing here ran inside a unikernel or on Xen.

- [mirage/mirage-net-xen#128](https://github.com/mirage/mirage-net-xen/issues/128): peer-written ring values can make the backend queue more RX requests than the ring has slots, and some invalid values end `Netif.listen` (or reach `Lwt.async_exception_hook`) instead of being dropped.
- [mirage/mirage-tcpip#545](https://github.com/mirage/mirage-tcpip/issues/545): `Ndpv6.handle` raises `Invalid_argument` on six malformed IPv6/ICMPv6 packets instead of dropping them.

Both issues are open on 18 December 2026. The patches in this folder are offered for discussion only.

## mirage-net-xen results

The netif harness mocks Xen (grant tables, event channels, xenstore) and writes the ring as a peer would in shared memory. Raw output: [`netif-harness.log`](netif-harness.log).

| Test | Stock 2.1.9 (run A) | With the patches here (run C) |
|---|---|---|
| T1 | 512 requests on 256 slots | 256, second batch refused |
| T2 | exception hook | logged |
| T3 | `listen` fails | logged, keeps running |
| T4 | busy loop | logged, keeps running |
| T5 | not reached | `rsp_prod=2` |
| T6 | not reached | `rsp_prod=4` |

Run A was stopped during T4, so it has no T5 or T6 result. Run B, stock mirage-net-xen with shared-memory-ring#46, reached all six tests: T1 to T3 as in run A, `listen` fails at T4 instead of looping, and T5 and T6 end one response short.

1. T1, written by the client VM: the frontend moves the rx `req_prod` forward again before any response. In runs A and B, the backend takes 512 requests on a 256-slot ring. With the patches it takes 256 and refuses the second batch.
2. T2, written by the backend (sys-net): TX response `NETIF_RSP_DROPPED`. In runs A and B, a `Failure` reaches `Lwt.async_exception_hook`. With the patches it is logged.
3. T3, written by the backend: TX response status 2. In runs A and B, `listen` fails with `Invalid TX.Response.status 2`. With the patches it is logged and `listen` keeps running.
4. T4, written by the client VM: rx `req_prod = 9999`. Stock, the backend spins in a busy loop (shared-memory-ring#45), and the run was killed after about 5 minutes at 100% CPU. With #46, `listen` fails with `impossible req_prod 9999`. With the patches it is logged and `listen` keeps running.
5. T5, written by the client VM: a two-fragment TX request whose first fragment has a bad grant. With #46 the ring ends at `req_prod=2 rsp_prod=1`. With the patches it ends at `rsp_prod=2`.
6. T6, written by the client VM: a valid two-fragment TX request after T5. With #46 it is delivered, but with `rsp_prod=3` for `req_prod=4`. With the patches, `rsp_prod=4`.

T6 runs on the same ring right after T5, so its missing response is the one T5 left behind: the TX ring stays one response short for the rest of the connection. It is not a separate bug in handling valid traffic.

Run A was stopped by hand: T4 spins in `ack_requests` on stock shared-memory-ring, which is the loop already reported as mirage/shared-memory-ring#45. That is why run A has no T4-T6 lines and ends with `EXIT_CODE=143`.

The T1 harness stops after two batches (512 queued entries). It does not run the backend out of memory.

### Later rerun with shared-memory-ring#47

mirage/shared-memory-ring#46 was closed in favour of the maintainer's mirage/shared-memory-ring#47, which was merged on 16 December 2026. The harness was run again on stock mirage-net-xen 2.1.9 with shared-memory-ring main, which includes #47. The results are on [mirage__mirage-net-xen__128-ring47-rerun](../mirage__mirage-net-xen__128-ring47-rerun/README.md).

## mirage-tcpip results

`ndpv6-harness/test_ndpv6.ml` builds each packet, fixes the ICMPv6 checksum where there is one, and calls `Ndpv6.handle` (what `Ipv6.input` calls) with a fresh context. Run A is unmodified `main`, run B adds `mirage-tcpip-ndpv6-fix.patch`. Raw output: [`ndpv6-harness.log`](ndpv6-harness.log).

On unmodified `main`, each malformed packet raises:

1. T1, IPv6 with next header 0 (hop-by-hop) and an empty payload: `Invalid_argument("invalid bounds in Cstruct.get_uint8 ... off=0 len=1")`.
2. T2, a hop-by-hop header whose length field runs past the packet: `Invalid_argument("invalid bounds in Cstruct.get_uint8 ... off=0 len=1")`.
3. T3, destination options with a PadN option cut at the end: `Invalid_argument("invalid bounds in Cstruct.get_uint8 ... off=1 len=1")`.
4. T4, a router advertisement with an NDP option of length 0: `Invalid_argument("invalid bounds in Cstruct.get_uint8 ... off=0 len=1")`.
5. T5, a neighbor solicitation with an NDP option length past the end: `Invalid_argument("Cstruct.split ... start=0 off=256")`.
6. T6, a 4-byte ICMPv6 echo request / 8-byte router advertisement: `Invalid_argument("invalid bounds in Cstruct.BE.get_uint16 ... off=4 len=2")`.

T7, a valid echo request to the link-local address, is the control: it is handled and a reply is queued. With the patch, all six malformed packets are dropped and T7 still gets a reply.

## Versions

- mirage-net-xen: `03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c` (v2.1.9, main).
- shared-memory-ring: `8278e6ea61c49438831ec1a18793eb9fc3d81c67` (v3.2.1, main), plus run B with PR #46 head `7b0bbbc2c1129284c507af2135be08cf0d712c35`.
- mirage-tcpip: `6147c0c80cfb5c16ac033e04bd2b8b7843a48cec` (main).
- Toolchain: OCaml 4.14.1, dune 3.14.0.

## Files

- `netif-harness.log`: runs A (stock), B (with shared-memory-ring PR #46) and C (with the patches), then `dune runtest shared-memory-ring`.
- `test_netif.ml`: the netif harness (T1-T6).
- `netif-harness-setup.py`: builds the dune workspace, with the upstream checkouts plus the mocked `mirage-xen` layer.
- `netif-run.sh`: the commands behind `netif-harness.log`.
- `shared-memory-ring-pr46.diff`: PR #46 as fetched from GitHub for run B.
- `shared-memory-ring-fix.patch`, `mirage-net-xen-fix.patch`: the patches used in run C, offered for discussion only.
- `ndpv6-harness.log`, `ndpv6-harness/`, `ndpv6-run.sh`: the Ndpv6 reproducer, with the test, stubs for `randomconv`/`mirage-crypto-rng`/`macaddr-cstruct`, the dune file and the commands.
- `mirage-tcpip-ndpv6-fix.patch`: the bounds checks used in run B, offered for discussion only.

`$WORK` and `$SRC` in the scripts stand for the scratch directory and the directory holding the upstream checkouts listed above.

A sub-claim about unbounded ARP entries in arp 4.0.0 (used by qubes-miragevpn) was checked and refuted: unsolicited ARP replies are dropped. It is not part of these reports.

<!-- models: mirage/mirage-net-xen#128 -->
## Models used for each step of mirage/mirage-net-xen#128

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon |
| verification | Gemini 4 Neon and Claude Opus 5.5 (harness) |
| review | earlier: unknown (attribution.json); council (this lane): plan, cut and reader critiques by GPT 6.3 Astra (openai/gpt-6.3-astra), rounds recorded in council_record |
| text | Claude Fable 5.1 (prose_writer.py, clean context, writer gate: Fable 5.2 constrained) wrote the draft; Claude Opus 5.5 (this lane) wrote the fact sheet and made the edits after the writer and after the cut, recorded in RESPONSES.md |
| kind judgement | [bug:mid] kept from the original filing (judge unknown in attribution.json); confirmed as bug by the round-1 critic GPT 6.3 Astra (harness-only reliability bug, no security claim) |
<!-- /models: mirage/mirage-net-xen#128 -->

<!-- models: mirage/mirage-tcpip#545 -->
## Models used for each step of mirage/mirage-tcpip#545

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (EXP-U8) |
| verification | Gemini 4 Neon and Claude Opus 5.5 (EXP-U8-ver, dune harness) |
| review | earlier: unknown (RESUBMIT-ATTRIB/attribution.json records no pre-posting review); this rework: GPT 6.3 Astra (council plan round 1, prose rounds 2 and 3), Gemini 4 Neon via ai-gateway (council issue round 4: cuts and reader) |
| text | earlier text: Claude Opus 5.5 (EXP-U8-sub); this body: Claude Fable 5.1 (draft via prose_writer.py), Claude Opus 5.5 (facts, sentence edits, responses), GPT 6.3 Astra and Gemini 4 Neon (council cuts, taken as applied) |
| kind judgement | unknown for the original [bug:low] tag (no record in RESUBMIT-ATTRIB or SEC-KIND-XFAM/final); this lane (Claude Opus 5.5) kept it unchanged |
<!-- /models: mirage/mirage-tcpip#545 -->

Models used: harness runs by Gemini 4 Neon and Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
