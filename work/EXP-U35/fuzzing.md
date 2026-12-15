# EXP-U35 fuzzing: the device server's command loop and virglrenderer's DRM native context

All campaigns ran on the build host (qubes-lab-aws2, 16 shared vCPU, no GPU, no KVM; boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; KSM on). At most 8 cores were used at once. The tier is harness: no guest, no Xen and no GPU are involved; target 2 replaces libdrm with a mock.

## Target 1: the server's control-queue command loop (`target1/fuzz_device.rs`)

One input is a list of virtqueue requests (`u16 out_len, u16 in_len, bytes`). The harness puts them as descriptor chains on the control queue of a fake guest in a static 1 MiB guest memory and calls the server's real `VhostUserBackend::handle_event()`. Decoding (`protocol.rs`), dispatch and reply encoding (`device.rs`), the `Renderer` (`renderer.rs`) and rutabaga_gfx 0.1.85 run unchanged; nothing in the server is stubbed. A fresh thread per input gives a fresh `Renderer`. Options:

- `FUZZ_CAPSET=xd`: cross-domain only, the server's default capset. The `drm` capset was not used in target 1, because the server then opens a GPU render node at start (lib.rs:105-115) and the host has none; target 2 covers that path.
- `FUZZ_WL=1`: a fake Wayland compositor on `$XDG_RUNTIME_DIR/wayland-0` that answers each message with a memfd and a pipe, so the cross-domain worker, `SEND`/`RECEIVE`, pipes and the item table run.

Build: `cargo fuzz build` (cargo-fuzz 0.13.2, nightly Rust) with ASan, debug assertions and integer-overflow checks (the cargo-fuzz defaults), the dependency versions of the server's own Cargo.lock (`target1/build.sh`). Dictionary: 101 entries (command types, capset ids, cross-domain commands; `target1/virtgpu.dict`). Seeds: 6 hand-written command sequences (capsets, init-query, init-wayland, backing, fences, drm-ctx; `target1/mkseeds.py`). Run: fork mode, `-timeout=5 -rss_limit_mb=1024 -max_len=4096` (`target1/run.sh`).

| Build | Server | rutabaga_gfx 0.1.85 |
|---|---|---|
| stock | b81683f unchanged | unchanged |
| hard | b81683f + ledger e4 patch + finding-01 fix (`stageB-server-e4-plus-lifetime.diff`) | + fixes 02 and 03 (`stageB-hard-rutabaga-2-fixes.diff`) |
| hard2 | as hard | + fixes 02, 03 and 04 (`stageB-hard2-rutabaga-3-fixes.diff`) |

## Target 2: virglrenderer's DRM native context (`target2/fuzz_drm.c`)

The real virglrenderer C code (`virglrenderer.c`, `drm_renderer.c`, `drm_context.c`, `drm_fence.c`, the amdgpu and i915 backends, plus msm, asahi and panfrost compiled in), built static with ASan, UBSan and libFuzzer coverage (`-Db_sanitize=address,undefined`, debugoptimized). It is initialised the way rutabaga does it with `--capset drm` (`VIRGL_RENDERER_NO_VIRGL | VIRGL_RENDERER_DRM | VIRGL_RENDERER_ASYNC_FENCE_CB`). One input is a list of operations: `SUBMIT_CMD` on one of two contexts, `CREATE_BLOB` (including the shmem blob 0), writes into a mapped blob as a guest would write into shared memory, unmap, attach/detach, export, fences, unref, context re-creation and capset queries. `FUZZ_DRM_DRIVER` selects amdgpu or i915.

There is no GPU on the host, so libdrm and libdrm_amdgpu (the 40 functions virglrenderer imports) are replaced by a stateful mock at the ioctl boundary. It keeps the real structure layouts where virglrenderer depends on them (`amdgpu_context->id` at +0x30, as in the real library) and checks request sizes the way the kernel's copy-in and copy-out would. What the real kernel driver does with a command is not covered.

Target 2 calls virglrenderer's C API directly, not through rutabaga's `virgl_renderer.rs`. That wrapper only forwards guest data (dword count of the command buffer, blob arguments, iovecs, context ids) and was read instead (files-read.md); the server-side paths that lead to it are covered by target 1 up to the capset switch.

