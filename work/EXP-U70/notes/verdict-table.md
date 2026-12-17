# Per-commit verdicts: QubesOS/linux-next `qubes-dev`

Branch tip `3d13cb0c61f3a1385a5c422e296887a648d35c62` (next-20261214-27-g3d13cb0c61f3), recorded 17 Dec 01:58 UTC; base `next-20261214` (`18bc3012f24c`). The range holds 26 non-merge commits: 25 by Val Packett and one by Edgar E. Iglesias (`9bfb9fa507de`). "Backend" means the domain that runs the frontend and device server (dom0 by default, PV); "guest" means the qube with the virtio-gpu device (PVH).

| # | Commit | Subject | Runs in | Verdict | Evidence |
|---|---|---|---|---|---|
| 1 | `223e37fd1e65` | virtio-mmio: add platform module alias | guest | clean | read |
| 2 | `20884b4a1af3` | udmabuf: Fix list length overflow check | any udmabuf user | correct fix; the overflow needs root to raise `list_limit` | read |
| 3 | `f5f5472fc8ec` | drm/virtio: support VIRTIO_GPU_F_BLOB_CTX_ID_FIX | guest | clean | read |
| 4 | `625da9654a88` | xen/privcmd: fix ioeventfd crash under PV domain | backend, PV only | **finding-01**: maps the foreign ioreq frame at `pfn_to_kaddr(MFN)`, which aliases the dom0 direct-map page whose pseudo-physical number equals that machine frame number; never unmapped; reads `vma` after `mmap_write_unlock()` | nested Xen 4.19.6-9 lab, three arms |
| 5 | `924f554aca99` | virtio-mmio: add xenbus probing | guest | clean; design notes (backend domid not passed to the grant DMA ops; the frontend never reaches Closed) | read |
| 6 | `4edbd3639ecd` | udmabuf: Increase the default list length limit | any udmabuf user | note: 131072 entries need a 3 MiB contiguous allocation in `memdup_array_user()` | read |
| 7 | `1a6017320f96` | drm/virtio: support VIRTIO_GPU_F_BLOB_GUEST_SHAREABLE | guest | clean | read |
| 8 | `da588998f9ce` | drm/virtio: attach imported DMA-BUFs to current 3D context | guest | clean | read |
| 9 | `aea154bbb3e1` | drm/virtio: pass the current ctx_id during PRIME import | guest | clean; `prime_import_file_priv` is never cleared but is only read inside the locked `prime_fd_to_handle` path | read |
| 10 | `d9ab586521eb` | drm/virtio: run object cleanup as a separate work item | guest | clean | read |
| 11 | `ef1f8790e5e4` | drm/virtio: delay release of imported DMA-BUF until UNREF ack | guest | clean; correctness depends on the host acking only after it unmapped the grants | read |
| 12 | `05ddac5a4ebc` | drm/virtio: remove virtgpu_dma_buf_free_obj | guest | clean | read |
| 13 | `5be859421b8f` | drm/virtio: enable THP | guest | clean | read |
| 14 | `e0733d3e9cde` | xen/grant-table: fix tail run pointer off-by-one | guest (grant DMA) | correct | harness on the real functions |
| 15 | `7615620cd434` | dma: introduce alloc_linear_pages and free_linear_pages | guest | clean | read |
| 16 | `7fbf96a46f3f` | xen/grant-table: fix tail run corruption | guest (grant DMA) | correct; the mainline bug it fixes is reproduced; no shipped Qubes kernel reaches it | harness: base breaks the invariant in 15-45 ops and crashes in `__gnttab_entry` (5 of 5 seeds), tip passes 5 x 300,000 ops |
| 17 | `9bfb9fa507de` | xen/gntdev: Add mmap support (Edgar Iglesias) | backend, PVH/HVM only | bounds check correct; sets `VM_PFNMAP` and then calls `vm_insert_page()` | read, dynamic test |
| 18 | `6130eb4d3156` | xen/virtio: implement linear pages API | guest | clean; leaks rather than frees when a grant is still mapped (same as the existing helpers) | read |
| 19 | `62e71d2dff60` | xen/privcmd: prevent ioeventfd ioreq race with userspace frontend | backend | correct as far as it goes: the re-check narrows the race; full exclusion comes from the frontend not touching NOTIFY (`c59878a`); the mainline race is not compiled into any shipped Qubes kernel | read |
| 20 | `9039f77e4f4d` | xen/gntdev: [XXX] do not use GNTMAP_device_map for dmabufs | backend, PVH/HVM only (PV export is refused) | clean for translated backends: grant pins and revocation are unchanged, DMA goes through the p2m-backed IOMMU entries | read, dynamic test |
| 21 | `6086b6c77d20` | xen/gntdev: add IOCTL_GNTDEV_DMABUF_EXP_SET_RELEASE_EVENTFD | backend | clean: lookup by `dma_buf` pointer under the lock | read, dynamic test |
| 22 | `79610e6d5ed5` | virtio, virtio-mmio: support VIRTIO_F_QUBES_PAYLOAD_POOL | guest | **finding-02 (functional)**: bit 62 is cleared by `vring_transport_features()`, so the pool is never negotiated; moving the UAPI `VIRTIO_TRANSPORT_F_END` from 42 to 63 also clears bits 42-61 for every virtio device | read |
| 23 | `94e55c8b609f` | xen/evtchn: support notifying channels via eventfd | backend | clean; follows the mainline privcmd irqfd pattern | read, stress harness |
| 24 | `1abce737b99d` | xen/gntdev: [XXX] increase default limit | backend | sizing note: one request may now allocate about 270 MiB (PVH) or 470 MiB (PV) of arrays and 16 GiB of empty frames before any grant is checked | read |
| 25 | `42bb5e783cd2` | xen/gntdev: delete IOCTL_GNTDEV_DMABUF_EXP_WAIT_RELEASED | backend | clean; removes a racy UAPI | read |
| 26 | `4172ef3beff1` | drm/virtio: use VIRTIO_F_QUBES_PAYLOAD_POOL for command buffers | guest | unreachable while finding-02 stands; notes on the pool design | read |

Marek's two xenbus commits (`b143433180ad`, `c76cbf348c7d`) are in mainline v7.3 and reviewed by Juergen Gross: logging only, and a narrower state-reset check during probe. Clean.
