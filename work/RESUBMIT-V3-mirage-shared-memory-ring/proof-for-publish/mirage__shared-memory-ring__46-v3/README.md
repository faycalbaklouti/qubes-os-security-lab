# mirage/shared-memory-ring#46: end-to-end proof for the revised branch

A qube that writes an impossible index into a shared ring can crash the Mirage firewall of other qubes. On `main` the firewall runs out of memory. With the revised branch, the unikernel rejects that ring with `Failure`, keeps running and keeps serving its other clients.

| | Commit |
|---|---|
| Library base (`main`) | `8278e6ea61c49438831ec1a18793eb9fc3d81c67` |
| Branch head | `d3dfeaf00ffaa65daa27a633a674c002a3a4c79c` (tree `4bff1561946893a26355b72c462ebe8cc461e6b9`) |

Every run on this page used that branch head, or its `lib/ring.ml`.

## Firewall builds

`mirage/qubes-mirage-firewall` at `1c582c8`, built with the project's builder image (`opam-monorepo`), with `shared-memory-ring` and `shared-memory-ring-lwt` pinned to the commit under test.

| Build | `.xen` sha256 |
|---|---|
| base (`8278e6ea`), the build published earlier for this PR | `a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350` |
| branch head (`d3dfeaf`) | `0ae29f1cd73f65225ca90a11bd124139615e555ac5d6af44eb24ad5152b4b832` |

`raw/build/build-new.log` shows the pin to `d3dfeaf` and that the vendored `lib/ring.ml` is the branch's file (`DUNIVERSE_RING_MATCHES_BRANCH`). Each `run.txt` prints the sha256 of the kernel it booted.

## Live runs

Bare-metal Qubes OS 4.3.2, `qubes-core-dom0-4.3.53-1.fc41`, `xen-hypervisor-4.19.6-7.fc41`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, 16 Dec 2026, KSM off (`raw/live/out/versions.txt`, with the host's boot_id). Four throwaway qubes were used and removed afterwards:

| Qube | Role |
|---|---|
| work | innocent Fedora 44 client |
| untrusted | hostile Fedora 44 client; its peer program writes the firewall's TX ring |
| firewall | `qubes-mirage-firewall`, 64 MB, net qube of both clients |
| net | Fedora 44 net qube; a second peer program in it writes the firewall's RX ring |

The logs and `raw/live/run_smr46.sh` use per-run names for these four qubes.

Backend (`Ring.Rpc.Back.ack_requests`): the hostile client sends 3 valid requests, then writes `req_prod=1`, behind `req_cons=3`.

| | `main` | branch head |
|---|---|---|
| Firewall | `Fatal error: allocation failure during minor GC`, domain gone | `Failure("Ring.Rpc: Netif.Backend.TX: impossible producer index 1 (consumer 3, 256 slots)")`, same domain ID (4140) before and after |
| Innocent client after the attack | ping, DNS, UDP and HTTP fail | ping 2/2, DNS, UDP and HTTP pass |

Frontend (`Ring.Rpc.Front.ack_responses`): the hostile net qube writes `rsp_prod=0xfffffff0` while `rsp_cons=7`.

| `main` | branch head |
|---|---|
| `Fatal error: allocation failure during minor GC`, domain state `--psc-` (crashed) | `Failure("Ring.Rpc: Netif.RX.0: impossible producer index 4294967280 (consumer 7, 256 slots)")`, domain state `-b----`, still running |

Logs: `raw/live/out/{back,front}-{base,new}/run.txt` and `fw-console.txt`.

## 2^32 wraparound, in one process

`raw/wrap/wraptest.ml` (the program from the comment on #45) pushes just over 2^32 requests and responses through `Ring.Rpc.Front` and `Ring.Rpc.Back` sharing one page, without Xen. On `main` the backend keeps calling its callback past the 200 queued requests at the wrap (`FAIL in round 21474837`, exit 1). With the branch's `lib/ring.ml`, all 4294977400 requests and responses arrive once and in order (exit 0). Outputs: `raw/wrap/wraptest-main.txt`, `raw/wrap/wraptest-new.txt` (built by `raw/wrap/build-new.sh`). This run doesn't check event notifications across the wrap.

## Unit tests

`dune runtest` exits 0 at each of the three commits. The two new cases fail with 2 errors on `main` and with the fix reverted, and all 3 cases pass on the branch head. Log: `raw/unit/three-arms.txt`.

## Not covered

Block rings (`blkfront`/`blkback`) use the same `Ring.Rpc` code but weren't fault-injected. The index mask on 32-bit OCaml (where `int` has 31 bits) wasn't compiled or run.

Written with AI assistance: an AI model rewrote the patch and tests, ran the builds, the unit and wraparound tests and the live runs, and wrote this page. The results above are quoted from the logs in this folder.
