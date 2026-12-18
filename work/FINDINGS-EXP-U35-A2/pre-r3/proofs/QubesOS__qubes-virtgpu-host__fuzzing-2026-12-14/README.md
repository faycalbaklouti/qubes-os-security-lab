# Fuzzing the VirtIO-GPU device server and virglrenderer's DRM native context, 14 December 2026

Two fuzz targets ran 11 campaigns, 27.7 core-hours and 172,389,526 executions in all. Every artifact was replayed and classified by cause. Seven causes belong to findings of this audit: the three rutabaga_gfx commands, and in virglrenderer finding 5, the two bugs of finding 6 and the blob-size finding. One more is a NULL dereference that an open upstream merge request already fixes. The server's own crash classes were already covered by an [earlier hardening patch](../../patches/verified/expansion/e4-qubes-extra/qubes-virtgpu-host.patch) in this tracker. The rest were limits of the harness.

All campaigns ran on a build host without a GPU, Xen or KVM, on 14 December 2026, with KSM on and at most 8 cores at once. No guest ran, and target 2 mocks libdrm. [build-env.txt](logs/build-env.txt) lists the toolchains and the audited commits.

## The two targets

**Target 1** ([`target1/fuzz_device.rs`](target1/fuzz_device.rs)) feeds lists of virtqueue requests to the control queue of a fake guest in 1 MiB of memory. It calls the server's real `handle_event()`, so decoding, dispatch, the `Renderer` and rutabaga_gfx 0.1.85 run unchanged. It was built with cargo-fuzz and ASan, with the debug assertions and overflow checks of Rust, and with the dependency versions in the `Cargo.lock` of the server (`target1/build.sh`). It uses the server's default capset, cross-domain only. With `FUZZ_WL=1` a fake Wayland compositor answers every message with a memfd and a pipe, so the cross-domain worker runs too.

| Build of target 1 | Server | rutabaga_gfx 0.1.85 |
|---|---|---|
| stock | qubes-virtgpu-host `b81683f9b12d` | unchanged |
| hard | with the earlier hardening patch and the prototype fix of finding 1 ([diff](builds/stageB-server-e4-plus-lifetime.diff)) | with the fixes for the endless loop and the empty ring ([diff](builds/stageB-hard-rutabaga-2-fixes.diff)) |
| hard2 | as hard | with all three rutabaga fixes ([diff](builds/stageB-hard2-rutabaga-3-fixes.diff)) |

**Target 2** ([`target2/fuzz_drm.c`](target2/fuzz_drm.c)) runs virglrenderer's real DRM native-context code, built as a static library with ASan and UBSan. It sets virglrenderer up the way rutabaga does for the DRM capset. An input is a list of operations: commands on two contexts, blob creation including the shared-memory blob, guest writes into a mapped blob, unmap, fences and context teardown. A stateful mock of the 40 libdrm and libdrm_amdgpu functions that virglrenderer imports stands in for the GPU. It checks request sizes the way the kernel's copy-in and copy-out would. `FUZZ_DRM_DRIVER` selects amdgpu or i915. The trees were 1.3.0 at `ca50e008`, main at `9dd17211`, and main with the first version of the finding 5 fix ([diff](builds/stageC-virglrenderer-main-2-guards.diff)).

## Campaigns

From [campaigns.json](triage/campaigns.json):

| Campaign | Target and build | Core-hours | Executions | Artifacts |
|---|---|---:|---:|---:|
| A1 | 1, stock | 0.4 | 352,247 | 1,640 |
| A2 | 1, stock, fake compositor | 0.4 | 319,389 | 1,080 |
| B1 | 1, hard, fake compositor | 0.59 | 1,323,844 | 30 |
| B2 | 1, hard | 7.04 | 17,357,100 | 0 |
| B3 | 1, hard2, fake compositor | 13.34 | 30,038,726 | 1 |
| C0, four probes | 2, main and 1.3.0, amdgpu and i915 | 0.04 | 12,726 | 12 |
| C1 | 2, main with the finding 5 guards, amdgpu | 2.94 | 6,457,106 | 21 |
| C2 | 2, main with the finding 5 guards, i915 | 2.95 | 116,528,388 | 0 |

Execution counts sum libFuzzer's last reported count across fork-mode jobs. The first C0 probe ran one seed and recorded no count.

## What every artifact was

| Campaign | Artifacts | Causes |
|---|---|---|
| A1 | 1,610 crashes, 30 timeouts | 1,277 ASan out-of-memory reports from guest counts (`protocol.rs` lines 829, 876 and 903), 325 `todo!("GUEST_HANDLE")` at `renderer.rs:342`, 8 `unwrap()` at `renderer.rs:434`. All 30 timeouts are the endless loop of the rutabaga commands. |
| A2 | 1,026 crashes, 54 timeouts | the same three server classes (769, 225 and 2), and 30 panics on the empty ring. The timeouts: 37 the endless loop, 7 the hang after a second `INIT`, 6 a `sendmsg` to the fake compositor whose buffer was full, 4 only slow. |
| B1 | 30 timeouts | 19 the hang after a second `INIT`, 11 slow. On hard2 all 30 complete. |
| B2 | none | |
| B3 | 1 crash of 0 bytes | the harness, not the target: a fork job reused the process ID of an earlier job, and binding the fake compositor's socket failed. The empty input runs clean on its own. |
| C0 | 12 artifacts | On main: finding 5 (the first seed) and the NULL context that open merge request [!1651][mr1651] fixes. On 1.3.0 with amdgpu: 5 heap overflows of finding 6 and 2 of the NULL context. On 1.3.0 with i915, the crash also crashed ASan's report, so the artifact is empty. A 60-second run that wrote each input to a file first caught that input: the unmap length of finding 6. |
| C1 | 21 crashes | 15 the blob-size finding, 6 a `SIGBUS` of the mock (below). |
| C2 | none | |

