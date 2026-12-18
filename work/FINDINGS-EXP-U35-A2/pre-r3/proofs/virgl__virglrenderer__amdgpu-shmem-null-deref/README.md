# virglrenderer amdgpu: a GEM blob created before the shared-memory blob crashes the renderer

A guest with an amdgpu native context can crash the process that runs virglrenderer. It creates a GEM buffer blob before the context's shared-memory blob (`blob_id` 0). `update_heap_info_in_shmem()` then writes through the still-NULL shared-memory pointer, at address 0x40. This was shown on unmodified 1.3.0 and main, with a prototype fix and with the fix reverted, in a harness with libdrm mocked.

| | |
|---|---|
| Project | [virglrenderer][vr], 1.3.0 (`ca50e008`) and main (`9dd17211` at the audit, `b8fcefb9` on 18 December 2026) |
| Kind | bug, `[bug:low]`. Denial of service only: the write goes to the unmapped first page. |
| Code | [`update_heap_info_in_shmem()`][heap-info], called from `amdgpu_renderer_get_blob()` |
| Fix state | Not sent, and not fixed on main on 18 December ([log](logs/upstream-state-2026-12-18.log)). A prototype fix is in `prototype-fix/`. |

## Who is affected

Only a VMM that offers the amdgpu native context, with virglrenderer built with the amdgpu renderer, on a host with an AMD GPU. The crash ends the process that runs virglrenderer: in QEMU the whole VM, in the planned qubes-virtgpu-host the guest's own device server. No Qubes OS release ships the amdgpu native context. This stays in the tracker because it is a denial of service that nobody reported.

## Results

| Tree | First run of the audit | Verification pass |
|---|---|---|
| 1.3.0 | UBSan: member access within null pointer of type `struct amdvgpu_shmem`, then an ASan SEGV at 0x40 | the UBSan report, where the run stops |
| main | the same | the same |
| main with the prototype fix | the input runs clean | the input and a standalone program run clean |
| main with the fix reverted | the crash again | the crash again |

From [verification-run.log](logs/verification-run.log):

```text
  v-main :: f05-standalone-null-shmem          rc=1   | ../src/drm/amdgpu/amdgpu_renderer.c:360:37: runtime error: member access within null pointer of type 'struct amdvgpu_shmem' SUMMARY: UndefinedBehaviorSanitizer: undefined-behavior ../src/drm/amdgpu/amdgpu_renderer.c:360:37  
  v-main-f05 :: f05-standalone-null-shmem      rc=0   | RESULT f05-null-shmem: create_blob=0 (no crash) 
```

The audit ran the 120-byte fuzzer input [`t2-main-amdgpu-null-shmem.bin`](../QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14/reproducers/t2-main-amdgpu-null-shmem.bin.hex) ([first-run.log](logs/first-run.log)). The verification pass ran the same input and its own standalone program, `poc/verify_virgl.c`, which drives the library the way a VMM does. [fix-reverted.log](logs/fix-reverted.log) is the reverted arm of the audit's earlier version of the fix, which had a second guard for the duplicate below.

Every run was a harness run, on a build host without a GPU, on 14 December 2026, with KSM on. The library was built with ASan and UBSan. A mock of libdrm and libdrm_amdgpu stands in for the GPU, at the level of the kernel's ioctl interface. It is `target2/fuzz_drm.c` of the [fuzzing record](../QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14/README.md), and `poc/verify_virgl.c` includes it.

## The duplicate that was dropped

The fuzzer found another NULL dereference: `amdgpu_ccmd_cs_submit()` with an unknown context ID passes a NULL context on. It is the same kind of crash, at address 0x30 (`t2-main-amdgpu-null-actx.bin` in [fix-reverted.log](logs/fix-reverted.log)). Open merge request [!1651](https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1651) of the project already fixes it, so the audit dropped it. On 18 December !1651 was still open ([log](logs/upstream-state-2026-12-18.log)).

## The prototype fix

[`prototype-fix/0001-drm-amdgpu-don-t-touch-shmem-before-the-guest-create.patch`](prototype-fix/0001-drm-amdgpu-don-t-touch-shmem-before-the-guest-create.patch) adds three lines: `update_heap_info_in_shmem()` returns early while there is no shared-memory blob. This is a tested prototype, not a proposed patch.

## How to run it again

Restore the input with `xxd -r t2-main-amdgpu-null-shmem.bin.hex > t2-main-amdgpu-null-shmem.bin` and run it with target 2 of the fuzzing record, built against 1.3.0 or main:

```sh
ASAN_OPTIONS=detect_leaks=0 FUZZ_DRM_DRIVER=amdgpu ./fuzz_drm_main t2-main-amdgpu-null-shmem.bin -runs=1
```

The exact commands that built the trees and `poc/verify_virgl.c` weren't kept. `harness/run-harness.sh` in the [blob-size folder](../virgl__virglrenderer__amdgpu-gem-blob-size/harness/run-harness.sh) builds a harness of the same kind in the project's CI image.

## The other runs in these logs

`first-run.log` and `verification-run.log` also hold the first runs of the blob-size finding of the same audit ([advisory 11](../../advisories/04-community-projects/11-MEDIUM-virglrenderer-amdgpu-gem-blob-size.md)). Those runs used an earlier prototype of that fix, which isn't published. The reviewed fix and its tests are in its own [proof folder](../virgl__virglrenderer__amdgpu-gem-blob-size/README.md). `verification-run.log` ends with the two runs of [finding 6](../virgl__virglrenderer__1.3.0-missing-drm-fixes/README.md).

## Not tested

- A real AMD GPU and real libdrm_amdgpu. The mock supplies the device, and the NULL pointer comes from virglrenderer itself.
- A VMM. Which process dies depends on how the VMM runs virglrenderer.

## Files

- `logs/first-run.log`: the audit's first runs.
- `logs/verification-run.log`: the verification pass.
- `logs/fix-reverted.log`: the reverted runs, including other findings from this audit.
- `logs/upstream-state-2026-12-18.log` and `code-state-check.sh`: main and !1651 on 18 December.
- `poc/verify_virgl.c`: the standalone program of the verification pass.
- `poc/poc_blob_size_unmap.c`: the audit's first program for the blob-size finding.
- `prototype-fix/`: the prototype fix.

[vr]: https://gitlab.freedesktop.org/virgl/virglrenderer
[heap-info]: https://gitlab.freedesktop.org/virgl/virglrenderer/-/blob/b8fcefb946ad26f0c74e2b2b5ff27f2a0925b4de/src/drm/amdgpu/amdgpu_renderer.c#L355-L367

The logs are unchanged apart from these replacements: host names became "lab host", working folders of the audit became `<work>`, and the names of the audit and of its verification pass became "audit" and "verifier". The [audit notes](../../docs/audits/exp-u35-2026-12-14.md) cover the other findings.

Models used: finding by Claude Opus 5.5, Gemini 4 Neon and Gemini 4 Carbon, first version of the fix by Claude Opus 5.5, prototype fix by Gemini 4 Carbon, verification by Gemini 4 Carbon and Gemini 4 Neon, review by Claude Opus 5.5, this page by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
