# finding-06: the server's dependency floor allows virglrenderer 1.3.0, which lacks the 2026 DRM native-context hardening

**What breaks.** rutabaga_gfx 0.1.85 accepts any virglrenderer `>= 1.3.0` (`build.rs:16-19`), and 1.3.0 is the newest release. Its DRM native-context code misses fixes that landed on main in June 2026; target 2 hit a heap buffer overflow in 1.3.0 in under 20 seconds. A device server built against the latest release would carry those bugs.

| | |
|---|---|
| Component | packaging of qubes-virtgpu-host (rutabaga_gfx feature `virgl_renderer`), virglrenderer 1.3.0 `src/drm/` |
| Who triggers it | a guest with a DRM native context (`--capset drm`, opt-in) |
| Effect in 1.3.0 | demonstrated, two bugs: (1) heap-buffer-overflow in `amdgpu_renderer_submit_fence()` for a `ring_idx` above the context's timeline count (`amdgpu_renderer.c:1160-1168`: the bound is `AMDGPU_HW_IP_NUM`, not `timeline_count`; amdgpu only); (2) for every DRM backend, when the context is destroyed, `drm_context_unmap_shmem_blob()` unmaps `rsp_mem_offset + rsp_mem_sz` bytes, and the guest can write `rsp_mem_offset` in the shared page, so a guest can unmap memory of the host process lying after the 4 KiB shmem mapping (fixed on main by `9368c896`, whose commit message names the possible use after free). Also in 1.3.0 by reading the code, all fixed on main: shmem blob size not checked against the backend's shmem struct (`8cb58e47`), stale response buffer after a failed handler (`1b4259cc`), no bounds check right before copying to shmem (`f849f8e1`), unchecked `calloc` and unbounded size in `QUERY_INFO` (`2a173eef`, `3a57c89b`), several i915 extension checks (`32a0a469`, `5b983a6c`, `ce936216`, `81677448`) |
| Affected setup | none shipped. Relevant to whoever packages the device server |
| Kind (suggested) | packaging note for code that is fixed upstream; nothing to report upstream. The munmap bug is a memory-safety bug in the host process, but it only matters to a build against 1.3.0 |
| Evidence tier | harness (target 2, ASan+UBSan, libdrm mocked) |

## Result (build host, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, KSM on)

20-second probes on 1.3.0 (`../fuzzing/target2/`): amdgpu 7 artifacts (5 heap-buffer-overflow in `amdgpu_renderer_submit_fence`, 2 the NULL context of finding-05); i915 52 crashes, all an ASan SEGV at a wild address whose report itself crashed, so libFuzzer saved only 0-byte artifacts. A 60 s run without fork mode, with the harness writing each input to a file before running it (`FUZZ_DUMP_INPUT`), caught the input (148 B). strace shows the cause: `munmap(<shmem>, 1576944)` on a 4096-byte shmem mapping, where 1576944 = 0x180000 (written by the guest into `rsp_mem_offset`) + 0xFF0, followed by SIGSEGV when the process touches its own unmapped memory (`../evidence/t2-130-drm-munmap-three-arms.log`). 2.95 h of i915 fuzzing on the fixed main (116,528,388 executions) found no crashes or timeouts.

| Reproducer | 1.3.0 (ca50e008) | 1.3.0 + `9368c896` only | main 9dd17211 |
|---|---|---|---|
| `poc/t2-130-amdgpu-fence-heap-oob.bin` (62 B) | ASan heap-buffer-overflow, `amdgpu_renderer.c:1168` | | runs clean (fixed by `375e6cb9` "drm/amdgpu: Validate that ring ID is in range") |
| `poc/t2-130-drm-munmap-guest-length.bin` (148 B, i915) | SIGSEGV after `munmap` of 1.5 MB, exit 139 | runs clean (1 ms) | runs clean (1 ms) |

## Recommendation

Tracker-only note for the developer: build the device server against virglrenderer main after 375e6cb9 (or the next release), and raise rutabaga's floor or pin it in the Qubes package. No upstream report is needed; these bugs are fixed upstream.
