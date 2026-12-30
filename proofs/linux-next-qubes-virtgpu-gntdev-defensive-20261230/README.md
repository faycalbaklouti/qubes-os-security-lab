# Defensive fixes for gntdev, evtchn and virtio-gpu in QubesOS/linux-next

Six small fixes for the Xen grant device, the Xen event channel device and the virtio GPU driver of the Qubes development kernel. They apply to the `qubes-dev` branch at commit `58840e5e0a51`. Each one fixes code that only the Qubes branch carries. The kernels that ship with Qubes OS 4.3.2 do not have these defects.

`qubes-dev` is an experimental development branch. I did not boot a patched kernel on Xen or Qubes OS. The checks below run the changed C functions in userspace, not a kernel. The patches carry no `Signed-off-by` line, and I did not send them upstream. A person has to review them first.

## The patches

| # | Subject | What it fixes |
|---|---------|---------------|
| 01 | `xen/gntdev: shift the dma-buf page count in size_t` | The Qubes default `limit` of 4194304 pages lets `count << PAGE_SHIFT` overflow an `int`. A dma-buf of 524288 pages gets size `0xffffffff80000000`, one of 1048576 pages gets size 0. |
| 02 | `xen/gntdev: fix the VMA flags of the dma-buf mmap` | `dmabuf_exp_ops_mmap()` sets `VM_PFNMAP` before `vm_insert_page()`, which warns and adds `VM_MIXEDMAP` to the same VMA. It also accepted private mappings of granted pages. |
| 03 | `xen/evtchn: release eventfds on IOCTL_EVTCHN_UNBIND` | An eventfd registered on a port kept the event channel open after the port was unbound, and could no longer be removed. |
| 04 | `drm/virtio: keep the vbuf out of the shared command pool` | With the payload pool, the whole `struct virtio_gpu_vbuffer` lived in memory granted read-write to the GPU backend, including the `resp_cb` function pointer. Only the command and the inline response stay in the pool now. |
| 05 | `drm/virtio: free the command pool when find_vqs fails` | The error path for a failing `virtio_gpu_find_vqs()` skipped `virtio_gpu_free_cmd_pool()`. |
| 06 | `drm/virtio: reject blob sizes that wrap when aligned` | `ALIGN()` in `verify_blob()` turned a size such as `0xfffffffffffff001` into 0. |

Patch 04 also shrinks the pool slot from 256 to 128 bytes, because the slot no longer holds the struct. Each commit message ends with an `Assisted-by` trailer and no other trailer.

## Check it

```
./verify.sh
```

The script needs `gcc` with AddressSanitizer and UndefinedBehaviorSanitizer and uses no network. It builds six harnesses twice, once against the code before the patches and once after, with `-O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=undefined`. It also passes `-Wno-sign-compare -Wno-unused-parameter`, as the kernel build does. Every case must show the defect before and a clean run after. I kept the cases that already pass before the fix as regression guards. `verification.log` holds a full run, and every build has 0 warnings.

Each harness compiles the real function text. The script `extract.py` copies it from git into two folders, one for before and one for after the patches. The kernel types come from `shim/kshim.h` and from stand-ins inside each harness file. Set `LINUX_NEXT` to a checkout that has the commits in `trees.json` for one more check. The script then extracts the snippets again and compares them with the bundled ones. It also applies the patches to the base tree and compares the result with the recorded tree.

| Harness | Compiled from the kernel | Defect shown before the fix |
|---------|--------------------------|-----------------------------|
| `h1_gntdev_shift` | `dmabuf_exp_from_pages()`, `dmabuf_pages_to_sgt()` | UBSan reports the signed shift for 524288 pages and more. The sg table size is 0 for 1048576 pages. |
| `h2_gntdev_mmap` | `dmabuf_exp_ops_mmap()`, `vm_insert_page()` | The VMA warns and holds both `VM_PFNMAP` and `VM_MIXEDMAP`. A private mapping is accepted. |
| `h3_evtchn_unbind` | eventfd teardown, the `IOCTL_EVTCHN_UNBIND` case, `evtchn_release()` | The port stays open with a reference count of 1 after unbind. Closing the file still cleans up in both versions. |
| `h4_vbuf_pool` | `virtio_gpu_get_vbuf()`, `free_vbuf()`, `virtio_gpu_vbuf_to_slab()`, `virtio_gpu_queue_cursor()` | A backend that scans the shared pool finds the kernel callback pointer and swaps it for its own function. The vbuf is called through the changed pointer. |
| `h5_probe_cleanup` | the error labels of `virtio_gpu_init()` | The command pool is not freed when `find_vqs` fails. |
| `h6_blob_align` | `verify_blob()` | Sizes within one alignment step of the top of the range are accepted as size 0. |

## What this does not cover

* The harnesses model the hardware and kernel services around the changed code. They do not prove the whole kernel path. For patch 04, `virtio_gpu_queue_fenced_ctrl_buffer()` also changed and is not compiled here, only the cursor path that shares its helper.
* The import size check in `dmabuf_imp_to_refs()` got the same cast as the export and is not compiled, because it needs most of the dma-buf attach code.
* Patch 02 does not add a `GNTMAP_readonly` check. In this tree the dma-buf export path maps every grant without that flag, so the check could never trigger.
* The audit also noted a NULL pointer dereference in the generic DMA mapping code, a stale import pointer in the virtio GPU prime code, and large `kmalloc` calls for blob reads. I did not fix them here.
* An export of more than 1048576 pages can still fail with `-ENOMEM`, because the reference array is too large for `kzalloc_objs()`. Patch 01 does not change that.

<details><summary>Models used</summary>

| Step | Model |
|------|-------|
| Finding the problems and the first analysis | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| Writing the six patches, the ASan and UBSan harnesses, the commit messages and this text | Claude Sonnet 5.5 (`ai-gateway-anthropic/claude-sonnet-5-5`) |
| Review of the kernel code, the patch shape, the harnesses and this text | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches and this text and Gemini 4 Carbon reviewed them, but no patched kernel was booted and no person has reviewed the patches yet.
