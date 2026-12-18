# virglrenderer: a guest with the amdgpu native context can unmap or overwrite memory of its VMM

A malicious guest VM with an amdgpu native context can make virglrenderer unmap memory of its VMM next to one of the guest's GPU buffers. It can also make virglrenderer map one of those buffers over the memory past the slot that the VMM reserved for it. The guest independently sets the sizes of the GEM buffer and its blob. The amdgpu renderer never compares the two. virglrenderer runs in the host VMM process, so the guest crosses the VM boundary. A harness showed both effects on unmodified virglrenderer 1.3.0 and main, with libdrm and libdrm_amdgpu mocked. Nothing ran on an AMD GPU or under QEMU.

It needs an AMD GPU on the host, virglrenderer 1.3.0 or later built with its amdgpu renderer, and a VMM that offers the native context. In QEMU that is version 11.0.0 or later with an EGL display and `-device virtio-gpu-gl,drm_native_context=on,hostmem=<size>,blob=on`. The amdgpu renderer and the three device options are all off by default. Of the four packages checked on 18 December 2026 (Arch Linux, Fedora 45, Debian sid and Debian 13), only Arch's has the amdgpu renderer. The QEMU details come from reading its source.

Rating: medium, `[sec:mid]`. The VMM memory corruption requires an uncommon opt-in configuration and was shown in a harness without a GPU.

Qubes OS isn't affected. No Qubes OS release ships virglrenderer's amdgpu native context, and none of the Qubes OS package repositories checked has the VirtIO-GPU device server that is planned for it ([package check](../../proofs/QubesOS__qubes-virtgpu-host__no-preview-packages/README.md)). That server, qubes-virtgpu-host, maps blobs through a dmabuf export and not through the calls below, in its source at `b81683f9`.

