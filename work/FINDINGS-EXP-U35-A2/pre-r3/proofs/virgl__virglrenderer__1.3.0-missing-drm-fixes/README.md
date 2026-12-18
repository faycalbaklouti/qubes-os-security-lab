# virglrenderer 1.3.0 lacks two memory-safety fixes of its native context that main has

rutabaga_gfx accepts any virglrenderer from 1.3.0 on, and 1.3.0 is still the newest release. Its DRM native-context code lacks fixes that main got in June and July 2026. With 1.3.0, a guest with a DRM native context can overflow a heap buffer in the amdgpu renderer. It can also make virglrenderer unmap 1.5 MB of process memory after its 4 KiB shared-memory page. A harness showed both bugs. Main fixes both. A VirtIO-GPU device server built against 1.3.0 would inherit both bugs.

| | |
|---|---|
| Project | [virglrenderer][vr] 1.3.0 (`ca50e008`), as the [build script][floor] of rutabaga_gfx allows |
| Kind | packaging note, `[bug:low]`. Already fixed upstream, so there is nothing to report. |
| Fixes on main | [375e6cb9][fix-ring] and [9368c896][fix-munmap]. On 18 December 2026 no tag contains either one. |

## The two bugs

The amdgpu renderer of 1.3.0 checks the ring index of a fence against the number of hardware IP types, not against the number of timelines of the context. ASan reports a heap overflow in `amdgpu_renderer_submit_fence()` for a larger index. Main has the check since 375e6cb9, "drm/amdgpu: Validate that ring ID is in range".

When a context is destroyed, the common DRM code of 1.3.0 unmaps the shared-memory page with a length that it reads from that page, and the guest can write that length. The run used the i915 backend: a 4 KiB page was unmapped as 1,576,944 bytes, and the next access to the unmapped memory crashed the process with `SIGSEGV`. Main has the fix since 9368c896, "drm: Do not trust guest to select number of bytes to munmap()".

From [munmap-length.log](logs/munmap-length.log), under `strace` on 1.3.0:

```text
munmap(0x7ea080626000, 4096)    = 0
munmap(0x7ea080627000, 1576944) = 0
--- SIGSEGV {si_signo=SIGSEGV, si_code=SEGV_MAPERR, si_addr=0x7ea08066ada8} ---
```

1,576,944 is `0x180000`, the offset the guest wrote, plus `0xFF0`. The same log shows a clean run on 1.3.0 with only 9368c896 applied.

[drm-commits-since-1.3.0.log](logs/drm-commits-since-1.3.0.log) lists all 36 commits under `src/drm` that main had and 1.3.0 lacked at the audited commit `9dd17211`. Several others are fixes too, for example a size check of the shared-memory blob (`8cb58e4`) and checks in the i915 backend.

## Where it ran

The audit found both with target 2 of the [fuzzing record](../QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14/README.md), in short runs on 1.3.0. That record has the two inputs: `t2-130-amdgpu-fence-heap-oob.bin` of 62 bytes and `t2-130-drm-munmap-guest-length.bin` of 148 bytes. The verification pass ran both on fresh builds of 1.3.0 and main ([verification-run.log](logs/verification-run.log), last section). All runs are harness runs on a build host without a GPU, on 14 December 2026, with KSM on, with libdrm mocked.

From the verification pass:

```text
  v-130 :: f06-amdgpu-fence-oob                rc=1   | ==2118851==ERROR: AddressSanitizer: heap-buffer-overflow on address 0x519000000a68 at pc 0x57d24ba81784 bp 0x7fffdcccd610 sp 0x7fffdcccd608 SUMMARY: AddressSanitizer: heap-buffer-overflow amdgpu_renderer.c in amdgpu_renderer_submit_fence 
  v-130 :: f06-i915-munmap-len                 rc=139 | AddressSanitizer:DEADLYSIGNAL 
  v-main :: f06-amdgpu-fence-oob               rc=0   | Executed <work>/u35/finding-06/poc/t2-130-amdgpu-fence-heap-oob.bin in 3 ms 
  v-main :: f06-i915-munmap-len                rc=0   | Executed <work>/u35/finding-06/poc/t2-130-drm-munmap-guest-length.bin in 1 ms 
```

## What a package of the device server should do

Build against a virglrenderer commit containing both fixes, or a release once it includes them. Raising the floor in rutabaga or pinning the version in the package would keep 1.3.0 out. The same build also needs the fix for the blob size of the amdgpu renderer ([advisory 11](../../advisories/04-community-projects/11-MEDIUM-virglrenderer-amdgpu-gem-blob-size.md)), which no virglrenderer commit has yet.

## Not tested

- A real GPU. The mock stands in for libdrm and the kernel driver.
- The other commits in the list, which were read but not run.

## Files

- `logs/munmap-length.log`: the three arms for the unmap length, with `strace`.
- `logs/verification-run.log`: the verification pass. Its earlier sections belong to other findings of the same audit.
- `logs/drm-commits-since-1.3.0.log` and `drm-commits-since-1.3.0.sh`: the commit list, run again on 18 December.

The logs are unchanged apart from these replacements: host names became "lab host", working folders of the audit became `<work>`, and the names of the audit and of its verification pass became "audit" and "verifier". The [audit notes](../../docs/audits/exp-u35-2026-12-14.md) cover the other findings.

[vr]: https://gitlab.freedesktop.org/virgl/virglrenderer
[floor]: https://github.com/magma-gpu/rutabaga_gfx/blob/5b1daf876a5d5e9191f32ee4bd23215601f9d370/build.rs#L16-L19
[fix-ring]: https://gitlab.freedesktop.org/virgl/virglrenderer/-/commit/375e6cb96ae05b8a23d9fae641b3a8201bceb3dd
[fix-munmap]: https://gitlab.freedesktop.org/virgl/virglrenderer/-/commit/9368c8967456ddff17067130daf34e50233be389

Models used: finding by Claude Opus 5.5, Gemini 4 Neon and Gemini 4 Carbon, verification by Gemini 4 Carbon and Gemini 4 Neon, review by Claude Opus 5.5, commit list and this page by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
