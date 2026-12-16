# mirage/shared-memory-ring#47: retest of the #45 and #46 cases

palainp asked us to try mirage/shared-memory-ring#47 and to reproduce the issues from #45 and #46 with it. With #47 the Mirage firewall survived both live attacks on a peer's ring index, the innocent client kept working after the client attack, and the 2^32 wraparound test passed.

| | Commit |
|---|---|
| Library base (`main`) | `8278e6ea61c49438831ec1a18793eb9fc3d81c67` |
| #47 head | `f1f4c823d15e6c34c4c5bd04f9bf0282a52384a5` (tree `f25af1c3ddca85a1b8124f22af0e458850cd116c`) |

## Unit tests

`dune runtest` at the #47 head, as CI runs it, exits 0, and all 8 cases in `lwt_test` pass. OCaml 4.14.1 and dune 3.14.0 were used, with `lwt-dllist` vendored into the checkout for the build.

| `lib/ring.ml` from | #47's `lwt_test` |
|---|---|
| #47 head | `Ran: 8 tests`, `OK`, exit 0 |
| `main` | the test binary loops until a 120 s timeout kills it |
| #46 head (`7b0bbbc2`) | `FAILED: Cases: 8 Tried: 8 Errors: 4 Failures: 2`, but `dune runtest` still exits 0 |

With the `ring.ml` of #46, failing cases still give exit 0. The reason is that `lwt_test` calls `run_test_tt`, which doesn't set the exit code. Log: `raw/unit/unit-arms.txt` (script `raw/unit/unit-arms.sh`).

## 2^32 wraparound, in one process

`raw/wrap/wraptest.ml`, the program from the comment on #45, was built against `lib/ring.ml` from #47. It pushed 4294977400 requests and responses through `Ring.Rpc.Front` and `Ring.Rpc.Back` sharing one page, without Xen. All of them arrived once and in order (`OK`, exit 0). Output: `raw/wrap/wraptest-pr47.txt`.

## Firewall builds

`mirage/qubes-mirage-firewall` at `1c582c8` was built with the project's builder image, with `shared-memory-ring` and `shared-memory-ring-lwt` pinned to the #47 head. `raw/build/build-47.log` shows the pin and `DUNIVERSE_RING_MATCHES_PR47`, which means the vendored `lib/ring.ml` is the file from #47.

| Build | `.xen` sha256 |
|---|---|
| base (`8278e6ea`), the same image as in the #46 proof | `a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350` |
| #47 head (`f1f4c823`) | `5646800699192f70136735c7d1dd083f3a423bd13f1dc8bacce7f205b59f128d` |

## Live runs

The runs used bare-metal Qubes OS 4.3.2 with `qubes-core-dom0-4.3.53-1.fc41`, `xen-hypervisor-4.19.6-7.fc41` and dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, on 16 Dec 2026 with KSM off. `raw/live/out/versions.txt` records these and the host's boot_id. The harness and the peer programs are the ones from the #46 proof. The only additions are a CPU-time sample of the firewall 10 seconds apart after each attack, and a client check after the net qube attack. Four throwaway qubes were used and removed afterwards:

| Qube | Role |
|---|---|
| work | innocent Fedora 44 client |
| untrusted | hostile Fedora 44 client; its peer program writes the firewall's TX ring |
| firewall | `qubes-mirage-firewall`, 64 MB, net qube of both clients |
| net | Fedora 44 net qube; a second peer program in it writes the firewall's RX ring |

The logs and `raw/live/run_smr47.sh` use per-run names for these four qubes.

**Client attack (`Ring.Rpc.Back.ack_requests`).** The hostile client sends 3 valid requests, then writes `req_prod=1`, behind `req_cons=3`.

| | `main` | #47 |
|---|---|---|
| Firewall | `Fatal error: allocation failure during minor GC`; the domain disappears | same domain ID (4265) before and after; CPU time `0.1` s, then `0.1` s 10 s later |
| Firewall console about the bad index | the fatal error above | nothing (no warning or error line besides the usual ARP notices) |
| Innocent client after the attack | ping, DNS, UDP and HTTP fail | ping 2/2, DNS, UDP and HTTP pass |

**Net qube attack (`Ring.Rpc.Front.ack_responses`).** The hostile net qube overwrites the shared `rsp_prod`, which was 6, with `0xfffffff0`.

