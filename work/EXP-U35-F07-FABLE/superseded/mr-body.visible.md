A malicious guest can use the amdgpu native context to make the host VMM process unmap the memory next to a blob mapping, or map one of its GPU buffers over that memory. The amdgpu renderer checks the size of the shmem blob, but accepts a blob whose size differs from the size of its GEM buffer. For a blob that isn't shareable, virglrenderer then maps the whole GEM buffer but reports and unmaps the blob size.

The guest controls both the `AMDGPU_CCMD_GEM_NEW` allocation size and the blob size. The host needs an AMD GPU and a virglrenderer build with `-Ddrm-renderers=amdgpu-experimental`, which is off by default. The VMM must also map blobs through `virgl_renderer_resource_map()` or `virgl_renderer_resource_map_fixed()`. From reading the QEMU 11 source, I expect QEMU to use these mapping calls with `drm_native_context=on` (off by default), hostmem and blobs. I reproduced both effects on 1.3.0 and main in a harness that replaces libdrm and libdrm_amdgpu with a mock. Nothing ran on an AMD GPU or under QEMU.

The amdgpu renderer now compares the blob size with the page-rounded size of the GEM buffer and rejects a mismatch with `-EINVAL`, for shareable blobs too, as msm and asahi do. Unlike those renderers, amdgpu also frees the object on this path. The lookup has already taken it out of the blob table, and nothing else would free it.

Results from a build with ASan and UBSan, with and without the patch:

| Blob | Without the patch | With the patch |
|---|---|---|
| 4 KiB GEM buffer as a 64 KiB blob | mapped 4 KiB, reported 64 KiB, unmapped 64 KiB, which removed the next mapping | rejected with `-EINVAL` |
| 64 KiB GEM buffer as a 4 KiB blob, `map_fixed` | mapped 64 KiB at the 4 KiB slot, replacing the memory after it | rejected with `-EINVAL` |
| Blob size equal to the page-rounded buffer size (4 KiB as 4 KiB, 256 bytes as 4 KiB) | mapped and unmapped | unchanged |

LeakSanitizer found no leak in the two rejection cases I checked. I ran the amdgpu builds and the existing Meson tests locally in the CI image, and they passed. From reading the Mesa amdgpu virtio driver, I expect real guests to pass the check when host and guest use the same page size. The driver gives the blob the allocation size of the GEM buffer, and the guest kernel, or the vtest transport in Mesa, rounds it up to a page. @pepp, could you or someone else with an AMD GPU check that the patched renderer works with a Mesa guest?

Harness, logs and complete traces: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/TRACKER_SHA/proofs/virgl__virglrenderer__amdgpu-gem-blob-size