| Build | virglrenderer |
|---|---|
| 1.3.0 | ca50e008 (latest release, accepted by rutabaga's build.rs) |
| main | 9dd17211 (14 Dec 2026) |
| main-fix | 9dd17211 + finding-05 guards (90df7dd, `stageC-virglrenderer-main-2-guards.diff`) |

## Campaigns

| Campaign | Target | Build | Cores | Wall | Core-h | Executions | Edges (cov) | Features | Corpus | Artifacts |
|---|---|---|---|---|---|---|---|---|---|---|
| A1-stock-xd | 1 | server b81683f + rutabaga 0.1.85, stock; capset cross-domain | 4 | 6 min | 0.4 | 352247 | 2418 | 6228 | 496 | 1610 crash, 30 timeout |
| A2-stock-xd-wl | 1 | stock; cross-domain + fake Wayland peer | 4 | 6 min | 0.4 | 319389 | 2933 | 7067 | 531 | 1026 crash, 54 timeout |
| B1-hard-xd-wl | 1 | e4 + finding-01 fix, rutabaga + fixes 02,03; Wayland peer | 4 | 8 min | 0.59 | 1323844 | 3510 | 8312 | 665 | 0 crash, 30 timeout |
| B2-hard-xd | 1 | e4 + finding-01 fix, rutabaga + fixes 02,03; cross-domain | 2 | 211 min | 7.04 | 17357100 | 3104 | 9829 | 1100 | 0 crash, 0 timeout |
| B3-hard2-xd-wl | 1 | e4 + finding-01 fix, rutabaga + fixes 02-04; Wayland peer | 4 | 200 min | 13.34 | 30038726 | 3727 | 11026 | 1121 | 1 crash, 0 timeout |
| C0-main-amdgpu-probe | 2 | virglrenderer main 9dd17211, amdgpu, first seed | 1 | 0 min | 0.0 | n/a | None | None | 1 | 1 crash, 0 timeout |
| C0-main-amdgpu-stock | 2 | virglrenderer main 9dd17211, amdgpu, stock probe | 1 | 1 min | 0.02 | 10 | 2717 | 1523 | 2 | 3 crash, 0 timeout |
| C0-130-amdgpu | 2 | virglrenderer 1.3.0, amdgpu probe | 1 | 0 min | 0.01 | 10731 | 3600 | 4534 | 184 | 7 crash, 0 timeout |
| C0-130-i915 | 2 | virglrenderer 1.3.0, i915 probe | 1 | 0 min | 0.01 | 1985 | 2688 | 4979 | 262 | 1 crash, 0 timeout |
| C1-mainfix-amdgpu | 2 | virglrenderer main + finding-05 guards, amdgpu | 1 | 176 min | 2.94 | 6457106 | 4322 | 10253 | 560 | 21 crash, 0 timeout |
| C2-mainfix-i915 | 2 | virglrenderer main + finding-05 guards, i915 | 1 | 176 min | 2.95 | 116528388 | 3319 | 10773 | 812 | 0 crash, 0 timeout |

Total: 27.7 core-hours, 172,389,526 executions

Executions are libFuzzer's `#` count at the last status line (for fork mode, the sum over jobs). "Edges" is libFuzzer's `cov` (8-bit counters hit), "Features" its `ft`. Core-hours = wall time x parallel jobs.

## Triage of every artifact

| Campaign | Artifacts | Result |
|---|---|---|
| A1 stock, cross-domain | 1,610 crash, 30 timeout | every artifact replayed and bucketed (`A1-buckets.txt`, `A1-hangs.txt`): 1,277 ASan out-of-memory at protocol.rs:903 (1,054), :876 (201), :829 (22), the 64 GiB and 32 GiB allocations from guest counts; 325 `todo!("GUEST_HANDLE")` (renderer.rs:342); 8 `unwrap()` on `None` (renderer.rs:434). All three are covered by ledger e4 (replayed clean on the hard build). The 30 timeouts: the rutabaga `cmd_size` 0 loop (finding-02) at context.rs:643/646/734 |
| A2 stock, cross-domain + Wayland | 1,026 crash, 54 timeout | 769 out-of-memory (574/176/19 at the same lines), 225 GUEST_HANDLE, 2 unwrap: e4. 30 the empty-ring index panic in rutabaga's worker thread (finding-03, common.rs:158). The 54 timeouts (`A2-hangs.txt`): 37 the `cmd_size` 0 loop (context.rs:642/643/646/734, finding-02), 7 the drop hang at context.rs:806 (finding-04, understood later in B1), 6 block in `sendmsg` to the fake compositor (common.rs:102) whose receive buffer was full, a stall of the guest's own worker that a compositor which keeps reading does not cause (same class as the blocking pipe write in covered-clean.md), and 4 were only slow (0.1 s when replayed alone) |
| B1 hard, + Wayland (09:59-10:08) | 30 timeout, 0 crash | 19 hang every time in `Drop` at context.rs:806/812 after a second `INIT`: finding-04. 11 were slow, not hung (each replays below 5 s on an idle core) |
| B2 hard, cross-domain | 0 | |
| B3 hard2, + Wayland | 1 crash (0 bytes) | fork job 31 died on its first input, the empty input every libFuzzer job runs first. Not a target bug: the harness binds `/tmp/exp-u35-fuzz-<pid>/wayland-0`, and a socket left by an earlier job with the same PID makes `bind` fail and the harness's `unwrap()` panic at fuzz_device.rs:105. Shown by pre-creating the socket (same "deadly signal" on the empty input); the empty input otherwise ran clean 60 times, 4 at a time. The corpus (726 inputs) replays clean in one process |
| C0 main, amdgpu (probes) | 4 crash | the first seed (GEM blob before shmem: finding-05) and the fuzzer within 7 executions (`actx == NULL` in `amdgpu_ccmd_cs_submit`, dropped as duplicate of open upstream MR `!1651`) |
| C0 1.3.0, amdgpu (20 s) | 7 crash | 5 heap-buffer-overflow in `amdgpu_renderer_submit_fence` (finding-06, fixed on main by 375e6cb9); 2 the `actx` NULL duplicate of MR `!1651` |
| C0 1.3.0, i915 (20 s) | 52 crashes, 1 artifact of 0 bytes | the crash also crashed ASan's report, so the input was lost. A 60 s run without fork mode, with the harness writing each input to a file first, caught it: 1.3.0 unmaps `rsp_mem_offset + rsp_mem_sz` bytes, with `rsp_mem_offset` written by the guest, and then touches its own unmapped memory (finding-06, fixed on main by 9368c896; three arms in `../evidence/t2-130-drm-munmap-three-arms.log`) |
| C1 main-fix, amdgpu | 21 crash, 0 timeout | all 21 replayed (`../evidence/final-long-campaign-replays.log`): **15** are **finding-07** (`amdgpu_renderer_get_blob()` missing `blob_size` validation -> host `munmap` over-unmap / mapping size confusion) and **6** are mock-memfd `SIGBUS` past the stock 64 KiB `g_dmabuf_memfd` (`../evidence/t2-c1-sigbus-mock-artifact.log`); **21 of 21** execute cleanly in 3-4 ms on `main` + finding-05 + MR `!1651` + finding-07 with 512 MiB sparse mock memfds |
| C2 main-fix, i915 | 0 |  |

Minimised reproducers are in `reproducers/`; each was replayed on the stock and the fixed build (`../evidence/replay-stock-vs-fixed.log`, `../evidence/third-arm-revert.log`).

## Do ledger e4's patches cover the crashes?

| Crash class | Covered by e4? |
|---|---|
| out-of-memory from guest counts (protocol.rs:829/876/903), `todo!` GUEST_HANDLE, `unwrap` at renderer.rs:434 | yes: every stage-A artifact of these classes replays clean on the e4 tree |
| rutabaga `cmd_size` 0 loop, empty ring, second `INIT` (findings 02-04) | no: they are in rutabaga_gfx, which e4 does not change |
| virglrenderer amdgpu NULL shmem (finding-05) and missing `blob_size` validation / host `munmap` over-unmap (finding-07) | no: virglrenderer, unfixed on main (`9dd17211`) |
| virglrenderer 1.3.0 heap overflow and munmap length (finding-06) | no, but fixed on virglrenderer main |

## Limits

- No GPU: target 2's mock stands in for libdrm and the kernel driver, which are the deepest part of this surface.
- The mock exports every amdgpu BO as a copy of one 64 KiB memfd although it accepts BOs up to 256 MiB, so a guest write past 64 KiB into a mapped larger blob raises SIGBUS in the harness. C1 hit this (`../evidence/t2-c1-sigbus-mock-artifact.log`). Making both mock memfds 512 MiB (sparse) removes it: `sed -e 's/ftruncate(g_dev_memfd, 1 << 20)/ftruncate(g_dev_memfd, 512LL << 20)/' -e 's/ftruncate(g_dmabuf_memfd, 65536)/ftruncate(g_dmabuf_memfd, 512LL << 20)/'`. The harness in `target2/` is the one that ran; the C artifacts were replayed on the 512 MiB variant.
- Target 1 ran only with the default cross-domain capset; the `drm` capset in the server needs a render node.
- The fake Wayland peer answers every message the same way; a real compositor's replies (keymaps, dmabufs, the clipboard) were not modelled.
- The Rust code ran with ASan and overflow checks; UBSan does not apply to Rust.