The server classes of A1 and A2 all run clean on the hard build, whose server has the earlier hardening patch ([replay-stock-vs-fixed.log](logs/replay-stock-vs-fixed.log)). [final-campaign-replays.log](logs/final-campaign-replays.log) replays the artifacts of the long campaigns: the one of B3, and the 21 of C1 on three builds. The C1 artifacts crash on main with the finding 5 guards. With the mock's memfds made 512 MiB, 6 of them run clean. With finding 5, !1651 and the first version of the blob-size fix as well, all 21 run clean. [mock-sigbus-triage.log](logs/mock-sigbus-triage.log) explains one of the six.

## Reproducers

Each file in `reproducers/` is a hex dump. `xxd -r <name>.bin.hex > <name>.bin` restores it, and [SHA256SUMS](reproducers/SHA256SUMS) has the digests of the original files.

| Input | What it shows |
|---|---|
| `t1-create-blob-64g-alloc.bin` | a 64 GiB allocation from a guest count, covered by the earlier hardening patch |
| `t1-guest-handle-todo.bin` | the `todo!` for guest-handle blobs, covered by that patch |
| `t1-unmap-unwrap-none.bin` | the `unwrap()` at `renderer.rs:434`, on which the stock server stalls, covered by that patch |
| `t1-rutabaga-cmdsize0-hang.bin` | the endless loop |
| `t1-rutabaga-empty-ring.bin` | the empty ring, in rutabaga's worker thread |
| `t1-rutabaga-reinit-hang.bin` | the hang after a second `INIT` |
| `t2-main-amdgpu-null-shmem.bin` | finding 5 |
| `t2-main-amdgpu-null-actx.bin` | the NULL context that !1651 fixes |
| `t2-main-amdgpu-blob-size-unmap.bin` | the blob-size finding |
| `t2-130-amdgpu-fence-heap-oob.bin` | finding 6, the heap overflow in 1.3.0 |
| `t2-130-drm-munmap-guest-length.bin` | finding 6, the unmap length in 1.3.0 |

[replay-stock-vs-fixed.log](logs/replay-stock-vs-fixed.log) replays each input on the unmodified build and on the fixed one. Run a target 1 input with `fuzz_device <input> -runs=1`, and a target 2 input the same way with `FUZZ_DRM_DRIVER=amdgpu` or `i915` set. The empty ring needs `FUZZ_WL=1` and `-runs=3` ([empty-ring-replay.log](logs/empty-ring-replay.log)). The replay log lists a first, 311-byte input for the empty ring as superseded: on the stock server it stops at the `todo!` first. The file here is the 806-byte input that the empty-ring log uses.

Four inputs, the three rutabaga ones and `t1-unmap-unwrap-none.bin`, contain the text `exp-u35`. The seeds set it as a GPU context's debug name. They are published unchanged so that they match their digests.

## Limits

- No GPU. Target 2's mock stands in for libdrm and the kernel driver.
- The mock backs every amdgpu buffer with one 64 KiB memfd, although it accepts buffers up to 256 MiB. A guest write past 64 KiB into a larger mapped blob then raises `SIGBUS` in the harness. That caused the 6 C1 artifacts. The 512 MiB variant of the replays changes only the two `ftruncate()` sizes in `fuzz_drm.c`:

  ```sh
  sed -e 's/ftruncate(g_dev_memfd, 1 << 20)/ftruncate(g_dev_memfd, 512LL << 20)/' \
      -e 's/ftruncate(g_dmabuf_memfd, 65536)/ftruncate(g_dmabuf_memfd, 512LL << 20)/' fuzz_drm.c
  ```

- Target 1 ran only with the default cross-domain capset. The DRM capset needs a render node, which the host lacks. Target 2 covers that code.
- The fake compositor gives every message the same reply rather than modelling a real compositor.
- Rust code ran with ASan and overflow checks. UBSan doesn't apply to Rust.

## Files

- `target1/`: the source of target 1, its dictionary, its seed generator, the build and run scripts with the `env.sh` they read, and three triage scripts. One of them, `decode.py`, prints an input as the requests it encodes.
- `target2/`: the target 2 source and its run script. The commands that built the target 2 binaries weren't kept.
- `builds/`: the diffs of the hardened builds.
- `triage/`: the campaign list and the grouped artifacts of A1, A2 and B1.
- `logs/`: the replays and the build environment.
- `reproducers/`: the inputs above.

The files are unchanged apart from these replacements: host names became "lab host", working folders of the audit became `<work>`, the toolchain folder became `<cargo>`, and the audit's name became "audit". The scripts still expect those folders, so set the paths in `env.sh`, `build.sh`, `run.sh` and `run_drm.sh` before you run them. The [audit notes](../../docs/audits/exp-u35-2026-12-14.md) cover the findings.

[mr1651]: https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1651

Models used: target 1 by Claude Fable 5.2 with changes by Claude Opus 5.5, campaigns A and B and their triage by Claude Fable 5.2 and Claude Opus 5.5, target 2 by Claude Opus 5.5, Gemini 4 Carbon and Gemini 4 Neon, campaign C and its triage by Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5, spot checks of the triage by Gemini 4 Carbon and Gemini 4 Neon, review by Claude Opus 5.5, this page by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
