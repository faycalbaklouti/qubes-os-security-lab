# End-to-end proof: mirage/shared-memory-ring#46

A hostile peer that writes an impossible ring index can crash a Mirage unikernel on `main`. With this PR, the unikernel rejects the bad index, keeps running, and keeps serving its other clients.

We tested this on bare-metal Qubes OS with `qubes-mirage-firewall`. A malicious client qube and a malicious NetVM each wrote an impossible index into a shared ring. On `main` the firewall ran out of memory and died, which also cut off an innocent client. On the PR head the firewall logged an error for the bad ring, and the innocent client stayed online.

## What was tested

| | Commit |
|---|---|
| Library base (`main`) | `8278e6ea61c49438831ec1a18793eb9fc3d81c67` |
| Library PR head | `7b0bbbc2c1129284c507af2135be08cf0d712c35` |

We built `mirage/qubes-mirage-firewall` at `1c582c8` reproducibly with the project's `Dockerfile` image (`opam-monorepo`). Both builds pin `shared-memory-ring` and `shared-memory-ring-lwt` to the commit under test.

| Build | `.xen` sha256 |
|---|---|
| base (`8278e6ea`) | `a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350` |
| PR (`7b0bbbc2`) | `358b95dbaa6b45a7de86404e774274e011f1d522f1d2d3326a04c522396e22c4` |

The PR's OCaml OUnit2 unit tests also pass (`dune runtest`, 3/3).

## Environment

Bare-metal Qubes OS 4.3.2 with `qubes-core-dom0-4.3.53-1.fc41`, `xen-hypervisor-4.19.6-7.fc41` and dom0 kernel `6.18.64-1.qubes.fc41.x86_64`. KSM was off (`ksm/run=0`).

We used throwaway qubes and removed them afterwards:

| Qube | Role |
|---|---|
| `e2e-l6-sgood` | Innocent Fedora 44 client |
| `e2e-l6-sbad` | Hostile Fedora 44 client, booted with `module_blacklist=xen_netfront`, runs `raw/smr46_peer.c` over `/dev/xen/gntalloc`, `/dev/xen/evtchn` and XenStore |
| `e2e-l6-sfw` | `qubes-mirage-firewall` PVH StandaloneVM, 64 MB RAM, NetVM for both clients |
| `e2e-l6-snet` | Fedora 44 NetVM serving DNS, UDP and HTTP; runs `raw/sniff_pcap.py` and the hostile netback `raw/smr46_inject_front.c` over `/dev/xen/gntdev` |

## Results

### Backend: `Ring.Rpc.Back.ack_requests`

Logs: `raw/out/back-base/run.txt` and `raw/out/back-head/run.txt`.

Before the attack, `e2e-l6-sgood` passes ping (2/2), DNS, UDP echo and HTTP on both builds. Then `e2e-l6-sbad` sends 3 valid TX requests (`req_prod=3, rsp_prod=3`) and writes `req_prod=1`. That is below `req_cons=3`, so the unsigned distance is `(1 - 3) land 0xffff_ffff = 4294967294`, far above the 256 ring slots.

| | `main` | PR head |
|---|---|---|
| Firewall | `ack_requests` loops without bound until Solo5 aborts: `Fatal error: allocation failure during minor GC`, `Solo5: solo5_abort() called`. `e2e-l6-sfw` disappears from `xl list`. | `ack_requests` raises `Failure("Ring.Rpc.Back.ack_requests: Netif.Backend.TX: impossible req_prod 1 (req_cons 3, 256 slots)")`. `mirage-net-xen` logs `[Backend-RX] Failed to read the ring`. The firewall stays alive at 0.0s CPU. |
| `e2e-l6-sgood` | Offline: ping `100% packet loss`, DNS, UDP and HTTP fail with `OSError` | Still online: ping 2/2 (0% loss), DNS, UDP echo and HTTP pass |

### Frontend: `Ring.Rpc.Front.ack_responses`

Logs: `raw/out/front-base/run.txt` and `raw/out/front-head/run.txt`.

The hostile netback in `e2e-l6-snet` maps the firewall's `rx-ring-ref` through `/dev/xen/gntdev` and writes `rsp_prod=0xfffffff0` (4294967280) while `rsp_cons=7`.

| `main` | PR head |
|---|---|
| Firewall crashes: `Fatal error: allocation failure during minor GC`, `Solo5: solo5_abort() called` | `ack_responses` raises `Failure("Ring.Rpc.Front.ack_responses: Netif.RX.0: impossible rsp_prod 4294967280 (rsp_cons 7, 256 slots)")` and the unikernel stays alive |

## Not covered

Block rings (`blkfront`/`blkback`) use the same `Ring.Rpc` functor, but we didn't fault-inject them separately. We also didn't run 2^32 real packets to test 32-bit index wraparound live. The unit tests cover that arithmetic.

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
