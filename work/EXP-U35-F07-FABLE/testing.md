<details><summary><strong>Testing and verification</strong></summary>

I ran the harness on ASan and UBSan builds of main (00f0626f) and 1.3.0, each with and without the patch, and of main with the patch reverted. A mock replaces libdrm and libdrm_amdgpu, so the harness needs no GPU. I built and ran everything in the project's CI image.

| GEM buffer and blob | Without the patch | With the patch |
|---|---|---|
| 4 KiB buffer as a 64 KiB blob: map, then unmap | mapped 4 KiB, reported 64 KiB, and the 64 KiB unmap removed the next mapping | rejected with `-EINVAL` |
| 64 KiB buffer as a 4 KiB blob: map at a fixed address | mapped 64 KiB at the 4 KiB slot, over the memory after the slot | rejected with `-EINVAL` |
| 4 KiB and 256-byte buffers as 4 KiB blobs: map, then unmap | mapped and unmapped | unchanged |

With the patch, LeakSanitizer found no leak for two rejected blobs, one shareable and one not. With the check but without the free, it reported one 40-byte leak in each case.

The amdgpu build job passed on main and on main with the patch. An extra amdgpu build with `-Dwerror=true` passed all nine Meson tests on both.

Nothing ran on a real render node or with a QEMU guest, and I didn't test a host with larger pages than the guest. From reading the amdgpu virtio driver in Mesa, I expect Mesa guests to pass the check when guest and host use the same page size. The driver gives the blob the allocation size of the buffer, and the guest kernel rounds that size up to a page.

The harness and the per-case logs are in [the proof folder of a Qubes OS security audit](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/TRACKER_SHA/proofs/virgl__virglrenderer__amdgpu-gem-blob-size). No Qubes OS release ships the amdgpu native context.

</details>
