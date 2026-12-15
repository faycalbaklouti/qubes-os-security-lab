A malicious guest can use the amdgpu native context to make virglrenderer unmap host memory that follows one of the guest's GPU buffers. It can also make virglrenderer map one of those buffers beyond the slot that the VMM reserved, over whatever the VMM has mapped after that slot. In a VMM such as QEMU, that memory belongs to the VMM process.

Security grounds: the guest controls both the size of a GEM buffer and the size of the blob it creates from that buffer. The precondition is an AMD GPU on the host, virglrenderer 1.3.0 or later built with `-Ddrm-renderers=amdgpu-experimental`, and a VMM that exposes the native context to the guest. For QEMU, that means 11.0.0 or later with an EGL display and `-device virtio-gpu-gl,drm_native_context=on,hostmem=<size>,blob=on`. All three device options are off by default, and a default build of virglrenderer has no DRM renderer. From reading the QEMU source: when built against virglrenderer 1.3.0 or later, QEMU maps these blobs with `virgl_renderer_resource_map_fixed()`, which places the whole buffer at the slot of the blob. When built against virglrenderer 1.2.0 and run with 1.3.0 or later, it uses `virgl_renderer_resource_map()` and the matching unmap instead. I showed both effects on 1.3.0 and main in a harness that calls virglrenderer the way a VMM does, with GPU access mocked.

The amdgpu renderer checks the size of the shmem blob, but not the size of a blob backed by a GEM buffer. When 3f8af0ac ported the msm check, it took only the shmem half. For a blob that isn't shareable, the renderer maps the size of the buffer, while the common code reports and unmaps the size of the blob.

Like msm and asahi, the amdgpu renderer now compares the blob size with the page-rounded size of the buffer and returns `-EINVAL` when they differ. Unlike those renderers, it also frees the GEM object. The lookup has already taken the object out of the blob table, and nothing else would free it.

As in msm and asahi, the check rounds to the host page size, so on a host with larger pages than the guest it will reject some blobs that the guest considers valid.

I have no AMD GPU, so nothing has run on a real render node or with a QEMU guest. @pepp, could you try this with a Mesa guest on an AMD GPU? I'll keep the MR as a draft until someone has tested it on one.

As a pseudonymous contributor I can't certify the DCO, so the commit has no `Signed-off-by`. Please take the patch over if the project needs one.
