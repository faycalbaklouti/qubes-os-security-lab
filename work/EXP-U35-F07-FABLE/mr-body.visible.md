A malicious guest can use the amdgpu native context to make virglrenderer unmap host memory that follows one of the guest's GPU buffers. It can also make virglrenderer map one of those buffers beyond the slot that the VMM reserved, over whatever the VMM has mapped after that slot. In a VMM such as QEMU, that memory belongs to the VMM process.

Security grounds: the guest controls both the size of a GEM buffer and the size of the blob it creates from that buffer. The precondition is an AMD GPU on the host, virglrenderer 1.3.0 or later built with `-Ddrm-renderers=amdgpu-experimental`, and a VMM that exposes the native context to the guest. For QEMU, that means 11.0.0 or later with an EGL display and `-device virtio-gpu-gl,drm_native_context=on,hostmem=<size>,blob=on`. All three device options are off by default, and a default build of virglrenderer has no DRM renderer. I showed both effects on 1.3.0 and main in a harness that calls virglrenderer the way a VMM does, with GPU access mocked. From reading the QEMU source: when built against virglrenderer 1.3.0 or later, QEMU maps these blobs with `virgl_renderer_resource_map_fixed()`, which places the whole buffer at the slot of the blob. When built against virglrenderer 1.2.0 and run with 1.3.0 or later, it uses `virgl_renderer_resource_map()` and the matching unmap instead.

The amdgpu renderer checks the size of the shmem blob, but not the size of a blob backed by a GEM buffer. When 3f8af0ac ported the msm check, it took only the shmem half. For a blob that isn't shareable, the renderer maps the size of the buffer, while the common code reports and unmaps the size of the blob.

Like msm and asahi, the amdgpu renderer now compares the blob size with the page-rounded size of the buffer and returns `-EINVAL` when they differ. Unlike those renderers, it also frees the GEM object. The lookup has already taken the object out of the blob table, and nothing else would free it.

| GEM buffer and blob | Without the patch | With the patch |
|---|---|---|
| 4 KiB buffer as a 64 KiB blob: map, then unmap | mapped 4 KiB, reported 64 KiB, and the 64 KiB unmap removed the next mapping | rejected with `-EINVAL` |
| 64 KiB buffer as a 4 KiB blob: map at a fixed address | mapped 64 KiB at the 4 KiB slot, over the memory after the slot | rejected with `-EINVAL` |
| 4 KiB and 256-byte buffers as 4 KiB blobs: map, then unmap | mapped and unmapped | unchanged |

I ran the harness on ASan and UBSan builds of main and 1.3.0, each with and without the patch, and of main with the patch reverted. With the patch, LeakSanitizer found no leak for two rejected blobs, one shareable and one not. With the check but without the free, LeakSanitizer reported one 40-byte leak in each case. In the project's CI image, the amdgpu build job passed on main and on main with the patch. An extra amdgpu build with `-Dwerror=true` passed all nine Meson tests on both. The harness and the per-case logs are in [the proof folder of a Qubes OS security audit](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/TRACKER_SHA/proofs/virgl__virglrenderer__amdgpu-gem-blob-size). No Qubes OS release ships the amdgpu native context.

As in msm and asahi, the check rounds to the host page size, so on a host with larger pages than the guest it will reject some blobs that the guest considers valid.

I have no AMD GPU, so nothing ran on a real render node or with a QEMU guest. From reading the amdgpu virtio driver in Mesa, I expect Mesa guests to pass the check when guest and host use the same page size. The driver gives the blob the allocation size of the buffer, and the guest kernel rounds that size up to a page. @pepp, could you try this with a Mesa guest on an AMD GPU? I'll keep the MR as a draft until someone has tested it on one.

As a pseudonymous contributor I can't certify the DCO, so the commit has no `Signed-off-by`. Please take the patch over if the project needs one.
