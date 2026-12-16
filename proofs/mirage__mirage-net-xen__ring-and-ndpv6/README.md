# mirage-net-xen ring handling and mirage-tcpip Ndpv6 parsing: harness record

Two separate upstream issues share this folder:

- mirage/mirage-net-xen: peer-written ring values can make the backend queue more RX requests than the ring has slots, and some invalid values end `Netif.listen` (or reach `Lwt.async_exception_hook`) instead of being dropped.
- mirage/mirage-tcpip: `Ndpv6.handle` raises `Invalid_argument` on six malformed IPv6/ICMPv6 packets instead of dropping them.

Evidence tier: test harnesses that compile the real upstream source. Nothing here was run inside a unikernel or on Xen.
The Xen layer (grant tables, event channels, xenstore) is mocked for the netif harness, so ring contents are written by the test exactly as a peer would write them in shared memory.

## Versions

| Component | Commit |
|---|---|
| mirage-net-xen | `03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c` (v2.1.9, main) |
| shared-memory-ring | `8278e6ea61c49438831ec1a18793eb9fc3d81c67` (v3.2.1, main), plus run B with PR #46 head `7b0bbbc2c1129284c507af2135be08cf0d712c35` |
| mirage-tcpip | `6147c0c80cfb5c16ac033e04bd2b8b7843a48cec` (main) |
| Toolchain | OCaml 4.14.1, dune 3.14.0 |

## mirage-net-xen results (`netif-harness.log`)

| Check | Who writes it | Stock 2.1.9 | With shared-memory-ring#46 | With the patches here |
|---|---|---|---|---|
| T1 frontend moves rx `req_prod` forward again before any response | client VM | 512 requests taken on a 256-slot ring | same | 256, second batch refused |
| T2 TX response `NETIF_RSP_DROPPED` | backend (sys-net) | `Failure` reaches `Lwt.async_exception_hook` | same | logged |
| T3 TX response status 2 | backend | `listen` fails: `Invalid TX.Response.status 2` | same | logged, `listen` keeps running |
| T4 rx `req_prod = 9999` | client VM | busy loop (shared-memory-ring#45); run killed after about 5 minutes at 100% CPU | `listen` fails: `impossible req_prod 9999` | logged, `listen` keeps running |
| T5 two-fragment TX request, first fragment has a bad grant | client VM | `req_prod=2 rsp_prod=1` | same | `rsp_prod=2` |
| T6 valid two-fragment TX request after T5 | client VM | delivered, but `rsp_prod=3` for `req_prod=4` | same | `rsp_prod=4` |

T6 runs on the same ring right after T5, so its missing response is the one T5 left behind: the TX ring stays one response short for the rest of the connection. It is not a separate bug in handling valid traffic.

Run A was stopped by hand: T4 spins in `ack_requests` on stock shared-memory-ring, which is the loop already reported as mirage/shared-memory-ring#45. That is why run A has no T4-T6 lines and ends with `EXIT_CODE=143`.

The T1 harness stops after two batches (512 queued entries). It does not run the backend out of memory.

## mirage-tcpip results (`ndpv6-harness.log`)

`ndpv6-harness/test_ndpv6.ml` builds each packet, fixes the ICMPv6 checksum where there is one, and calls `Ndpv6.handle` (what `Ipv6.input` calls) with a fresh context. Run A is unmodified `main`, run B adds `mirage-tcpip-ndpv6-fix.patch`.

| Packet | Unmodified main |
|---|---|
| T1 IPv6, next header 0 (hop-by-hop), empty payload | `Invalid_argument("invalid bounds in Cstruct.get_uint8 ... off=0 len=1")` |
| T2 hop-by-hop header whose length field runs past the packet | `Invalid_argument("invalid bounds in Cstruct.get_uint8 ... off=0 len=1")` |
| T3 destination options with a PadN option cut at the end | `Invalid_argument("invalid bounds in Cstruct.get_uint8 ... off=1 len=1")` |
| T4 router advertisement with an NDP option of length 0 | `Invalid_argument("invalid bounds in Cstruct.get_uint8 ... off=0 len=1")` |
| T5 neighbor solicitation with an NDP option length past the end | `Invalid_argument("Cstruct.split ... start=0 off=256")` |
| T6 4-byte ICMPv6 echo request / 8-byte router advertisement | `Invalid_argument("invalid bounds in Cstruct.BE.get_uint16 ... off=4 len=2")` |
| T7 valid echo request to the link-local address (control) | handled, reply queued |

With the patch all six are dropped and T7 still gets a reply.

## Files

| File | What it is |
|---|---|
| `netif-harness.log` | Runs A (stock), B (with shared-memory-ring PR #46) and C (with the patches), then `dune runtest shared-memory-ring` |
| `test_netif.ml` | The netif harness (T1-T6) |
| `netif-harness-setup.py` | Builds the dune workspace: upstream checkouts plus the mocked `mirage-xen` layer |
| `netif-run.sh` | The commands behind `netif-harness.log` |
| `shared-memory-ring-pr46.diff` | PR #46 as fetched from GitHub for run B |
| `shared-memory-ring-fix.patch`, `mirage-net-xen-fix.patch` | Patches used in run C, offered for discussion only |
| `ndpv6-harness.log`, `ndpv6-harness/`, `ndpv6-run.sh` | The Ndpv6 reproducer: test, stubs for `randomconv`/`mirage-crypto-rng`/`macaddr-cstruct`, dune file, commands |
| `mirage-tcpip-ndpv6-fix.patch` | Bounds checks used in run B, offered for discussion only |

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