| | `main` | #47 |
|---|---|---|
| Firewall | `Fatal error: allocation failure during minor GC`; domain state `--psc-` (crashed), then gone | domain state `-b----`, still running; CPU time `0.1` s, then `0.1` s 10 s later |
| Firewall console about the bad index | the fatal error above | nothing |

After the net qube attack on #47, the innocent client's traffic timed out. That check says nothing about #47. Before it writes `rsp_prod`, the peer program unbinds `xen-netback` in the net qube from the interface of the firewall (`raw/live/smr46_inject_front.c`), so the firewall has no working uplink after that step with any library.

For comparison, the #46 proof is linked from #46. With #46, the same two attacks raised `Failure(...)` naming the ring and the impossible index, and the firewall kept running.

Logs: `raw/live/out/{back,front}-{base,pr47}/run.txt` and `fw-console.txt`.

## Not covered

Block rings (`blkfront`/`blkback`) use the same `Ring.Rpc` code but weren't fault-injected. 32-bit OCaml wasn't compiled or run.

Written with AI assistance: an AI model built and ran the unit, wraparound and live tests and wrote this page. The results above are quoted from the logs in this folder.

<!-- models: mirage/shared-memory-ring#46 -->
## Models used for each step of mirage/shared-memory-ring#46

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | palainp (human maintainer) asked for the retest on #47; the bug of #45/#46 itself: unknown (RESUBMIT-ATTRIB/attribution.json: found in the 9-12 Dec expansion passes, no session record ties it to a model) |
| verification | Claude Opus 5.5, this lane (session 2026-12-16T08-35-43 on aws2, every assistant message claude-opus-5-5): dune runtest on #47 head f1f4c823 and two comparison arms, the in-process 2^32 wrap run on #47's ring.ml, the firewall build pinned to #47, and the live bare-metal Qubes OS 4.3.2 runs (main vs #47, boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da, KSM off) |
| code | none submitted (the item posts a comment only); test harness reused from the #46 proof (written by Claude Opus 5.5 in this lane and lane L6-e2e-mirage), small additions (CPU-time sample, client check) by Claude Opus 5.5 in this session |
| review | GPT 6.3 Astra (openai/gpt-6.3-astra): cut-only and reader reply round 1 of RESUBMIT-V3-mirage-shared-memory-ring-close-46 (clean) |
| text | Claude Opus 5.5 (prose_writer.py, clean context) wrote the sentence from FACTS-close-46.md; GPT 6.3 Astra cut it; Claude Opus 5.5 (this lane) replaced the writer's REPLY_47_URL placeholder with a plain reference before the round and added the disclosure sentence |
| kind judgement | n/a for a comment; the thread carries [bug:mid] (denial of service only, not sec), unchanged |
<!-- /models: mirage/shared-memory-ring#46 -->

<!-- models: mirage/shared-memory-ring#47 -->
## Models used for each step of mirage/shared-memory-ring#47

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | palainp (human maintainer) asked for this retest on #47. The model that found the bug of #45 and #46 is unknown: no record ties that finding to a model. |
| verification | Claude Opus 5.5 (every step of the retest, from the lane transcript): dune runtest on #47 head f1f4c823 and two comparison arms (main and #46 head 7b0bbbc2), the 2^32 wraparound run on #47's ring.ml, the firewall build pinned to #47, and the live runs on bare-metal Qubes OS 4.3.2 (main vs #47, KSM off) |
| code | none submitted (this is a comment). The test programs were reused from the #46 proof (written by Claude Opus 5.5), with small additions (CPU-time sample, client check) by Claude Opus 5.5 |
| review | GPT 6.3 Astra: cut-only and reader round on the first reply text (clean), GPT 6.3 Astra: plan round on the fix of the held reply (2 blocking points, both fixed), GPT 6.3 Astra: reply round on the fixed text |
| text | Claude Opus 5.5 wrote the reply from a fact sheet in a clean context; GPT 6.3 Astra cut it for length; Claude Opus 5.5 wrote the fact sheet, the disclosure sentence, the edits after each cut and the proof README |
| kind judgement | n/a for a comment; the thread keeps [bug:mid] (denial of service only, no security impact shown), unchanged |
<!-- /models: mirage/shared-memory-ring#47 -->
