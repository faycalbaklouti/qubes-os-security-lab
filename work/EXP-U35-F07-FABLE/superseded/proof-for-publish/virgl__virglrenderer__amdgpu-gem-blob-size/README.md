# The amdgpu native context in virglrenderer accepts a blob of the wrong size for a GEM buffer

A malicious guest can use the amdgpu native context to make the host VMM process unmap the memory next to a blob mapping, or map one of its GPU buffers over that memory. The guest registers one of its GEM buffers as a blob of a different size. virglrenderer then maps the whole buffer but reports and unmaps the blob size. This folder holds the fix sent upstream and the record of how I tested it.

| | |
|---|---|
| Project | [virglrenderer](https://gitlab.freedesktop.org/virgl/virglrenderer) |
| Kind | security fix, `[sec:mid]` |
| Affected | 1.3.0 and main (8b5ac358b3cb), built with `-Ddrm-renderers=amdgpu-experimental` |
| Fix | [the patch](patch/0001-drm-amdgpu-Validate-blob-size-of-GEM-buffers.patch): 11 added lines, commit 3e917e432994, tree 798e8e38ebae66c3985c215412445c2cccc4ee20 |
| Qubes OS | not affected: no Qubes OS release ships the amdgpu native context |

## What breaks

The amdgpu renderer checks the size of the shmem blob, but not the size of a blob backed by a GEM buffer. The renderer maps a blob that isn't shareable with the size of its GEM buffer. The common code reports and unmaps the size of the blob. The two sizes can differ since 471447c8b35d ("drm/amdgpu: implement resource_map"), which is first in 1.3.0.

- A blob larger than its GEM buffer makes `virgl_renderer_resource_map()` report more memory than it mapped. Unmapping the blob can then remove whatever the VMM has mapped after the buffer, up to the blob size.
- A GEM buffer larger than its blob makes `virgl_renderer_resource_map_fixed()` map the whole buffer at the slot the VMM reserved for the blob. The mapping then covers the VMM memory after that slot.

Shareable blobs are not affected in the same way. The common code maps them through their dmabuf with the blob size, and the kernel refuses a dmabuf mapping larger than the buffer (see `dma_buf_mmap_internal()`).

The msm and asahi renderers compare the two sizes, and i915, panfrost and panthor check theirs too. The amdgpu check added in 3f8af0ac covers only the shmem blob.

## Security grounds

These follow the setting virglrenderer is built for: an untrusted guest talks to a host renderer that runs inside the VMM process.

- Attacker: the guest. It chooses the GEM buffer size with `AMDGPU_CCMD_GEM_NEW` and the blob size with `VIRTIO_GPU_CMD_RESOURCE_CREATE_BLOB`.
- Boundary: guest to the VMM process on the host. The memory that gets unmapped or overwritten belongs to the VMM.
- Precondition: the host needs an AMD GPU and a virglrenderer build with `-Ddrm-renderers=amdgpu-experimental`, which is off by default. The VMM must also map blobs through `virgl_renderer_resource_map()` or `virgl_renderer_resource_map_fixed()`.
- How common the precondition is: opt-in and uncommon. The [Arch 1.3.0 package](https://gitlab.archlinux.org/archlinux/packaging/packages/virglrenderer/-/blob/main/PKGBUILD) enables the amdgpu renderer. The [Fedora package](https://src.fedoraproject.org/rpms/virglrenderer/blob/rawhide/f/virglrenderer.spec) builds `asahi,msm` on aarch64 and no DRM renderer elsewhere. The [Debian 1.3.0-1 package](https://sources.debian.org/src/virglrenderer/1.3.0-1/debian/rules/) builds no DRM renderer. QEMU 11.0 maps blobs through these two functions when it runs with `-device virtio-gpu-gl,drm_native_context=on` and with hostmem and blobs enabled. The property is off by default. That comes from reading the QEMU source. I didn't run QEMU.
- What was shown: on unmodified 1.3.0 and main, through the calls a VMM makes. A 4 KiB GEM buffer registered as a 64 KiB blob was unmapped as 64 KiB, which removed the mapping after it. A 64 KiB GEM buffer registered as a 4 KiB blob was mapped over the memory after its 4 KiB slot. GPU access was mocked and no AMD GPU was used (see "Not tested").

## Qubes OS

No Qubes OS release ships the amdgpu native context of virglrenderer, so no Qubes OS user is affected today. qubes-virtgpu-host, the GPU device server planned for Qubes OS, maps blobs through dmabuf export and not through these calls.

## The fix

`amdgpu_renderer_get_blob()` now compares the blob size with the page-rounded size of the GEM buffer and returns `-EINVAL` when they differ. The check and its comment are the ones the msm and asahi renderers use. Unlike those renderers, amdgpu also frees the object. The lookup has already taken the object out of the blob table. The cleanup at context destruction (7251c124) frees only objects that are still in one of the tables of the context.

Like msm and asahi, the check accepts only the page-rounded size. A blob of an unaligned size will be rejected even when it equals the buffer size. Real guests don't send one: the guest kernel and the vtest transport in Mesa round the blob size up to a page.

The `Fixes:` tag of the commit points at 471447c8b35d. Before that commit, every map path used the blob size on a dmabuf, and the kernel bounds a dmabuf mapping.

## How it was tested

I built the library from the five trees below with ASan and UBSan, in the CI image of the project, with clang 19.1.7. The image is `registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a`. The runs took place on an x86-64 build host on 14 December 2026. KSM was on there. These tests measure no timing or memory use, so KSM has no effect on them.

| Tree | Commit | Source tree |
|---|---|---|
| main | 8b5ac358b3cb | 11076d3f280e |
| main with the patch | 3e917e432994, the submitted commit | 798e8e38ebae |
| the patch reverted | b936971b691e | 11076d3f280e, the same as main |
| 1.3.0 | ca50e0088638 | f37621c242bb |
| 1.3.0 with the patch | a0a179b1a163 | acf27e55c49f |

A sixth tree, the patch without its free, serves only the leak check.

`harness/verify_virgl.c` calls the library the way a VMM does. It creates a context and its shmem blob. Then it sends `AMDGPU_CCMD_GEM_NEW` for a GEM buffer of one size and creates a blob of another size. It maps and unmaps the blob, or maps it with `virgl_renderer_resource_map_fixed()` into a 128 KiB area that has a canary after the slot. `mincore()` tells whether the page after the mapping still exists. The mock in `harness/fuzz_drm.c` replaces libdrm and libdrm_amdgpu.

### Results

| GEM buffer and blob | Without the patch (main, the patch reverted, 1.3.0) | With the patch (main and 1.3.0) |
|---|---|---|
| 4 KiB buffer, 64 KiB blob: map, then unmap | mapped 4 KiB, reported 64 KiB. The 64 KiB `munmap()` also removed the shmem mapping after the buffer. On 1.3.0 the process then crashed. | rejected with `-EINVAL` |
| 64 KiB buffer, 4 KiB blob: `map_fixed` | `mmap()` of 64 KiB with `MAP_FIXED` at the 4 KiB slot. The canary after the slot was overwritten. | rejected with `-EINVAL` |
| Blob size equal to the page-rounded buffer size | mapped and unmapped, nothing else touched | unchanged |

The patch also rejects these blobs, which the unpatched trees accept:

- a 4097-byte blob on a 4 KiB buffer, whose unmap also removed the next page
- a blob size of 2^64-16 on a 4 KiB buffer
- a shareable 64 KiB blob on a 4 KiB buffer
- a 4 KiB blob on a GEM buffer of 4 GiB plus 4 KiB

The 157-byte input from the fuzzer crashes 1.3.0 and runs clean on 1.3.0 with the patch. This build of main survives the input without the patch too.

### Must keep working

These cases pass on every tree, with and without the patch:

- a 4 KiB blob on a 4 KiB buffer, mapped and unmapped
- a 256-byte buffer in a 4 KiB blob, the case where the guest kernel rounds the blob up to a page
- a 64 KiB buffer mapped with `map_fixed` into a 64 KiB slot, canary intact
- a shareable 4 KiB blob on a 4 KiB buffer
- a buffer of 4 GiB plus 4 KiB as a blob of the same size
- the shmem blob (`blob_id` 0), which every case creates first

### Leak check

The leak check runs two rejected blobs and one accepted blob per tree with LeakSanitizer on. The blobs the patch rejects leak nothing. Without the free, the same patch (21d96c62 on the same main) leaked the 40-byte object from `amdgpu_object_create()` for every rejected blob. That leak is why the patch frees the object.

### Builds and tests in the CI image

These all exit 0 on main and on main with the patch:

- the `debian/x86_64_build_amdgpu` CI job
- the `mesa check meson` CI job, where 9 tests passed and none failed
- the amdgpu renderer built with clang and `-Dwerror=true`, then `meson test` with the same 9 passes
- the amdgpu renderer alone, with vrend and the tests switched off, built with clang and `-Dwerror=true`

`clang-format-diff-19` asks for no change in the patch with the `src/drm/.clang-format` file of the repository.

### Running it yourself

This builds main and main with the patch and runs every case on both. It needs an x86-64 Linux host with Podman, git, patch and xxd. I ran these commands as written on Ubuntu 24.04 with rootless Podman 4.9. Start in this folder:

    git clone https://gitlab.freedesktop.org/virgl/virglrenderer.git vr
    mkdir -p run/src run/harness run/t-main run/t-patched
    cp harness/run-harness.sh run/
    cp harness/fuzz_drm.c harness/verify_virgl.c run/harness/
    xxd -r harness/fuzzer-input-blob-size.bin.hex run/harness/fuzzer-input-blob-size.bin
    cd run
    echo registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a > IMAGE
    uname -srm > HOSTINFO
    git -C ../vr archive 8b5ac358b3cb | tar -x -C t-main
    cp -a t-main/. t-patched/
    patch -d t-patched -p1 < ../patch/0001-drm-amdgpu-Validate-blob-size-of-GEM-buffers.patch
    for t in main patched; do tar --owner=0 --group=0 -C t-$t -cf src/$t.tar . && echo "$t tree" > src/$t.commit; done
    podman run --rm --cap-add SYS_PTRACE -v "$PWD:/w" \
      -e TREES="main patched" -e CASE_TREES="main patched" -e LSAN_TREES="main patched" \
      "$(cat IMAGE)" bash /w/run-harness.sh

The script prints one result line per case. On main, the `oversize-unmap` case ends with rc=3 and the `undersize-map-fixed` case with rc=4. With the patch, both cases print `create_blob=-22`. The full output of each case goes to `run/logs/harness/`.

`harness/run-all.sh` is the driver I used for all six trees and for the CI jobs. It expects one tar file and one commit note per tree in `src/`.

## Not tested

- No AMD GPU and no VMM. A mock (`harness/fuzz_drm.c`) replaces libdrm and libdrm_amdgpu and supplies the device file descriptor and the mapping offset. Every mapped and unmapped length comes from virglrenderer itself.
- Real guest drivers. From reading their source, the Mesa amdgpu virtio driver passes the same size to `GEM_NEW` and to the blob. The guest kernel, or the vtest transport in Mesa, rounds the blob size up to a page.
- A host page size larger than the guest page size. The check rounds to the host page size, as on msm and asahi.

## Files

- `patch/`: the commit as `git format-patch` output.
- `harness/run-all.sh`: the driver, which runs on the build host.
- `harness/run-harness.sh` and `harness/run-ci.sh`: the two scripts that run in the CI image.
- `harness/verify_virgl.c`: the cases.
- `harness/fuzz_drm.c`: the mock and the fuzzer target.
- `harness/fuzzer-input-blob-size.bin.hex`: the 157-byte fuzzer input as a hex dump, which `xxd -r` restores.
- `logs/`: the complete output of every run, with host names removed.
- `traces.md`: the same runs as collapsed blocks, as in the merge request.
- `tested-paragraph.md`: the short test summary.

Models used: finding by Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5, verification by Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5, patch by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2.

Written with AI assistance.
