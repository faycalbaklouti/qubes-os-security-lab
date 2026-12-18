# mirage/shared-memory-ring#46, first head `7b0bbbc2`: end-to-end proof

A hostile peer that writes an impossible ring index can crash a Mirage unikernel on `main`. With this head, the unikernel rejects the bad index, keeps running, and keeps serving its other clients.

On bare-metal Qubes OS, a malicious client qube and a malicious NetVM each wrote an impossible index into a shared ring of `qubes-mirage-firewall`. On `main` the firewall ran out of memory and died, which also cut off an innocent client. On this head the firewall logged an error for the bad ring, and the innocent client stayed online.

[mirage/shared-memory-ring#46](https://github.com/mirage/shared-memory-ring/pull/46) was closed without merging on 16 December 2026, in favour of the maintainer's [mirage/shared-memory-ring#47](https://github.com/mirage/shared-memory-ring/pull/47), which was merged the same day and closed [#45](https://github.com/mirage/shared-memory-ring/issues/45). Later records: the [revised #46 branch](../mirage__shared-memory-ring__46-v3/README.md) and a [retest of the same cases with #47](../mirage__shared-memory-ring__47-retest/README.md).

## Results

### Backend: `Ring.Rpc.Back.ack_requests`

Logs: `raw/out/back-base/run.txt` and `raw/out/back-head/run.txt`.

Before the attack, the innocent client passes ping (2/2), DNS, UDP echo and HTTP on both builds. Then the hostile client sends 3 valid TX requests (`req_prod=3, rsp_prod=3`) and writes `req_prod=1`. That is below `req_cons=3`, so the unsigned distance is `(1 - 3) land 0xffff_ffff = 4294967294`, far above the 256 ring slots.

| | `main` | this head |
|---|---|---|
| Firewall | runs out of memory and disappears | rejects the ring, stays alive |
| Innocent client | offline | still online |

On `main`, `ack_requests` loops without bound until Solo5 aborts: `Fatal error: allocation failure during minor GC`, `Solo5: solo5_abort() called`. The firewall qube disappears from `xl list`. The innocent client goes offline: ping reports `100% packet loss`, and DNS, UDP and HTTP fail with `OSError`.

On this head, `ack_requests` raises `Failure("Ring.Rpc.Back.ack_requests: Netif.Backend.TX: impossible req_prod 1 (req_cons 3, 256 slots)")`, and `mirage-net-xen` logs `[Backend-RX] Failed to read the ring`. The firewall stays alive at 0.0s CPU. The innocent client stays online: ping 2/2 (0% loss), DNS, UDP echo and HTTP pass.

### Frontend: `Ring.Rpc.Front.ack_responses`

Logs: `raw/out/front-base/run.txt` and `raw/out/front-head/run.txt`.

The hostile netback in the NetVM maps the firewall's `rx-ring-ref` through `/dev/xen/gntdev` and writes `rsp_prod=0xfffffff0` (4294967280) while `rsp_cons=7`.

On `main`, the firewall crashes: `Fatal error: allocation failure during minor GC`, `Solo5: solo5_abort() called`. On this head, `ack_responses` raises `Failure("Ring.Rpc.Front.ack_responses: Netif.RX.0: impossible rsp_prod 4294967280 (rsp_cons 7, 256 slots)")` and the unikernel stays alive.

## What was tested

- Library base (`main`): `8278e6ea61c49438831ec1a18793eb9fc3d81c67`.
- Library PR head: `7b0bbbc2c1129284c507af2135be08cf0d712c35`.

`mirage/qubes-mirage-firewall` at `1c582c8` was built reproducibly with the project's `Dockerfile` image (`opam-monorepo`). Both builds pin `shared-memory-ring` and `shared-memory-ring-lwt` to the commit under test. The sha256 of each `.xen`:

- base (`8278e6ea`): `a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350`
- PR (`7b0bbbc2`): `358b95dbaa6b45a7de86404e774274e011f1d522f1d2d3326a04c522396e22c4`

The PR's OCaml OUnit2 unit tests also pass (`dune runtest`, 3/3).

## Environment

Bare-metal Qubes OS 4.3.2 with `qubes-core-dom0-4.3.53-1.fc41`, `xen-hypervisor-4.19.6-7.fc41` and dom0 kernel `6.18.64-1.qubes.fc41.x86_64`. KSM was off (`ksm/run=0`).

Throwaway qubes, removed afterwards. Log name suffixes:

- `-sgood`: the innocent Fedora 44 client.
- `-sbad`: the hostile Fedora 44 client, booted with `module_blacklist=xen_netfront`. It runs `raw/smr46_peer.c` over `/dev/xen/gntalloc`, `/dev/xen/evtchn` and XenStore.
- `-sfw`: `qubes-mirage-firewall` as a PVH StandaloneVM with 64 MB RAM, the NetVM for both clients.
- `-snet`: a Fedora 44 NetVM serving DNS, UDP and HTTP. It runs `raw/sniff_pcap.py` and the hostile netback `raw/smr46_inject_front.c` over `/dev/xen/gntdev`.

## Not covered

Block rings (`blkfront`/`blkback`) use the same `Ring.Rpc` functor, but they weren't fault-injected separately. 2^32 real packets were not sent to test 32-bit index wraparound live. The unit tests cover that arithmetic.

<!-- models: mirage/shared-memory-ring#45 -->
## Models used for each step of mirage/shared-memory-ring#45

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json) |
| verification | Claude Fable 5.2 and Gemini 4 Carbon (earlier review records); in-process 2^32 wrap test by Claude Opus 5.5 (comment of 15 Dec) |
| review | earlier: Claude Opus 5.5; council (this lane): plan, cut and reader critiques by GPT 6.3 Astra (openai/gpt-6.3-astra), rounds recorded in council_record |
| text | Claude Fable 5.1 (prose_writer.py, clean context, writer gate: Fable 5.2 constrained) wrote the draft; Claude Opus 5.5 (this lane) wrote the fact sheet and made the edits after the writer and after the cut, recorded in RESPONSES.md |
| kind judgement | [bug:mid] kept: denial of service only (firewall crash), not sec under the Qubes threat model; agreed by the REPLY-MIRAGE-RING-45 judge (Claude Opus 5.5) and the round-1 critic GPT 6.3 Astra |
<!-- /models: mirage/shared-memory-ring#45 -->

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