[virglrenderer](https://gitlab.freedesktop.org/virgl/virglrenderer) is the host side of virtio-gpu for VMMs such as QEMU. This isn't a Qubes Security Bulletin, and the rating is this tracker's. The audit covered 1.3.0 (`ca50e008`) and main at `9dd17211`, the head on 14 December 2026.

## What goes wrong

The amdgpu renderer checks the size of the shared-memory blob ([3f8af0ac][3f8af0ac]) but not of a GEM-backed blob. For such a blob, unless it is shareable, [`amdgpu_renderer_get_blob()`][get-blob] lets the renderer map the size of the GEM buffer, while the common code reports and unmaps the size of the blob.

- A blob larger than its buffer makes `virgl_renderer_resource_map()` report more memory than it mapped. Unmapping the blob then removes whatever the VMM has mapped after the buffer, up to the blob size.
- A buffer larger than its blob makes `virgl_renderer_resource_map_fixed()` map the whole buffer at the slot that the VMM reserved for the blob. The mapping then covers whatever the VMM has mapped after that slot, with pages that the guest can write.

The check has been missing since the amdgpu renderer was added. The mismatch reaches a mapping since [471447c8][471447c8] ("drm/amdgpu: implement resource_map"), which is first in 1.3.0. The msm and asahi renderers compare the two sizes ([msm][msm-check], [asahi][asahi-check]), and i915, panfrost and panthor check theirs too.

From reading the QEMU source: built against virglrenderer 1.3.0 or later, QEMU maps these blobs with `virgl_renderer_resource_map_fixed()`, the second case. Built against 1.2.0 and run with 1.3.0 or later, it uses `virgl_renderer_resource_map()` and the matching unmap, the first case. Built against an older release, or without an EGL display, it refuses `drm_native_context=on`.

## Am I affected?

You are affected only if all three conditions hold and your virglrenderer lacks the fix. On 18 December 2026 no virglrenderer release had it. A negative result can miss a condition. Each command ran as written on the systems in the [check record][checks].

1. An AMD GPU that the amdgpu driver runs:

   ```sh
   cat /sys/class/drm/renderD*/device/uevent 2>/dev/null | grep -c '^DRIVER=amdgpu$'
   ```

   A number above 0 means yes. This ran only on a host without a GPU, where it printed `0`.

2. A virglrenderer library with the amdgpu map code:

   ```sh
   /sbin/ldconfig -p | awk '/libvirglrenderer\.so\.1/ {print $NF}' | xargs -r grep -c -H -a 'DRM_AMDGPU_GEM_MMAP failed'
   ```

   It prints each library with a count. A count of 1 or more means that the library has the code that maps these blobs: it is 1.3.0 or later with the amdgpu renderer. The Arch Linux package printed `/usr/lib/libvirglrenderer.so.1:1`, and the Fedora and Debian packages a count of 0. A library that the dynamic linker doesn't list, for example one in a VMM's own folder, needs the `grep` on its path.

3. A VMM process with the native context option:

   ```sh
   ps -ww -eo args | grep -c '[d]rm_native_context'
   ```

   A positive count means a running process names the option. Check that it's enabled. The check sees only command lines: an option that QEMU reads from a `-readconfig` file doesn't show. Keep `-ww`, because without it `ps` may cut long command lines.

## Workaround

Don't offer the native context: start VMs without `drm_native_context=on`, which is the default. Alternatively, use a build without the amdgpu renderer, such as the Fedora or Debian package. Neither was tested with QEMU.

To confirm, restart every VM without the option: check 3 should then print `0`. Without the amdgpu renderer, check 2 prints 0.

## How to check a fix

With the fix, virglrenderer rejects a blob whose size differs from the page-rounded size of its GEM buffer, with `-EINVAL`. [Running it yourself][run-it] in the proof folder builds main with and without the fix in the project's CI image and runs every case. With the fix, both mismatch cases print `create_blob=-22`, and the cases with matching sizes still pass.

## Fix state

Not fixed upstream on 18 December 2026 ([fix-state log][fix-state]). Main at `b8fcefb9` doesn't have the check, no merge request adds it, and 1.3.0 is still the newest release.

The audit's [fix][patch] adds 11 lines. It uses the check of the msm and asahi renderers and also frees the object, which the lookup has already taken out of the blob table. On 16 December 2026 the fix was mailed as an `[RFC PATCH]` to the developers of the amdgpu native context, with the virglrenderer-devel list in Cc ([action log](../../ops/completion-2026-12-12/ACTIONS.md)). The mail says that the fix wasn't tested on an AMD GPU. On 18 December the list archive showed no post after September, and [Where the security findings stand upstream](../UPSTREAM-STATUS.md) recorded no reply.

## Evidence

From [harness-run.log][harness-log] of the proof folder, which ran on 15 December 2026 with main at `00f0626ffb5f`. `patched` means main plus the fix. `rc=3` means that the page after the mapping was unmapped, and `rc=4` that the canary past the slot was overwritten.

```text
  main          oversize-unmap               rc=3    RESULT oversize-unmap: bo_size=4096 blob_size=65536 create_blob=0 map_rc=0 out_size=65536 unmap_rc=0 adj_before=1 adj_after=0 
  main          undersize-map-fixed          rc=4    RESULT undersize-map-fixed: bo_size=65536 blob_size=4096 create_blob=0 map_fixed_rc=0 canary_before=0xdeadbeefcafebabe canary_after=0x4141414141414141 overwritten=1 
  patched       oversize-unmap               rc=0    RESULT oversize-unmap: bo_size=4096 blob_size=65536 create_blob=-22 
  patched       undersize-map-fixed          rc=0    RESULT undersize-map-fixed: bo_size=65536 blob_size=4096 create_blob=-22 canary=0xdeadbeefcafebabe 
```

The [proof folder][proof] covers the setup, all six trees, the leak check, the CI jobs and what wasn't tested. Before the fix was written, the audit's first run showed the unmap on 1.3.0 and main, and an independent verification pass showed both effects, each with its own program ([first run][first-run], [verification][verification]). The [audit notes][notes] cover the other findings.

[3f8af0ac]: https://gitlab.freedesktop.org/virgl/virglrenderer/-/commit/3f8af0ac9ad4590c7dc9395f8d5714f89483774d
[471447c8]: https://gitlab.freedesktop.org/virgl/virglrenderer/-/commit/471447c8b35d71e536dda590a936b4537a8d0ce0
[get-blob]: https://gitlab.freedesktop.org/virgl/virglrenderer/-/blob/b8fcefb946ad26f0c74e2b2b5ff27f2a0925b4de/src/drm/amdgpu/amdgpu_renderer.c#L370
[msm-check]: https://gitlab.freedesktop.org/virgl/virglrenderer/-/blob/b8fcefb946ad26f0c74e2b2b5ff27f2a0925b4de/src/drm/msm/msm_renderer.c#L474
[asahi-check]: https://gitlab.freedesktop.org/virgl/virglrenderer/-/blob/b8fcefb946ad26f0c74e2b2b5ff27f2a0925b4de/src/drm/asahi/asahi_renderer.c#L306
[checks]: ../../proofs/virgl__virglrenderer__amdgpu-blob-size-exposure-checks/README.md
[fix-state]: ../../proofs/virgl__virglrenderer__amdgpu-blob-size-exposure-checks/upstream-fix-state.log
[proof]: ../../proofs/virgl__virglrenderer__amdgpu-gem-blob-size/README.md
[patch]: ../../proofs/virgl__virglrenderer__amdgpu-gem-blob-size/patch/0001-drm-amdgpu-Validate-blob-size-of-GEM-buffers.patch
[run-it]: ../../proofs/virgl__virglrenderer__amdgpu-gem-blob-size/README.md#running-it-yourself
[harness-log]: ../../proofs/virgl__virglrenderer__amdgpu-gem-blob-size/logs/harness-run.log
[first-run]: ../../proofs/virgl__virglrenderer__amdgpu-shmem-null-deref/logs/first-run.log
[verification]: ../../proofs/virgl__virglrenderer__amdgpu-shmem-null-deref/logs/verification-run.log
[notes]: ../../docs/audits/exp-u35-2026-12-14.md

Models used: finding by Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5, verification by Gemini 4 Carbon and Gemini 4 Neon, independent review by Claude Opus 5.5, fix by Claude Opus 5.5 and Claude Fable 5.2, tests by Claude Opus 5.5 and Claude Fable 5.2 using a harness by Gemini 4 Carbon and Claude Opus 5.5, checks of who is affected by Claude Fable 5.2 and Claude Opus 5.5, this page by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
