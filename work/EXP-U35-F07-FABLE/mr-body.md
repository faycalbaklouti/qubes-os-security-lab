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

<details><summary>Harness run on main, main + patch, the patch reverted, 1.3.0, 1.3.0 + patch, and the patch without its free for the leak check (complete driver output)</summary>

```
$ podman run --rm --cap-add SYS_PTRACE -v "$PWD:/w" registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a bash /w/run-harness.sh
# one result line per case; the complete output of each case is in logs/harness/ of the proof folder
date=2026-12-14T18:14:23Z
image=registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a
compiler=Debian clang version 19.1.7 (3+b1)
tree main = 8b5ac358b3cb84253f0b853c5dcf22c1633a5af2 vkr: support AHB import and prepare for export support (tree 11076d3f280ee2352fac7a7cab4513a206175fc3)
tree patched = 3e917e432994e574d2e19345cb61130eae45f021 drm/amdgpu: Validate blob size of GEM buffers (tree 798e8e38ebae66c3985c215412445c2cccc4ee20)
tree reverted = b936971b691efd58b7a6db3f4d9f2a2e7e435aa9 Revert "drm/amdgpu: Validate blob size of GEM buffers" (tree 11076d3f280ee2352fac7a7cab4513a206175fc3)
tree 1.3.0 = ca50e008863837e094747a69974dde3ae148aeaa meson: Update version for new release (tree f37621c242bbafbc24fe8d993f3bdd4fd5d77df6)
tree 1.3.0-patched = a0a179b1a16390367204b949b639be2bedf8d53f drm/amdgpu: Validate blob size of GEM buffers (tree acf27e55c49fd902a63c206e531e07ac36391213)
tree draft-no-free = 21d96c62af3899cc0ea3a005a0fab0778fda1c24 drm/amdgpu: Validate blob size of GEM objects (tree 75d496ce510b9c74d288df834cef06ef00b7ad6a)
=== build main
=== build patched
=== build reverted
=== build 1.3.0
=== build 1.3.0-patched
=== build draft-no-free

=== cases (rc 0 = clean exit, 3 = page after the mapping unmapped, 4 = canary past the slot overwritten; RESULT lines come from verify_virgl.c)
  main          oversize-unmap               rc=3    RESULT oversize-unmap: bo_size=4096 blob_size=65536 create_blob=0 map_rc=0 out_size=65536 unmap_rc=0 adj_before=1 adj_after=0 
  main          oversize-unmap-touch         rc=3    RESULT oversize-unmap-touch: bo_size=4096 blob_size=65536 create_blob=0 map_rc=0 out_size=65536 unmap_rc=0 adj_before=1 adj_after=0 
  main          undersize-map-fixed          rc=4    RESULT undersize-map-fixed: bo_size=65536 blob_size=4096 create_blob=0 map_fixed_rc=0 canary_before=0xdeadbeefcafebabe canary_after=0x4141414141414141 overwritten=1 
  main          unaligned-blob               rc=3    RESULT unaligned-blob: bo_size=4096 blob_size=4097 create_blob=0 map_rc=0 out_size=4097 unmap_rc=0 adj_before=1 adj_after=0 
  main          huge-blob                    rc=0    RESULT huge-blob: bo_size=4096 blob_size=18446744073709551600 create_blob=0 map_rc=0 out_size=18446744073709551600 unmap_rc=-1 adj_before=1 adj_after=1 
  main          shareable-oversize           rc=0    RESULT shareable-oversize: bo_size=4096 blob_size=65536 flags=0x3 create_blob=0 
  main          large-buffer-mismatch        rc=0    RESULT large-buffer-mismatch: bo_size=4294971392 blob_size=4096 flags=0x1 create_blob=0 
  main          control-exact                rc=0    RESULT control-exact: bo_size=4096 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1 
  main          control-page-rounded         rc=0    RESULT control-page-rounded: bo_size=256 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1 
  main          control-map-fixed-exact      rc=0    RESULT control-map-fixed-exact: bo_size=65536 blob_size=65536 create_blob=0 map_fixed_rc=0 canary_before=0xdeadbeefcafebabe canary_after=0xdeadbeefcafebabe overwritten=0 
  main          control-shareable-exact      rc=0    RESULT control-shareable-exact: bo_size=4096 blob_size=4096 flags=0x3 create_blob=0 
  main          control-large-buffer-exact   rc=0    RESULT control-large-buffer-exact: bo_size=4294971392 blob_size=4294971392 flags=0x1 create_blob=0 
  main          fuzzer-input-157B            rc=0    Executed /w/harness/fuzzer-input-blob-size.bin in 3 ms 
  patched       oversize-unmap               rc=0    RESULT oversize-unmap: bo_size=4096 blob_size=65536 create_blob=-22 
  patched       oversize-unmap-touch         rc=0    RESULT oversize-unmap-touch: bo_size=4096 blob_size=65536 create_blob=-22 
  patched       undersize-map-fixed          rc=0    RESULT undersize-map-fixed: bo_size=65536 blob_size=4096 create_blob=-22 canary=0xdeadbeefcafebabe 
  patched       unaligned-blob               rc=0    RESULT unaligned-blob: bo_size=4096 blob_size=4097 create_blob=-22 
  patched       huge-blob                    rc=0    RESULT huge-blob: bo_size=4096 blob_size=18446744073709551600 create_blob=-22 
  patched       shareable-oversize           rc=0    RESULT shareable-oversize: bo_size=4096 blob_size=65536 flags=0x3 create_blob=-22 
  patched       large-buffer-mismatch        rc=0    RESULT large-buffer-mismatch: bo_size=4294971392 blob_size=4096 flags=0x1 create_blob=-22 
  patched       control-exact                rc=0    RESULT control-exact: bo_size=4096 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1 
  patched       control-page-rounded         rc=0    RESULT control-page-rounded: bo_size=256 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1 
  patched       control-map-fixed-exact      rc=0    RESULT control-map-fixed-exact: bo_size=65536 blob_size=65536 create_blob=0 map_fixed_rc=0 canary_before=0xdeadbeefcafebabe canary_after=0xdeadbeefcafebabe overwritten=0 
  patched       control-shareable-exact      rc=0    RESULT control-shareable-exact: bo_size=4096 blob_size=4096 flags=0x3 create_blob=0 
  patched       control-large-buffer-exact   rc=0    RESULT control-large-buffer-exact: bo_size=4294971392 blob_size=4294971392 flags=0x1 create_blob=0 
  patched       fuzzer-input-157B            rc=0    Executed /w/harness/fuzzer-input-blob-size.bin in 2 ms 
  reverted      oversize-unmap               rc=3    RESULT oversize-unmap: bo_size=4096 blob_size=65536 create_blob=0 map_rc=0 out_size=65536 unmap_rc=0 adj_before=1 adj_after=0 
  reverted      oversize-unmap-touch         rc=3    RESULT oversize-unmap-touch: bo_size=4096 blob_size=65536 create_blob=0 map_rc=0 out_size=65536 unmap_rc=0 adj_before=1 adj_after=0 
  reverted      undersize-map-fixed          rc=4    RESULT undersize-map-fixed: bo_size=65536 blob_size=4096 create_blob=0 map_fixed_rc=0 canary_before=0xdeadbeefcafebabe canary_after=0x4141414141414141 overwritten=1 
  reverted      unaligned-blob               rc=3    RESULT unaligned-blob: bo_size=4096 blob_size=4097 create_blob=0 map_rc=0 out_size=4097 unmap_rc=0 adj_before=1 adj_after=0 
  reverted      huge-blob                    rc=0    RESULT huge-blob: bo_size=4096 blob_size=18446744073709551600 create_blob=0 map_rc=0 out_size=18446744073709551600 unmap_rc=-1 adj_before=1 adj_after=1 
  reverted      shareable-oversize           rc=0    RESULT shareable-oversize: bo_size=4096 blob_size=65536 flags=0x3 create_blob=0 
  reverted      large-buffer-mismatch        rc=0    RESULT large-buffer-mismatch: bo_size=4294971392 blob_size=4096 flags=0x1 create_blob=0 
  reverted      control-exact                rc=0    RESULT control-exact: bo_size=4096 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1 
  reverted      control-page-rounded         rc=0    RESULT control-page-rounded: bo_size=256 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1 
  reverted      control-map-fixed-exact      rc=0    RESULT control-map-fixed-exact: bo_size=65536 blob_size=65536 create_blob=0 map_fixed_rc=0 canary_before=0xdeadbeefcafebabe canary_after=0xdeadbeefcafebabe overwritten=0 
  reverted      control-shareable-exact      rc=0    RESULT control-shareable-exact: bo_size=4096 blob_size=4096 flags=0x3 create_blob=0 
  reverted      control-large-buffer-exact   rc=0    RESULT control-large-buffer-exact: bo_size=4294971392 blob_size=4294971392 flags=0x1 create_blob=0 
  reverted      fuzzer-input-157B            rc=0    Executed /w/harness/fuzzer-input-blob-size.bin in 2 ms 
  1.3.0         oversize-unmap               rc=1    RESULT oversize-unmap: bo_size=4096 blob_size=65536 create_blob=0 map_rc=0 out_size=65536 unmap_rc=0 adj_before=1 adj_after=0 ==8343==ERROR: AddressSanitizer: SEGV on unknown address 0x7a67dfb30004 (pc 0x5cc05ec211a0 bp 0x7ffce76f9180 sp 0x7ffce76f9140 T0) 
  1.3.0         oversize-unmap-touch         rc=1    RESULT oversize-unmap-touch: bo_size=4096 blob_size=65536 create_blob=0 map_rc=0 out_size=65536 unmap_rc=0 adj_before=1 adj_after=0 ==8353==ERROR: AddressSanitizer: SEGV on unknown address 0x7fce5405e004 (pc 0x5868327c71a0 bp 0x7fff66e88f60 sp 0x7fff66e88f20 T0) 
  1.3.0         undersize-map-fixed          rc=4    RESULT undersize-map-fixed: bo_size=65536 blob_size=4096 create_blob=0 map_fixed_rc=0 canary_before=0xdeadbeefcafebabe canary_after=0x4141414141414141 overwritten=1 
  1.3.0         unaligned-blob               rc=1    RESULT unaligned-blob: bo_size=4096 blob_size=4097 create_blob=0 map_rc=0 out_size=4097 unmap_rc=0 adj_before=1 adj_after=0 ==8372==ERROR: AddressSanitizer: SEGV on unknown address 0x7c61e17b3004 (pc 0x5a00628651a0 bp 0x7ffe5fc0ee40 sp 0x7ffe5fc0ee00 T0) 
  1.3.0         huge-blob                    rc=0    RESULT huge-blob: bo_size=4096 blob_size=18446744073709551600 create_blob=0 map_rc=0 out_size=18446744073709551600 unmap_rc=-1 adj_before=1 adj_after=1 
  1.3.0         shareable-oversize           rc=0    RESULT shareable-oversize: bo_size=4096 blob_size=65536 flags=0x3 create_blob=0 
  1.3.0         large-buffer-mismatch        rc=0    RESULT large-buffer-mismatch: bo_size=4294971392 blob_size=4096 flags=0x1 create_blob=0 
  1.3.0         control-exact                rc=0    RESULT control-exact: bo_size=4096 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1 
  1.3.0         control-page-rounded         rc=0    RESULT control-page-rounded: bo_size=256 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1 
  1.3.0         control-map-fixed-exact      rc=0    RESULT control-map-fixed-exact: bo_size=65536 blob_size=65536 create_blob=0 map_fixed_rc=0 canary_before=0xdeadbeefcafebabe canary_after=0xdeadbeefcafebabe overwritten=0 
  1.3.0         control-shareable-exact      rc=0    RESULT control-shareable-exact: bo_size=4096 blob_size=4096 flags=0x3 create_blob=0 
  1.3.0         control-large-buffer-exact   rc=0    RESULT control-large-buffer-exact: bo_size=4294971392 blob_size=4294971392 flags=0x1 create_blob=0 
  1.3.0         fuzzer-input-157B            rc=1    ==8454==ERROR: AddressSanitizer: SEGV on unknown address 0x757cd3a3e004 (pc 0x5db641aa39a0 bp 0x7fff8a2acba0 sp 0x7fff8a2acb60 T0) 
  1.3.0-patched oversize-unmap               rc=0    RESULT oversize-unmap: bo_size=4096 blob_size=65536 create_blob=-22 
  1.3.0-patched oversize-unmap-touch         rc=0    RESULT oversize-unmap-touch: bo_size=4096 blob_size=65536 create_blob=-22 
  1.3.0-patched undersize-map-fixed          rc=0    RESULT undersize-map-fixed: bo_size=65536 blob_size=4096 create_blob=-22 canary=0xdeadbeefcafebabe 
  1.3.0-patched unaligned-blob               rc=0    RESULT unaligned-blob: bo_size=4096 blob_size=4097 create_blob=-22 
  1.3.0-patched huge-blob                    rc=0    RESULT huge-blob: bo_size=4096 blob_size=18446744073709551600 create_blob=-22 
  1.3.0-patched shareable-oversize           rc=0    RESULT shareable-oversize: bo_size=4096 blob_size=65536 flags=0x3 create_blob=-22 
  1.3.0-patched large-buffer-mismatch        rc=0    RESULT large-buffer-mismatch: bo_size=4294971392 blob_size=4096 flags=0x1 create_blob=-22 
  1.3.0-patched control-exact                rc=0    RESULT control-exact: bo_size=4096 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1 
  1.3.0-patched control-page-rounded         rc=0    RESULT control-page-rounded: bo_size=256 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1 
  1.3.0-patched control-map-fixed-exact      rc=0    RESULT control-map-fixed-exact: bo_size=65536 blob_size=65536 create_blob=0 map_fixed_rc=0 canary_before=0xdeadbeefcafebabe canary_after=0xdeadbeefcafebabe overwritten=0 
  1.3.0-patched control-shareable-exact      rc=0    RESULT control-shareable-exact: bo_size=4096 blob_size=4096 flags=0x3 create_blob=0 
  1.3.0-patched control-large-buffer-exact   rc=0    RESULT control-large-buffer-exact: bo_size=4294971392 blob_size=4294971392 flags=0x1 create_blob=0 
  1.3.0-patched fuzzer-input-157B            rc=0    Executed /w/harness/fuzzer-input-blob-size.bin in 2 ms 

=== leak check: LeakSanitizer on, blobs the fix rejects (control: an accepted blob)
  main          oversize-unmap           rc=3   bo_size=4096 blob_size=65536 create_blob=0 map_rc=0 out_size=65536 unmap_rc=0 adj_before=1 adj_after=0 | no leak reported | amdgpu_object_create in leak stacks: 0
  main          shareable-oversize       rc=0   bo_size=4096 blob_size=65536 flags=0x3 create_blob=0 | no leak reported | amdgpu_object_create in leak stacks: 0
  main          control-exact            rc=0   bo_size=4096 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1 | no leak reported | amdgpu_object_create in leak stacks: 0
  patched       oversize-unmap           rc=0   bo_size=4096 blob_size=65536 create_blob=-22 | no leak reported | amdgpu_object_create in leak stacks: 0
  patched       shareable-oversize       rc=0   bo_size=4096 blob_size=65536 flags=0x3 create_blob=-22 | no leak reported | amdgpu_object_create in leak stacks: 0
  patched       control-exact            rc=0   bo_size=4096 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1 | no leak reported | amdgpu_object_create in leak stacks: 0
  draft-no-free oversize-unmap           rc=1    | SUMMARY: AddressSanitizer: 40 byte(s) leaked in 1 allocation(s). | amdgpu_object_create in leak stacks: 1
  draft-no-free shareable-oversize       rc=1    | SUMMARY: AddressSanitizer: 40 byte(s) leaked in 1 allocation(s). | amdgpu_object_create in leak stacks: 1
  draft-no-free control-exact            rc=0   bo_size=4096 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1 | no leak reported | amdgpu_object_create in leak stacks: 0
  1.3.0-patched oversize-unmap           rc=0   bo_size=4096 blob_size=65536 create_blob=-22 | no leak reported | amdgpu_object_create in leak stacks: 0
  1.3.0-patched shareable-oversize       rc=0   bo_size=4096 blob_size=65536 flags=0x3 create_blob=-22 | no leak reported | amdgpu_object_create in leak stacks: 0
  1.3.0-patched control-exact            rc=0   bo_size=4096 blob_size=4096 create_blob=0 map_rc=0 out_size=4096 unmap_rc=0 adj_before=1 adj_after=1 | no leak reported | amdgpu_object_create in leak stacks: 0

=== strace: mappings of the GPU device fd and what happens to them
--- main oversize-unmap
    mmap(NULL, 4096, PROT_READ|PROT_WRITE, MAP_SHARED, 6, 0) = 0x7fd7d2f51000
    mmap(NULL, 4096, PROT_READ|PROT_WRITE, MAP_SHARED, 7, 0) = 0x7fd7d2f50000
    munmap(0x7fd7d2f50000, 65536)     = 0
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    munmap(0x7fd7d2f51000, 4096)      = 0
    +++ exited with 3 +++
--- main undersize-map-fixed
    mmap(NULL, 4096, PROT_READ|PROT_WRITE, MAP_SHARED, 6, 0) = 0x776ef130f000
    mmap(0x776ef117b000, 65536, PROT_READ|PROT_WRITE, MAP_SHARED|MAP_FIXED, 7, 0) = 0x776ef117b000
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    munmap(0x776ef130f000, 4096)      = 0
    munmap(0x776ef117b000, 131072)    = 0
    +++ exited with 4 +++
--- patched oversize-unmap
    mmap(NULL, 4096, PROT_READ|PROT_WRITE, MAP_SHARED, 6, 0) = 0x7582530b2000
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    munmap(0x7582530b2000, 4096)      = 0
    +++ exited with 0 +++
--- patched undersize-map-fixed
    mmap(NULL, 4096, PROT_READ|PROT_WRITE, MAP_SHARED, 6, 0) = 0x7e0244e92000
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    munmap(0x7e0244e92000, 4096)      = 0
    +++ exited with 0 +++
--- reverted oversize-unmap
    mmap(NULL, 4096, PROT_READ|PROT_WRITE, MAP_SHARED, 7, 0) = 0x7cd0d1a6a000
    munmap(0x7cd0d1a6a000, 65536)     = 0
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 3 +++
--- reverted undersize-map-fixed
    mmap(0x7e9355d6e000, 65536, PROT_READ|PROT_WRITE, MAP_SHARED|MAP_FIXED, 7, 0) = 0x7e9355d6e000
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    munmap(0x7e9355d6e000, 131072)    = 0
    +++ exited with 4 +++
--- 1.3.0 oversize-unmap
    mmap(NULL, 4096, PROT_READ|PROT_WRITE, MAP_SHARED, 7, 0) = 0x70aef6fc2000
    munmap(0x70aef6fc2000, 65536)     = 0
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    --- SIGSEGV {si_signo=SIGSEGV, si_code=SEGV_MAPERR, si_addr=0x70aef6fc3004} ---
    +++ exited with 1 +++
    +++ exited with 0 +++
--- 1.3.0 undersize-map-fixed
    mmap(NULL, 4096, PROT_READ|PROT_WRITE, MAP_SHARED, 6, 0) = 0x7428ab5e9000
    mmap(0x7428ab455000, 65536, PROT_READ|PROT_WRITE, MAP_SHARED|MAP_FIXED, 7, 0) = 0x7428ab455000
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    munmap(0x7428ab5e9000, 4096)      = 0
    munmap(0x7428ab455000, 131072)    = 0
    +++ exited with 4 +++
--- 1.3.0-patched oversize-unmap
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
--- 1.3.0-patched undersize-map-fixed
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
    +++ exited with 0 +++
end=2026-12-14T18:15:58Z
```

</details>

<details><summary>Builds and tests in the CI image on main: two CI jobs and two extra -Werror builds (complete output)</summary>

```
# tree main = 8b5ac358b3cb84253f0b853c5dcf22c1633a5af2 vkr: support AHB import and prepare for export support (tree 11076d3f280ee2352fac7a7cab4513a206175fc3)
# each job runs .gitlab-ci/meson/build.sh in registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a with FDO_CI_CONCURRENT=8

# ===== debian/x86_64_build_amdgpu
$ EXTRA_OPTION='-D drm-renderers=amdgpu-experimental' .gitlab-ci/meson/build.sh
date=2026-12-14T18:15:59Z image=registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a
tree main = 8b5ac358b3cb84253f0b853c5dcf22c1633a5af2 vkr: support AHB import and prepare for export support (tree 11076d3f280ee2352fac7a7cab4513a206175fc3) job=amdgpu
+ CROSS_FILE=/cross_file-.txt
+ test -n ''
+ rm -f native.file
+ touch native.file
+ '[' -n '' ']'
+ case $CI_JOB_NAME in
+ test -f /usr/bin/time -a -f /usr/bin/strace
+ MESON_TEST_ARGS+=--wrapper=/w/ci/amdgpu-main/.gitlab-ci/meson/time-strace.sh
+ RET=0
++ pwd
+ RESULTS_DIR=/w/ci/amdgpu-main/results/build
+ rm -rf _build
+ meson_subprojects=(venus-protocol ${FORCE_FALLBACK_FOR:-})
++ comma_separated venus-protocol
++ local IFS=,
++ echo venus-protocol
++ no_werror venus-protocol
++ for i in $*
++ echo '-Dvenus-protocol:werror=false '
++ pwd
++ echo -n
++ echo -n
+ meson setup _build --native-file=native.file --wrap-mode=nofallback --force-fallback-for venus-protocol -Dvenus-protocol:werror=false -D prefix=/w/ci/amdgpu-main/install -D libdir=lib -D buildtype=debug -D c_args= -D cpp_args= -D tests=true -D render-server-worker=process -D venus=true -Dtracing=none --fatal-meson-warnings -D drm-renderers=amdgpu-experimental
Cloning into 'venus-protocol-1.1.3'...
+ /usr/bin/ninja -j8 -t compdb -x c_COMPILER_FOR_BUILD c_COMPILER_FOR_BUILD_RSP c_PCH_FOR_BUILD c_PCH_FOR_BUILD_RSP c_COMPILER c_COMPILER_RSP c_PCH c_PCH_RSP
The Meson build system
Version: 1.9.2
Source dir: /w/ci/amdgpu-main
Build dir: /w/ci/amdgpu-main/_build
Build type: native build
Project name: virglrenderer
Project version: 1.3.0
C compiler for the host machine: ccache cc (gcc 14.2.0 "cc (Debian 14.2.0-19) 14.2.0")
C linker for the host machine: cc ld.mold 2.40.1
Host machine cpu family: x86_64
Host machine cpu: x86_64
Compiler for C supports arguments -Werror=enum-int-mismatch: YES 
Compiler for C supports arguments -Werror=implicit-function-declaration: YES 
Compiler for C supports arguments -Werror=missing-prototypes: YES 
Compiler for C supports arguments -Werror=pedantic: YES 
Compiler for C supports arguments -Wmissing-prototypes: YES 
Compiler for C supports arguments -Werror=incompatible-pointer-types: YES 
Compiler for C supports arguments -Werror=int-to-pointer-cast: YES 
Compiler for C supports arguments -Werror=switch: YES 
Compiler for C supports arguments -Wno-overlength-strings: YES 
Compiler for C supports arguments -Wno-missing-field-initializers: YES 
Compiler for C supports arguments -Werror=format: YES 
Compiler for C supports arguments -fvisibility=hidden: YES 
Compiler for C supports arguments -fno-strict-aliasing: YES 
Program python3 found: YES (/usr/bin/python3)
Run-time dependency threads found: YES
Found pkg-config: YES (/usr/bin/pkg-config) 1.8.1
Run-time dependency epoxy found: YES 1.5.10
Library m found: YES
Checking for function "dlopen" : YES 
Run-time dependency libdrm found: YES 2.4.133
Run-time dependency libdrm_amdgpu found: YES 2.4.133
Has header "sys/uio.h" : YES 
Has header "dlfcn.h" : YES 
Checking for function "pthread_setaffinity_np" with dependency threads: YES 
Has header "pthread_np.h" : NO 
Has header "sys/eventfd.h" : YES 
Has header "sys/select.h" : YES 
Has header "linux/dma-buf.h" : YES 
Has header "linux/udmabuf.h" : YES 
Checking for function "bswap32" : YES 
Checking for function "bswap64" : YES 
Checking for function "clz" : YES 
Checking for function "clzll" : YES 
Checking for function "expect" : YES 
Checking for function "ffs" : YES 
Checking for function "ffsll" : YES 
Checking for function "popcount" : YES 
Checking for function "popcountll" : YES 
Checking for function "types_compatible_p" : YES 
Checking for function "unreachable" : YES 
Compiler for C supports function attribute const: YES 
Compiler for C supports function attribute flatten: YES 
Compiler for C supports function attribute format: YES 
Compiler for C supports function attribute malloc: YES 
Compiler for C supports function attribute noreturn: YES 
Compiler for C supports function attribute packed: YES 
Compiler for C supports function attribute pure: YES 
Compiler for C supports function attribute returns_nonnull: YES 
Compiler for C supports function attribute unused: YES 
Compiler for C supports function attribute warn_unused_result: YES 
Compiler for C supports function attribute weak: YES 
Compiler for C supports function attribute aligned: YES 
Checking for function "memfd_create" : YES 
Checking for function "strtok_r" : YES 
Checking for function "timespec_get" : YES 
Has header "epoxy/egl.h" with dependency epoxy: YES 
Run-time dependency gbm found: YES 25.1.0~git20250303.b6b819-1
Has header "sys/mman.h" : YES 
Has header "epoxy/glx.h" with dependency epoxy: YES 
Run-time dependency x11 found: YES 1.8.12
Header "stdlib.h" has symbol "__STDC_NO_VLA__" : NO 
Looking for a fallback subproject for the dependency venus-protocol because:
Use of fallback dependencies is forced.

Executing subproject venus-protocol 

venus-protocol| Project name: venus-protocol
venus-protocol| Project version: 1.1.3
venus-protocol| C compiler for the host machine: ccache cc (gcc 14.2.0 "cc (Debian 14.2.0-19) 14.2.0")
venus-protocol| C linker for the host machine: cc ld.mold 2.40.1
venus-protocol| Program python3 (mako) found: YES (/usr/bin/python3) modules: mako
venus-protocol| Build targets in project: 3
venus-protocol| Subproject venus-protocol finished.

Dependency venus-protocol from subproject subprojects/venus-protocol-1.1.3 found: YES 1.1.3
Configuring config.h using configuration
Program python3 (yaml) found: YES (/usr/bin/python3) modules: yaml
Configuring virgl-version.h using configuration
Run-time dependency check found: YES 0.15.2
Build targets in project: 23

virglrenderer 1.3.0

  Directories
    prefix               : /w/ci/amdgpu-main/install
    libdir               : lib

  Configuration
    c_args               : 
    vrend                : true
    egl                  : true
    glx                  : true
    gbm                  : true
    venus                : true
    drm-amdgpu           : true
    drm-asahi            : false
    drm-i915             : false
    drm-panfrost         : false
    drm-panthor          : false
    drm-msm              : false
    render server mode   : process
    render server worker : process
    video                : false
    tests                : true
    fuzzer               : false
    tracing              : none
    unstable-apis        : false

  Subprojects
    venus-protocol       : YES

  User defined options
    Native files         : native.file
    buildtype            : debug
    c_args               : 
    cpp_args             : 
    drm-renderers        : amdgpu-experimental
    force_fallback_for   : venus-protocol
    libdir               : lib
    prefix               : /w/ci/amdgpu-main/install
    render-server-worker : process
    tests                : true
    tracing              : none
    venus                : true
    venus-protocol:werror: false
    wrap_mode            : nofallback

Found ninja-1.12.1 at /usr/local/bin/ninja
+ pushd _build
/w/ci/amdgpu-main/_build /w/ci/amdgpu-main
+ meson compile -j 8
+ /usr/bin/ninja -j8 -j 8
[1/142] Generating src/venus_codegen with a custom command
[2/142] Compiling C object src/mesa/libmesa.a.p/util_bitscan.c.o
[3/142] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
[4/142] Compiling C object src/mesa/libmesa.a.p/util_os_misc.c.o
[5/142] Compiling C object src/mesa/libmesa.a.p/util_os_file.c.o
[6/142] Compiling C object src/mesa/libmesa.a.p/util_u_hash_table.c.o
[7/142] Compiling C object src/mesa/libmesa.a.p/util_u_debug.c.o
[8/142] Compiling C object src/mesa/libmesa.a.p/util_hash_table.c.o
[9/142] Compiling C object src/mesa/libmesa.a.p/util_ralloc.c.o
[10/142] Generating src/gallium/u_format_table.c with a custom command (wrapped by meson to capture output)
[11/142] Generating src/gallium/u_format_gen.h with a custom command (wrapped by meson to capture output)
[12/142] Compiling C object src/mesa/libmesa.a.p/util_u_cpu_detect.c.o
[13/142] Compiling C object src/mesa/libmesa.a.p/util_anon_file.c.o
[14/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_texture.c.o
[15/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_debug_describe.c.o
[16/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_cso_cache_cso_cache.c.o
[17/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_cso_cache_cso_hash.c.o
[18/142] Compiling C object src/gallium/libgallium.a.p/meson-generated_.._u_format_table.c.o
[19/142] Compiling C object src/mesa/libmesa.a.p/util_u_math.c.o
[20/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_format.c.o
[21/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_info.c.o
[22/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_parse.c.o
[23/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_strings.c.o
[24/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_build.c.o
[25/142] Linking static target src/mesa/libmesa.a
[26/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_scan.c.o
[27/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_dump.c.o
[28/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_iterate.c.o
[29/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_sanity.c.o
[30/142] Compiling C object vtest/libvtest.a.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[31/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_util.c.o
[32/142] Compiling C object vtest/libvtest.a.p/threadpool.c.o
[33/142] Compiling C object vtest/libvtest.a.p/util.c.o
[34/142] Compiling C object vtest/libvtest.a.p/vtest_shm.c.o
[35/142] Compiling C object tests/libvrtest.a.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[36/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_text.c.o
[37/142] Linking static target src/gallium/libgallium.a
[38/142] Compiling C object vtest/virgl_test_server.p/vtest_main.c.o
[39/142] Compiling C object server/virgl_render_server.p/main.c.o
[40/142] Compiling C object vtest/virgl_test_server.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[41/142] Compiling C object vtest/libvtest.a.p/vtest_server.c.o
[42/142] Compiling C object tests/libvrtest.a.p/testvirgl.c.o
[43/142] Compiling C object server/virgl_render_server.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[44/142] Compiling C object tests/libvrtest.a.p/testvirgl_encode.c.o
[45/142] Compiling C object server/virgl_render_server.p/render_common.c.o
[46/142] Compiling C object server/virgl_render_server.p/render_server.c.o
[47/142] Compiling C object server/virgl_render_server.p/render_context.c.o
[48/142] Linking static target tests/libvrtest.a
[49/142] Compiling C object server/virgl_render_server.p/render_socket.c.o
[50/142] Compiling C object server/virgl_render_server.p/render_state.c.o
[51/142] Compiling C object server/virgl_render_server.p/render_worker.c.o
[52/142] Compiling C object vtest/libvtest.a.p/vtest_renderer.c.o
[53/142] Linking static target vtest/libvtest.a
[54/142] Compiling C object server/virgl_render_server.p/render_client.c.o
[55/142] Compiling C object tests/test_virgl_init.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[56/142] Compiling C object tests/test_virgl_fence.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[57/142] Compiling C object tests/test_virgl_resource.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[58/142] Compiling C object tests/test_virgl_transfer.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[59/142] Compiling C object tests/test_virgl_cmd.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[60/142] Compiling C object tests/test_virgl_fence.p/test_virgl_fence.c.o
[61/142] Compiling C object tests/test_virgl_resource.p/test_virgl_resource.c.o
[62/142] Compiling C object tests/test_virgl_cursor.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[63/142] Compiling C object tests/test_virgl_init.p/test_virgl_init.c.o
[64/142] Compiling C object tests/test_virgl_strbuf.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[65/142] Compiling C object tests/test_virgl_gbm_resources.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[66/142] Compiling C object tests/test_virgl_transfer.p/test_virgl_transfer.c.o
[67/142] Compiling C object tests/test_fuzzer_formats.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[68/142] Compiling C object tests/test_virgl_cursor.p/test_virgl_cursor.c.o
[69/142] Compiling C object tests/test_virgl_strbuf.p/test_virgl_strbuf.c.o
[70/142] Compiling C object tests/test_virgl_cmd.p/test_virgl_cmd.c.o
[71/142] Compiling C object tests/test_virgl_gbm_resources.p/test_virgl_gbm_resources.c.o
[72/142] Compiling C object tests/test_fuzzer_formats.p/test_fuzzer_formats.c.o
[73/142] Generating subprojects/venus-protocol-1.1.3/vn_protocol_renderer with a custom command
[74/142] Compiling C object src/libvirgl.a.p/virgl_iov.c.o
[75/142] Compiling C object src/libvirgl.a.p/meson-generated_.._gallium_u_format_table.c.o
[76/142] Compiling C object src/libvirgl.a.p/virgl_resource.c.o
[77/142] Compiling C object src/libvirgl.a.p/virgl_util.c.o
[78/142] Compiling C object src/libvirgl.a.p/virgl_context.c.o
[79/142] Compiling C object src/libvirgl.a.p/virgl_fence.c.o
[80/142] Compiling C object src/libvirgl.a.p/vrend_vrend_object.c.o
[81/142] Compiling C object src/libvirgl.a.p/vrend_vrend_tweaks.c.o
[82/142] Compiling C object src/libvirgl.a.p/vrend_vrend_debug.c.o
[83/142] Compiling C object src/libvirgl.a.p/vrend_vrend_formats.c.o
[84/142] Compiling C object src/libvirgl.a.p/vrend_vrend_blitter.c.o
[85/142] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys.c.o
[86/142] Compiling C object src/libvirgl.a.p/vrend_vrend_decode.c.o
[87/142] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_gbm.c.o
[88/142] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_egl.c.o
[89/142] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_glx.c.o
[90/142] Compiling C object src/libvirgl.a.p/vrend_vrend_venus_interop.c.o
[91/142] Compiling C object src/libvirgl.a.p/venus_vkr_allocator.c.o
[92/142] Compiling C object src/libvirgl.a.p/venus_vkr_acceleration_structure.c.o
[93/142] Compiling C object src/libvirgl.a.p/venus_vkr_buffer.c.o
[94/142] Compiling C object src/libvirgl.a.p/venus_vkr_common.c.o
[95/142] Compiling C object src/libvirgl.a.p/venus_vkr_cs.c.o
[96/142] Compiling C object src/libvirgl.a.p/vrend_vrend_shader.c.o
[97/142] Compiling C object src/libvirgl.a.p/venus_vkr_descriptor_heap.c.o
[98/142] Compiling C object src/libvirgl.a.p/venus_vkr_descriptor_set.c.o
[99/142] Compiling C object src/libvirgl.a.p/venus_vkr_host_copy.c.o
[100/142] Compiling C object src/libvirgl.a.p/venus_vkr_device_memory.c.o
[101/142] Compiling C object src/libvirgl.a.p/venus_vkr_command_buffer.c.o
[102/142] Compiling C object src/libvirgl.a.p/venus_vkr_image.c.o
[103/142] Compiling C object src/libvirgl.a.p/venus_vkr_library.c.o
[104/142] Compiling C object src/libvirgl.a.p/vrend_vrend_renderer.c.o
[105/142] Compiling C object src/libvirgl.a.p/venus_vkr_instance.c.o
[106/142] Compiling C object src/libvirgl.a.p/venus_vkr_query_pool.c.o
[107/142] Compiling C object src/libvirgl.a.p/venus_vkr_renderer.c.o
[108/142] Compiling C object src/libvirgl.a.p/venus_vkr_render_pass.c.o
[109/142] Compiling C object src/libvirgl.a.p/venus_vkr_pipeline.c.o
[110/142] Compiling C object src/libvirgl.a.p/venus_vkr_queue.c.o
[111/142] Compiling C object src/libvirgl.a.p/drm_drm_context.c.o
[112/142] Compiling C object src/libvirgl.a.p/drm_drm_renderer.c.o
[113/142] Compiling C object src/libvirgl.a.p/drm_drm_fence.c.o
[114/142] Compiling C object src/libvirgl.a.p/drm_drm_util.c.o
[115/142] Compiling C object src/libvirgl.a.p/proxy_proxy_client.c.o
[116/142] Compiling C object src/libvirgl.a.p/proxy_proxy_common.c.o
[117/142] Compiling C object src/libvirgl.a.p/proxy_proxy_renderer.c.o
[118/142] Compiling C object src/libvirgl.a.p/proxy_proxy_context.c.o
[119/142] Compiling C object src/libvirgl.a.p/drm_amdgpu_amdgpu_renderer.c.o
[120/142] Compiling C object src/libvirgl.a.p/proxy_proxy_server.c.o
[121/142] Compiling C object src/libvirglrenderer.so.1.11.0.p/meson-generated_.._gallium_u_format_table.c.o
[122/142] Compiling C object src/libvirgl.a.p/proxy_proxy_socket.c.o
[123/142] Compiling C object src/libvirgl.a.p/venus_vkr_device.c.o
[124/142] Compiling C object src/libvirglrenderer.so.1.11.0.p/virglrenderer.c.o
[125/142] Compiling C object src/libvirgl.a.p/venus_vkr_physical_device.c.o
[126/142] Compiling C object src/libvirgl.a.p/venus_vkr_context.c.o
[127/142] Compiling C object src/libvirgl.a.p/venus_vkr_transport.c.o
[128/142] Compiling C object src/libvirgl.a.p/venus_vkr_ring.c.o
[129/142] Linking static target src/libvirgl.a
[130/142] Linking target src/libvirglrenderer.so.1.11.0
[131/142] Generating symbol file src/libvirglrenderer.so.1.11.0.p/libvirglrenderer.so.1.11.0.symbols
[132/142] Linking target tests/test_virgl_transfer
[133/142] Linking target tests/test_virgl_init
[134/142] Linking target tests/test_virgl_cmd
[135/142] Linking target vtest/virgl_test_server
[136/142] Linking target tests/test_virgl_cursor
[137/142] Linking target tests/test_virgl_resource
[138/142] Linking target tests/test_virgl_fence
[139/142] Linking target tests/test_virgl_gbm_resources
[140/142] Linking target tests/test_virgl_strbuf
[141/142] Linking target server/virgl_render_server
[142/142] Linking target tests/test_fuzzer_formats
INFO: autodetecting backend as ninja
INFO: calculating backend command to run: /usr/local/bin/ninja -j 8
+ meson install
+ /usr/bin/ninja -j8 -C /w/ci/amdgpu-main/_build
ninja: Entering directory `/w/ci/amdgpu-main/_build'
[1/37] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
Installing src/libvirglrenderer.so.1.11.0 to /w/ci/amdgpu-main/install/lib
Installing vtest/virgl_test_server to /w/ci/amdgpu-main/install/bin
Installing server/virgl_render_server to /w/ci/amdgpu-main/install/libexec
Installing /w/ci/amdgpu-main/src/virglrenderer.h to /w/ci/amdgpu-main/install/include/virgl
Installing /w/ci/amdgpu-main/_build/meson-private/virglrenderer.pc to /w/ci/amdgpu-main/install/lib/pkgconfig
Installing /w/ci/amdgpu-main/_build/src/virgl-version.h to /w/ci/amdgpu-main/install/include/virgl
Installing symlink pointing to libvirglrenderer.so.1.11.0 to /w/ci/amdgpu-main/install/lib/libvirglrenderer.so.1
Installing symlink pointing to libvirglrenderer.so.1 to /w/ci/amdgpu-main/install/lib/libvirglrenderer.so
+ '[' -n '' ']'
+ popd
/w/ci/amdgpu-main
+ exit 0
meson-log warning lines: 2
JOB amdgpu tree main rc=0 end=2026-12-14T18:16:08Z

# ===== mesa check meson
$ EXTRA_OPTION='-D werror=true' TEST_SUITE=make-check-meson CC=clang-19 .gitlab-ci/meson/build.sh
date=2026-12-14T18:16:08Z image=registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a
tree main = 8b5ac358b3cb84253f0b853c5dcf22c1633a5af2 vkr: support AHB import and prepare for export support (tree 11076d3f280ee2352fac7a7cab4513a206175fc3) job=check-meson
+ CROSS_FILE=/cross_file-.txt
+ test -n 19
+ LLVM_CONFIG=llvm-config-19
++ which llvm-config-19
+ echo -e '[binaries]\nllvm-config = '\''/usr/bin/llvm-config-19'\'''
+ '[' -n '' ']'
+ llvm-config-19 --version
19.1.7
+ '[' -n '' ']'
+ case $CI_JOB_NAME in
+ test -f /usr/bin/time -a -f /usr/bin/strace
+ MESON_TEST_ARGS+=--wrapper=/w/ci/check-meson-main/.gitlab-ci/meson/time-strace.sh
+ RET=0
++ pwd
+ RESULTS_DIR=/w/ci/check-meson-main/results/make-check-meson
+ rm -rf _build
+ meson_subprojects=(venus-protocol ${FORCE_FALLBACK_FOR:-})
++ comma_separated venus-protocol
++ local IFS=,
++ echo venus-protocol
++ no_werror venus-protocol
++ for i in $*
++ echo '-Dvenus-protocol:werror=false '
++ pwd
++ echo -n
++ echo -n
+ meson setup _build --native-file=native.file --wrap-mode=nofallback --force-fallback-for venus-protocol -Dvenus-protocol:werror=false -D prefix=/w/ci/check-meson-main/install -D libdir=lib -D buildtype=debug -D c_args= -D cpp_args= -D tests=true -D render-server-worker=process -D venus=true -Dtracing=none --fatal-meson-warnings -D werror=true
Cloning into 'venus-protocol-1.1.3'...
+ /usr/bin/ninja -j8 -t compdb -x c_COMPILER_FOR_BUILD c_COMPILER_FOR_BUILD_RSP c_PCH_FOR_BUILD c_PCH_FOR_BUILD_RSP c_COMPILER c_COMPILER_RSP c_PCH c_PCH_RSP
The Meson build system
Version: 1.9.2
Source dir: /w/ci/check-meson-main
Build dir: /w/ci/check-meson-main/_build
Build type: native build
Project name: virglrenderer
Project version: 1.3.0
C compiler for the host machine: clang-19 (clang 19.1.7 "Debian clang version 19.1.7 (3+b1)")
C linker for the host machine: clang-19 ld.mold 2.40.1
Host machine cpu family: x86_64
Host machine cpu: x86_64
Compiler for C supports arguments -Werror=enum-int-mismatch: NO 
Compiler for C supports arguments -Werror=implicit-function-declaration: YES 
Compiler for C supports arguments -Werror=missing-prototypes: YES 
Compiler for C supports arguments -Werror=pedantic: YES 
Compiler for C supports arguments -Wmissing-prototypes: YES 
Compiler for C supports arguments -Werror=incompatible-pointer-types: YES 
Compiler for C supports arguments -Werror=int-to-pointer-cast: YES 
Compiler for C supports arguments -Werror=switch: YES 
Compiler for C supports arguments -Wno-overlength-strings: YES 
Compiler for C supports arguments -Wno-missing-field-initializers: YES 
Compiler for C supports arguments -Werror=format: YES 
Compiler for C supports arguments -fvisibility=hidden: YES 
Compiler for C supports arguments -fno-strict-aliasing: YES 
Program python3 found: YES (/usr/bin/python3)
Run-time dependency threads found: YES
Found pkg-config: YES (/usr/bin/pkg-config) 1.8.1
Run-time dependency epoxy found: YES 1.5.10
Library m found: YES
Checking for function "dlopen" : YES 
Run-time dependency libdrm found: YES 2.4.133
Run-time dependency libdrm_amdgpu found: YES 2.4.133
Has header "sys/uio.h" : YES 
Has header "dlfcn.h" : YES 
Checking for function "pthread_setaffinity_np" with dependency threads: YES 
Has header "pthread_np.h" : NO 
Has header "sys/eventfd.h" : YES 
Has header "sys/select.h" : YES 
Has header "linux/dma-buf.h" : YES 
Has header "linux/udmabuf.h" : YES 
Checking for function "bswap32" : YES 
Checking for function "bswap64" : YES 
Checking for function "clz" : YES 
Checking for function "clzll" : YES 
Checking for function "expect" : YES 
Checking for function "ffs" : YES 
Checking for function "ffsll" : YES 
Checking for function "popcount" : YES 
Checking for function "popcountll" : YES 
Checking for function "types_compatible_p" : YES 
Checking for function "unreachable" : YES 
Compiler for C supports function attribute const: YES 
Compiler for C supports function attribute flatten: YES 
Compiler for C supports function attribute format: YES 
Compiler for C supports function attribute malloc: YES 
Compiler for C supports function attribute noreturn: YES 
Compiler for C supports function attribute packed: YES 
Compiler for C supports function attribute pure: YES 
Compiler for C supports function attribute returns_nonnull: YES 
Compiler for C supports function attribute unused: YES 
Compiler for C supports function attribute warn_unused_result: YES 
Compiler for C supports function attribute weak: YES 
Compiler for C supports function attribute aligned: YES 
Checking for function "memfd_create" : YES 
Checking for function "strtok_r" : YES 
Checking for function "timespec_get" : YES 
Has header "epoxy/egl.h" with dependency epoxy: YES 
Run-time dependency gbm found: YES 25.1.0~git20250303.b6b819-1
Has header "sys/mman.h" : YES 
Has header "epoxy/glx.h" with dependency epoxy: YES 
Run-time dependency x11 found: YES 1.8.12
Header "stdlib.h" has symbol "__STDC_NO_VLA__" : NO 
Looking for a fallback subproject for the dependency venus-protocol because:
Use of fallback dependencies is forced.

Executing subproject venus-protocol 

venus-protocol| Project name: venus-protocol
venus-protocol| Project version: 1.1.3
venus-protocol| C compiler for the host machine: clang-19 (clang 19.1.7 "Debian clang version 19.1.7 (3+b1)")
venus-protocol| C linker for the host machine: clang-19 ld.mold 2.40.1
venus-protocol| Program python3 (mako) found: YES (/usr/bin/python3) modules: mako
venus-protocol| Build targets in project: 3
venus-protocol| Subproject venus-protocol finished.

Dependency venus-protocol from subproject subprojects/venus-protocol-1.1.3 found: YES 1.1.3
Configuring config.h using configuration
Program python3 (yaml) found: YES (/usr/bin/python3) modules: yaml
Configuring virgl-version.h using configuration
Run-time dependency check found: YES 0.15.2
Build targets in project: 23

virglrenderer 1.3.0

  Directories
    prefix               : /w/ci/check-meson-main/install
    libdir               : lib

  Configuration
    c_args               : 
    vrend                : true
    egl                  : true
    glx                  : true
    gbm                  : true
    venus                : true
    drm-amdgpu           : false
    drm-asahi            : false
    drm-i915             : false
    drm-panfrost         : false
    drm-panthor          : false
    drm-msm              : false
    render server mode   : process
    render server worker : process
    video                : false
    tests                : true
    fuzzer               : false
    tracing              : none
    unstable-apis        : false

  Subprojects
    venus-protocol       : YES

  User defined options
    Native files         : native.file
    buildtype            : debug
    c_args               : 
    cpp_args             : 
    force_fallback_for   : venus-protocol
    libdir               : lib
    prefix               : /w/ci/check-meson-main/install
    render-server-worker : process
    tests                : true
    tracing              : none
    venus                : true
    venus-protocol:werror: false
    werror               : true
    wrap_mode            : nofallback

Found ninja-1.12.1 at /usr/local/bin/ninja
+ pushd _build
/w/ci/check-meson-main/_build /w/ci/check-meson-main
+ meson compile -j 8
+ /usr/bin/ninja -j8 -j 8
[1/137] Generating src/venus_codegen with a custom command
[2/137] Compiling C object src/mesa/libmesa.a.p/util_bitscan.c.o
[3/137] Compiling C object src/mesa/libmesa.a.p/util_os_misc.c.o
[4/137] Compiling C object src/mesa/libmesa.a.p/util_os_file.c.o
[5/137] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
[6/137] Compiling C object src/mesa/libmesa.a.p/util_hash_table.c.o
[7/137] Compiling C object src/mesa/libmesa.a.p/util_u_debug.c.o
[8/137] Compiling C object src/mesa/libmesa.a.p/util_u_hash_table.c.o
[9/137] Compiling C object src/mesa/libmesa.a.p/util_u_cpu_detect.c.o
[10/137] Compiling C object src/mesa/libmesa.a.p/util_anon_file.c.o
[11/137] Compiling C object src/mesa/libmesa.a.p/util_ralloc.c.o
[12/137] Compiling C object src/mesa/libmesa.a.p/util_u_math.c.o
[13/137] Linking static target src/mesa/libmesa.a
[14/137] Generating src/gallium/u_format_gen.h with a custom command (wrapped by meson to capture output)
[15/137] Generating src/gallium/u_format_table.c with a custom command (wrapped by meson to capture output)
[16/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_texture.c.o
[17/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_cso_cache_cso_hash.c.o
[18/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_debug_describe.c.o
[19/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_cso_cache_cso_cache.c.o
[20/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_format.c.o
[21/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_parse.c.o
[22/137] Compiling C object src/gallium/libgallium.a.p/meson-generated_.._u_format_table.c.o
[23/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_dump.c.o
[24/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_scan.c.o
[25/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_info.c.o
[26/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_build.c.o
[27/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_strings.c.o
[28/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_util.c.o
[29/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_iterate.c.o
[30/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_sanity.c.o
[31/137] Compiling C object vtest/libvtest.a.p/threadpool.c.o
[32/137] Compiling C object vtest/libvtest.a.p/util.c.o
[33/137] Compiling C object vtest/libvtest.a.p/vtest_shm.c.o
[34/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_text.c.o
[35/137] Linking static target src/gallium/libgallium.a
[36/137] Compiling C object tests/libvrtest.a.p/testvirgl.c.o
[37/137] Compiling C object vtest/libvtest.a.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[38/137] Compiling C object tests/libvrtest.a.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[39/137] Compiling C object vtest/virgl_test_server.p/vtest_main.c.o
[40/137] Compiling C object vtest/libvtest.a.p/vtest_server.c.o
[41/137] Compiling C object server/virgl_render_server.p/main.c.o
[42/137] Compiling C object server/virgl_render_server.p/render_common.c.o
[43/137] Compiling C object tests/libvrtest.a.p/testvirgl_encode.c.o
[44/137] Compiling C object vtest/libvtest.a.p/vtest_renderer.c.o
[45/137] Linking static target vtest/libvtest.a
[46/137] Compiling C object server/virgl_render_server.p/render_server.c.o
[47/137] Compiling C object server/virgl_render_server.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[48/137] Compiling C object server/virgl_render_server.p/render_client.c.o
[49/137] Compiling C object vtest/virgl_test_server.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[50/137] Compiling C object server/virgl_render_server.p/render_socket.c.o
[51/137] Compiling C object server/virgl_render_server.p/render_context.c.o
[52/137] Linking static target tests/libvrtest.a
[53/137] Compiling C object server/virgl_render_server.p/render_state.c.o
[54/137] Compiling C object server/virgl_render_server.p/render_worker.c.o
[55/137] Compiling C object tests/test_virgl_resource.p/test_virgl_resource.c.o
[56/137] Compiling C object tests/test_virgl_fence.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[57/137] Compiling C object tests/test_virgl_init.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[58/137] Compiling C object tests/test_virgl_fence.p/test_virgl_fence.c.o
[59/137] Compiling C object tests/test_virgl_init.p/test_virgl_init.c.o
[60/137] Compiling C object tests/test_virgl_resource.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[61/137] Compiling C object tests/test_virgl_transfer.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[62/137] Compiling C object tests/test_virgl_transfer.p/test_virgl_transfer.c.o
[63/137] Compiling C object tests/test_virgl_cmd.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[64/137] Compiling C object tests/test_virgl_cursor.p/test_virgl_cursor.c.o
[65/137] Compiling C object tests/test_virgl_cursor.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[66/137] Compiling C object tests/test_virgl_strbuf.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[67/137] Compiling C object tests/test_virgl_cmd.p/test_virgl_cmd.c.o
[68/137] Compiling C object tests/test_virgl_strbuf.p/test_virgl_strbuf.c.o
[69/137] Compiling C object tests/test_fuzzer_formats.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[70/137] Compiling C object tests/test_virgl_gbm_resources.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[71/137] Compiling C object tests/test_virgl_gbm_resources.p/test_virgl_gbm_resources.c.o
[72/137] Compiling C object tests/test_fuzzer_formats.p/test_fuzzer_formats.c.o
[73/137] Generating subprojects/venus-protocol-1.1.3/vn_protocol_renderer with a custom command
[74/137] Compiling C object src/libvirgl.a.p/virgl_iov.c.o
[75/137] Compiling C object src/libvirgl.a.p/virgl_resource.c.o
[76/137] Compiling C object src/libvirgl.a.p/virgl_context.c.o
[77/137] Compiling C object src/libvirgl.a.p/virgl_util.c.o
[78/137] Compiling C object src/libvirgl.a.p/virgl_fence.c.o
[79/137] Compiling C object src/libvirgl.a.p/vrend_vrend_object.c.o
[80/137] Compiling C object src/libvirgl.a.p/meson-generated_.._gallium_u_format_table.c.o
[81/137] Compiling C object src/libvirgl.a.p/vrend_vrend_tweaks.c.o
[82/137] Compiling C object src/libvirgl.a.p/vrend_vrend_debug.c.o
[83/137] Compiling C object src/libvirgl.a.p/vrend_vrend_blitter.c.o
[84/137] Compiling C object src/libvirgl.a.p/vrend_vrend_decode.c.o
[85/137] Compiling C object src/libvirgl.a.p/vrend_vrend_formats.c.o
[86/137] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys.c.o
[87/137] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_gbm.c.o
[88/137] Compiling C object src/libvirgl.a.p/venus_vkr_allocator.c.o
[89/137] Compiling C object src/libvirgl.a.p/vrend_vrend_venus_interop.c.o
[90/137] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_egl.c.o
[91/137] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_glx.c.o
[92/137] Compiling C object src/libvirgl.a.p/vrend_vrend_shader.c.o
[93/137] Compiling C object src/libvirgl.a.p/venus_vkr_acceleration_structure.c.o
[94/137] Compiling C object src/libvirgl.a.p/venus_vkr_buffer.c.o
[95/137] Compiling C object src/libvirgl.a.p/venus_vkr_cs.c.o
[96/137] Compiling C object src/libvirgl.a.p/venus_vkr_common.c.o
[97/137] Compiling C object src/libvirgl.a.p/venus_vkr_command_buffer.c.o
[98/137] Compiling C object src/libvirgl.a.p/vrend_vrend_renderer.c.o
[99/137] Compiling C object src/libvirgl.a.p/venus_vkr_descriptor_set.c.o
[100/137] Compiling C object src/libvirgl.a.p/venus_vkr_descriptor_heap.c.o
[101/137] Compiling C object src/libvirgl.a.p/venus_vkr_host_copy.c.o
[102/137] Compiling C object src/libvirgl.a.p/venus_vkr_library.c.o
[103/137] Compiling C object src/libvirgl.a.p/venus_vkr_device_memory.c.o
[104/137] Compiling C object src/libvirgl.a.p/venus_vkr_device.c.o
[105/137] Compiling C object src/libvirgl.a.p/venus_vkr_instance.c.o
[106/137] Compiling C object src/libvirgl.a.p/venus_vkr_image.c.o
[107/137] Compiling C object src/libvirgl.a.p/venus_vkr_query_pool.c.o
[108/137] Compiling C object src/libvirgl.a.p/venus_vkr_pipeline.c.o
[109/137] Compiling C object src/libvirgl.a.p/venus_vkr_queue.c.o
[110/137] Compiling C object src/libvirgl.a.p/venus_vkr_renderer.c.o
[111/137] Compiling C object src/libvirgl.a.p/proxy_proxy_common.c.o
[112/137] Compiling C object src/libvirgl.a.p/proxy_proxy_client.c.o
[113/137] Compiling C object src/libvirgl.a.p/venus_vkr_physical_device.c.o
[114/137] Compiling C object src/libvirgl.a.p/venus_vkr_render_pass.c.o
[115/137] Compiling C object src/libvirgl.a.p/proxy_proxy_renderer.c.o
[116/137] Compiling C object src/libvirgl.a.p/proxy_proxy_server.c.o
[117/137] Compiling C object src/libvirgl.a.p/proxy_proxy_context.c.o
[118/137] Compiling C object src/libvirgl.a.p/proxy_proxy_socket.c.o
[119/137] Compiling C object src/libvirglrenderer.so.1.11.0.p/meson-generated_.._gallium_u_format_table.c.o
[120/137] Compiling C object src/libvirglrenderer.so.1.11.0.p/virglrenderer.c.o
[121/137] Compiling C object src/libvirgl.a.p/venus_vkr_context.c.o
[122/137] Compiling C object src/libvirgl.a.p/venus_vkr_ring.c.o
[123/137] Compiling C object src/libvirgl.a.p/venus_vkr_transport.c.o
[124/137] Linking static target src/libvirgl.a
[125/137] Linking target src/libvirglrenderer.so.1.11.0
[126/137] Generating symbol file src/libvirglrenderer.so.1.11.0.p/libvirglrenderer.so.1.11.0.symbols
[127/137] Linking target tests/test_virgl_resource
[128/137] Linking target tests/test_virgl_cursor
[129/137] Linking target tests/test_virgl_cmd
[130/137] Linking target tests/test_virgl_fence
[131/137] Linking target tests/test_virgl_transfer
[132/137] Linking target server/virgl_render_server
[133/137] Linking target tests/test_virgl_init
[134/137] Linking target vtest/virgl_test_server
[135/137] Linking target tests/test_virgl_strbuf
[136/137] Linking target tests/test_fuzzer_formats
[137/137] Linking target tests/test_virgl_gbm_resources
INFO: autodetecting backend as ninja
INFO: calculating backend command to run: /usr/local/bin/ninja -j 8
+ meson install
+ /usr/bin/ninja -j8 -C /w/ci/check-meson-main/_build
ninja: Entering directory `/w/ci/check-meson-main/_build'
[1/37] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
Installing src/libvirglrenderer.so.1.11.0 to /w/ci/check-meson-main/install/lib
Installing vtest/virgl_test_server to /w/ci/check-meson-main/install/bin
Installing server/virgl_render_server to /w/ci/check-meson-main/install/libexec
Installing /w/ci/check-meson-main/src/virglrenderer.h to /w/ci/check-meson-main/install/include/virgl
Installing /w/ci/check-meson-main/_build/meson-private/virglrenderer.pc to /w/ci/check-meson-main/install/lib/pkgconfig
Installing /w/ci/check-meson-main/_build/src/virgl-version.h to /w/ci/check-meson-main/install/include/virgl
Installing symlink pointing to libvirglrenderer.so.1.11.0 to /w/ci/check-meson-main/install/lib/libvirglrenderer.so.1
Installing symlink pointing to libvirglrenderer.so.1 to /w/ci/check-meson-main/install/lib/libvirglrenderer.so
+ '[' -n make-check-meson ']'
+ VRENDTEST_USE_EGL_SURFACELESS=1
+ meson test --num-processes 8
+ /usr/bin/ninja -j8 -C /w/ci/check-meson-main/_build meson-test-prereq
ninja: Entering directory `/w/ci/check-meson-main/_build'
[1/34] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
1/9 virglrenderer:test_virgl_strbuf        OK              0.01s
2/9 virglrenderer:test_virgl_fence         OK              0.53s
3/9 virglrenderer:test_virgl_cursor        OK              1.09s
4/9 virglrenderer:test_virgl_init          OK              2.80s
5/9 virglrenderer:test_virgl_cmd           OK              3.37s
6/9 virglrenderer:test_virgl_resource      OK              7.83s
7/9 virglrenderer:test_virgl_transfer      OK             10.66s
8/9 virglrenderer:test_virgl_gbm_resources OK              0.04s
9/9 virglrenderer:test_fuzzer_formats      OK              0.01s

Ok:                9   
Fail:              0   

Full log written to /w/ci/check-meson-main/_build/meson-logs/testlog.txt
+ mkdir -p /w/ci/check-meson-main/results/make-check-meson
+ mv -f meson-logs/testlog.txt /w/ci/check-meson-main/results/make-check-meson/
+ popd
/w/ci/check-meson-main
+ exit 0
Ok:                9   
Fail:              0   
meson-log warning lines: 0
JOB check-meson tree main rc=0 end=2026-12-14T18:16:26Z

# ===== amdgpu renderer with -Werror, then meson test (not a CI job)
$ EXTRA_OPTION='-D werror=true -D drm-renderers=amdgpu-experimental' TEST_SUITE=make-check-amdgpu CC=clang-19 .gitlab-ci/meson/build.sh
date=2026-12-14T18:16:26Z image=registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a
tree main = 8b5ac358b3cb84253f0b853c5dcf22c1633a5af2 vkr: support AHB import and prepare for export support (tree 11076d3f280ee2352fac7a7cab4513a206175fc3) job=amdgpu-werror-tests
+ CROSS_FILE=/cross_file-.txt
+ test -n 19
+ LLVM_CONFIG=llvm-config-19
++ which llvm-config-19
+ echo -e '[binaries]\nllvm-config = '\''/usr/bin/llvm-config-19'\'''
+ '[' -n '' ']'
+ llvm-config-19 --version
19.1.7
+ '[' -n '' ']'
+ case $CI_JOB_NAME in
+ test -f /usr/bin/time -a -f /usr/bin/strace
+ MESON_TEST_ARGS+=--wrapper=/w/ci/amdgpu-werror-tests-main/.gitlab-ci/meson/time-strace.sh
+ RET=0
++ pwd
+ RESULTS_DIR=/w/ci/amdgpu-werror-tests-main/results/make-check-amdgpu
+ rm -rf _build
+ meson_subprojects=(venus-protocol ${FORCE_FALLBACK_FOR:-})
++ comma_separated venus-protocol
++ local IFS=,
++ echo venus-protocol
++ no_werror venus-protocol
++ for i in $*
++ echo '-Dvenus-protocol:werror=false '
++ pwd
++ echo -n
++ echo -n
+ meson setup _build --native-file=native.file --wrap-mode=nofallback --force-fallback-for venus-protocol -Dvenus-protocol:werror=false -D prefix=/w/ci/amdgpu-werror-tests-main/install -D libdir=lib -D buildtype=debug -D c_args= -D cpp_args= -D tests=true -D render-server-worker=process -D venus=true -Dtracing=none --fatal-meson-warnings -D werror=true -D drm-renderers=amdgpu-experimental
Cloning into 'venus-protocol-1.1.3'...
+ /usr/bin/ninja -j8 -t compdb -x c_COMPILER_FOR_BUILD c_COMPILER_FOR_BUILD_RSP c_PCH_FOR_BUILD c_PCH_FOR_BUILD_RSP c_COMPILER c_COMPILER_RSP c_PCH c_PCH_RSP
The Meson build system
Version: 1.9.2
Source dir: /w/ci/amdgpu-werror-tests-main
Build dir: /w/ci/amdgpu-werror-tests-main/_build
Build type: native build
Project name: virglrenderer
Project version: 1.3.0
C compiler for the host machine: clang-19 (clang 19.1.7 "Debian clang version 19.1.7 (3+b1)")
C linker for the host machine: clang-19 ld.mold 2.40.1
Host machine cpu family: x86_64
Host machine cpu: x86_64
Compiler for C supports arguments -Werror=enum-int-mismatch: NO 
Compiler for C supports arguments -Werror=implicit-function-declaration: YES 
Compiler for C supports arguments -Werror=missing-prototypes: YES 
Compiler for C supports arguments -Werror=pedantic: YES 
Compiler for C supports arguments -Wmissing-prototypes: YES 
Compiler for C supports arguments -Werror=incompatible-pointer-types: YES 
Compiler for C supports arguments -Werror=int-to-pointer-cast: YES 
Compiler for C supports arguments -Werror=switch: YES 
Compiler for C supports arguments -Wno-overlength-strings: YES 
Compiler for C supports arguments -Wno-missing-field-initializers: YES 
Compiler for C supports arguments -Werror=format: YES 
Compiler for C supports arguments -fvisibility=hidden: YES 
Compiler for C supports arguments -fno-strict-aliasing: YES 
Program python3 found: YES (/usr/bin/python3)
Run-time dependency threads found: YES
Found pkg-config: YES (/usr/bin/pkg-config) 1.8.1
Run-time dependency epoxy found: YES 1.5.10
Library m found: YES
Checking for function "dlopen" : YES 
Run-time dependency libdrm found: YES 2.4.133
Run-time dependency libdrm_amdgpu found: YES 2.4.133
Has header "sys/uio.h" : YES 
Has header "dlfcn.h" : YES 
Checking for function "pthread_setaffinity_np" with dependency threads: YES 
Has header "pthread_np.h" : NO 
Has header "sys/eventfd.h" : YES 
Has header "sys/select.h" : YES 
Has header "linux/dma-buf.h" : YES 
Has header "linux/udmabuf.h" : YES 
Checking for function "bswap32" : YES 
Checking for function "bswap64" : YES 
Checking for function "clz" : YES 
Checking for function "clzll" : YES 
Checking for function "expect" : YES 
Checking for function "ffs" : YES 
Checking for function "ffsll" : YES 
Checking for function "popcount" : YES 
Checking for function "popcountll" : YES 
Checking for function "types_compatible_p" : YES 
Checking for function "unreachable" : YES 
Compiler for C supports function attribute const: YES 
Compiler for C supports function attribute flatten: YES 
Compiler for C supports function attribute format: YES 
Compiler for C supports function attribute malloc: YES 
Compiler for C supports function attribute noreturn: YES 
Compiler for C supports function attribute packed: YES 
Compiler for C supports function attribute pure: YES 
Compiler for C supports function attribute returns_nonnull: YES 
Compiler for C supports function attribute unused: YES 
Compiler for C supports function attribute warn_unused_result: YES 
Compiler for C supports function attribute weak: YES 
Compiler for C supports function attribute aligned: YES 
Checking for function "memfd_create" : YES 
Checking for function "strtok_r" : YES 
Checking for function "timespec_get" : YES 
Has header "epoxy/egl.h" with dependency epoxy: YES 
Run-time dependency gbm found: YES 25.1.0~git20250303.b6b819-1
Has header "sys/mman.h" : YES 
Has header "epoxy/glx.h" with dependency epoxy: YES 
Run-time dependency x11 found: YES 1.8.12
Header "stdlib.h" has symbol "__STDC_NO_VLA__" : NO 
Looking for a fallback subproject for the dependency venus-protocol because:
Use of fallback dependencies is forced.

Executing subproject venus-protocol 

venus-protocol| Project name: venus-protocol
venus-protocol| Project version: 1.1.3
venus-protocol| C compiler for the host machine: clang-19 (clang 19.1.7 "Debian clang version 19.1.7 (3+b1)")
venus-protocol| C linker for the host machine: clang-19 ld.mold 2.40.1
venus-protocol| Program python3 (mako) found: YES (/usr/bin/python3) modules: mako
venus-protocol| Build targets in project: 3
venus-protocol| Subproject venus-protocol finished.

Dependency venus-protocol from subproject subprojects/venus-protocol-1.1.3 found: YES 1.1.3
Configuring config.h using configuration
Program python3 (yaml) found: YES (/usr/bin/python3) modules: yaml
Configuring virgl-version.h using configuration
Run-time dependency check found: YES 0.15.2
Build targets in project: 23

virglrenderer 1.3.0

  Directories
    prefix               : /w/ci/amdgpu-werror-tests-main/install
    libdir               : lib

  Configuration
    c_args               : 
    vrend                : true
    egl                  : true
    glx                  : true
    gbm                  : true
    venus                : true
    drm-amdgpu           : true
    drm-asahi            : false
    drm-i915             : false
    drm-panfrost         : false
    drm-panthor          : false
    drm-msm              : false
    render server mode   : process
    render server worker : process
    video                : false
    tests                : true
    fuzzer               : false
    tracing              : none
    unstable-apis        : false

  Subprojects
    venus-protocol       : YES

  User defined options
    Native files         : native.file
    buildtype            : debug
    c_args               : 
    cpp_args             : 
    drm-renderers        : amdgpu-experimental
    force_fallback_for   : venus-protocol
    libdir               : lib
    prefix               : /w/ci/amdgpu-werror-tests-main/install
    render-server-worker : process
    tests                : true
    tracing              : none
    venus                : true
    venus-protocol:werror: false
    werror               : true
    wrap_mode            : nofallback

Found ninja-1.12.1 at /usr/local/bin/ninja
+ pushd _build
+ meson compile -j 8
/w/ci/amdgpu-werror-tests-main/_build /w/ci/amdgpu-werror-tests-main
+ /usr/bin/ninja -j8 -j 8
[1/142] Generating src/venus_codegen with a custom command
[2/142] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
[3/142] Compiling C object src/mesa/libmesa.a.p/util_os_misc.c.o
[4/142] Compiling C object src/mesa/libmesa.a.p/util_bitscan.c.o
[5/142] Compiling C object src/mesa/libmesa.a.p/util_os_file.c.o
[6/142] Compiling C object src/mesa/libmesa.a.p/util_hash_table.c.o
[7/142] Compiling C object src/mesa/libmesa.a.p/util_u_hash_table.c.o
[8/142] Compiling C object src/mesa/libmesa.a.p/util_u_debug.c.o
[9/142] Compiling C object src/mesa/libmesa.a.p/util_anon_file.c.o
[10/142] Compiling C object src/mesa/libmesa.a.p/util_ralloc.c.o
[11/142] Compiling C object src/mesa/libmesa.a.p/util_u_cpu_detect.c.o
[12/142] Generating src/gallium/u_format_table.c with a custom command (wrapped by meson to capture output)
[13/142] Generating src/gallium/u_format_gen.h with a custom command (wrapped by meson to capture output)
[14/142] Compiling C object src/mesa/libmesa.a.p/util_u_math.c.o
[15/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_texture.c.o
[16/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_debug_describe.c.o
[17/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_cso_cache_cso_hash.c.o
[18/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_cso_cache_cso_cache.c.o
[19/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_format.c.o
[20/142] Compiling C object src/gallium/libgallium.a.p/meson-generated_.._u_format_table.c.o
[21/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_info.c.o
[22/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_dump.c.o
[23/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_parse.c.o
[24/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_scan.c.o
[25/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_build.c.o
[26/142] Linking static target src/mesa/libmesa.a
[27/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_strings.c.o
[28/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_iterate.c.o
[29/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_sanity.c.o
[30/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_util.c.o
[31/142] Compiling C object vtest/libvtest.a.p/threadpool.c.o
[32/142] Compiling C object vtest/libvtest.a.p/util.c.o
[33/142] Compiling C object vtest/libvtest.a.p/vtest_shm.c.o
[34/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_text.c.o
[35/142] Linking static target src/gallium/libgallium.a
[36/142] Compiling C object vtest/libvtest.a.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[37/142] Compiling C object vtest/libvtest.a.p/vtest_server.c.o
[38/142] Compiling C object tests/libvrtest.a.p/testvirgl.c.o
[39/142] Compiling C object tests/libvrtest.a.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[40/142] Compiling C object vtest/virgl_test_server.p/vtest_main.c.o
[41/142] Compiling C object server/virgl_render_server.p/main.c.o
[42/142] Compiling C object server/virgl_render_server.p/render_common.c.o
[43/142] Compiling C object tests/libvrtest.a.p/testvirgl_encode.c.o
[44/142] Compiling C object server/virgl_render_server.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[45/142] Compiling C object server/virgl_render_server.p/render_client.c.o
[46/142] Compiling C object vtest/libvtest.a.p/vtest_renderer.c.o
[47/142] Compiling C object vtest/virgl_test_server.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[48/142] Linking static target vtest/libvtest.a
[49/142] Compiling C object server/virgl_render_server.p/render_server.c.o
[50/142] Compiling C object server/virgl_render_server.p/render_context.c.o
[51/142] Compiling C object server/virgl_render_server.p/render_state.c.o
[52/142] Linking static target tests/libvrtest.a
[53/142] Compiling C object server/virgl_render_server.p/render_socket.c.o
[54/142] Compiling C object server/virgl_render_server.p/render_worker.c.o
[55/142] Compiling C object tests/test_virgl_fence.p/test_virgl_fence.c.o
[56/142] Compiling C object tests/test_virgl_resource.p/test_virgl_resource.c.o
[57/142] Compiling C object tests/test_virgl_resource.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[58/142] Compiling C object tests/test_virgl_init.p/test_virgl_init.c.o
[59/142] Compiling C object tests/test_virgl_init.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[60/142] Compiling C object tests/test_virgl_fence.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[61/142] Compiling C object tests/test_virgl_transfer.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[62/142] Compiling C object tests/test_virgl_cmd.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[63/142] Compiling C object tests/test_virgl_cursor.p/test_virgl_cursor.c.o
[64/142] Compiling C object tests/test_virgl_cursor.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[65/142] Compiling C object tests/test_virgl_transfer.p/test_virgl_transfer.c.o
[66/142] Compiling C object tests/test_virgl_cmd.p/test_virgl_cmd.c.o
[67/142] Compiling C object tests/test_virgl_strbuf.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[68/142] Compiling C object tests/test_virgl_gbm_resources.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[69/142] Compiling C object tests/test_virgl_strbuf.p/test_virgl_strbuf.c.o
[70/142] Compiling C object tests/test_fuzzer_formats.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[71/142] Compiling C object tests/test_fuzzer_formats.p/test_fuzzer_formats.c.o
[72/142] Compiling C object tests/test_virgl_gbm_resources.p/test_virgl_gbm_resources.c.o
[73/142] Generating subprojects/venus-protocol-1.1.3/vn_protocol_renderer with a custom command
[74/142] Compiling C object src/libvirgl.a.p/virgl_iov.c.o
[75/142] Compiling C object src/libvirgl.a.p/virgl_context.c.o
[76/142] Compiling C object src/libvirgl.a.p/virgl_resource.c.o
[77/142] Compiling C object src/libvirgl.a.p/virgl_util.c.o
[78/142] Compiling C object src/libvirgl.a.p/virgl_fence.c.o
[79/142] Compiling C object src/libvirgl.a.p/meson-generated_.._gallium_u_format_table.c.o
[80/142] Compiling C object src/libvirgl.a.p/vrend_vrend_object.c.o
[81/142] Compiling C object src/libvirgl.a.p/vrend_vrend_tweaks.c.o
[82/142] Compiling C object src/libvirgl.a.p/vrend_vrend_blitter.c.o
[83/142] Compiling C object src/libvirgl.a.p/vrend_vrend_debug.c.o
[84/142] Compiling C object src/libvirgl.a.p/vrend_vrend_formats.c.o
[85/142] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_gbm.c.o
[86/142] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys.c.o
[87/142] Compiling C object src/libvirgl.a.p/vrend_vrend_decode.c.o
[88/142] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_egl.c.o
[89/142] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_glx.c.o
[90/142] Compiling C object src/libvirgl.a.p/venus_vkr_allocator.c.o
[91/142] Compiling C object src/libvirgl.a.p/vrend_vrend_venus_interop.c.o
[92/142] Compiling C object src/libvirgl.a.p/vrend_vrend_shader.c.o
[93/142] Compiling C object src/libvirgl.a.p/venus_vkr_acceleration_structure.c.o
[94/142] Compiling C object src/libvirgl.a.p/venus_vkr_common.c.o
[95/142] Compiling C object src/libvirgl.a.p/venus_vkr_buffer.c.o
[96/142] Compiling C object src/libvirgl.a.p/venus_vkr_cs.c.o
[97/142] Compiling C object src/libvirgl.a.p/venus_vkr_descriptor_heap.c.o
[98/142] Compiling C object src/libvirgl.a.p/venus_vkr_command_buffer.c.o
[99/142] Compiling C object src/libvirgl.a.p/venus_vkr_descriptor_set.c.o
[100/142] Compiling C object src/libvirgl.a.p/vrend_vrend_renderer.c.o
[101/142] Compiling C object src/libvirgl.a.p/venus_vkr_instance.c.o
[102/142] Compiling C object src/libvirgl.a.p/venus_vkr_host_copy.c.o
[103/142] Compiling C object src/libvirgl.a.p/venus_vkr_image.c.o
[104/142] Compiling C object src/libvirgl.a.p/venus_vkr_device_memory.c.o
[105/142] Compiling C object src/libvirgl.a.p/venus_vkr_library.c.o
[106/142] Compiling C object src/libvirgl.a.p/venus_vkr_device.c.o
[107/142] Compiling C object src/libvirgl.a.p/venus_vkr_queue.c.o
[108/142] Compiling C object src/libvirgl.a.p/venus_vkr_query_pool.c.o
[109/142] Compiling C object src/libvirgl.a.p/venus_vkr_renderer.c.o
[110/142] Compiling C object src/libvirgl.a.p/drm_drm_context.c.o
[111/142] Compiling C object src/libvirgl.a.p/venus_vkr_render_pass.c.o
[112/142] Compiling C object src/libvirgl.a.p/drm_drm_fence.c.o
[113/142] Compiling C object src/libvirgl.a.p/venus_vkr_pipeline.c.o
[114/142] Compiling C object src/libvirgl.a.p/venus_vkr_physical_device.c.o
[115/142] Compiling C object src/libvirgl.a.p/drm_drm_renderer.c.o
[116/142] Compiling C object src/libvirgl.a.p/drm_drm_util.c.o
[117/142] Compiling C object src/libvirgl.a.p/proxy_proxy_common.c.o
[118/142] Compiling C object src/libvirgl.a.p/proxy_proxy_client.c.o
[119/142] Compiling C object src/libvirgl.a.p/proxy_proxy_server.c.o
[120/142] Compiling C object src/libvirgl.a.p/proxy_proxy_renderer.c.o
[121/142] Compiling C object src/libvirgl.a.p/proxy_proxy_socket.c.o
[122/142] Compiling C object src/libvirgl.a.p/proxy_proxy_context.c.o
[123/142] Compiling C object src/libvirgl.a.p/drm_amdgpu_amdgpu_renderer.c.o
[124/142] Compiling C object src/libvirglrenderer.so.1.11.0.p/meson-generated_.._gallium_u_format_table.c.o
[125/142] Compiling C object src/libvirglrenderer.so.1.11.0.p/virglrenderer.c.o
[126/142] Compiling C object src/libvirgl.a.p/venus_vkr_context.c.o
[127/142] Compiling C object src/libvirgl.a.p/venus_vkr_transport.c.o
[128/142] Compiling C object src/libvirgl.a.p/venus_vkr_ring.c.o
[129/142] Linking static target src/libvirgl.a
[130/142] Linking target src/libvirglrenderer.so.1.11.0
[131/142] Generating symbol file src/libvirglrenderer.so.1.11.0.p/libvirglrenderer.so.1.11.0.symbols
[132/142] Linking target tests/test_virgl_init
[133/142] Linking target tests/test_virgl_transfer
[134/142] Linking target tests/test_virgl_cmd
[135/142] Linking target tests/test_virgl_cursor
[136/142] Linking target vtest/virgl_test_server
[137/142] Linking target tests/test_virgl_fence
[138/142] Linking target tests/test_virgl_resource
[139/142] Linking target server/virgl_render_server
[140/142] Linking target tests/test_virgl_strbuf
[141/142] Linking target tests/test_virgl_gbm_resources
[142/142] Linking target tests/test_fuzzer_formats
INFO: autodetecting backend as ninja
INFO: calculating backend command to run: /usr/local/bin/ninja -j 8
+ meson install
+ /usr/bin/ninja -j8 -C /w/ci/amdgpu-werror-tests-main/_build
ninja: Entering directory `/w/ci/amdgpu-werror-tests-main/_build'
[1/37] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
Installing src/libvirglrenderer.so.1.11.0 to /w/ci/amdgpu-werror-tests-main/install/lib
Installing vtest/virgl_test_server to /w/ci/amdgpu-werror-tests-main/install/bin
Installing server/virgl_render_server to /w/ci/amdgpu-werror-tests-main/install/libexec
Installing /w/ci/amdgpu-werror-tests-main/src/virglrenderer.h to /w/ci/amdgpu-werror-tests-main/install/include/virgl
Installing /w/ci/amdgpu-werror-tests-main/_build/meson-private/virglrenderer.pc to /w/ci/amdgpu-werror-tests-main/install/lib/pkgconfig
Installing /w/ci/amdgpu-werror-tests-main/_build/src/virgl-version.h to /w/ci/amdgpu-werror-tests-main/install/include/virgl
Installing symlink pointing to libvirglrenderer.so.1.11.0 to /w/ci/amdgpu-werror-tests-main/install/lib/libvirglrenderer.so.1
Installing symlink pointing to libvirglrenderer.so.1 to /w/ci/amdgpu-werror-tests-main/install/lib/libvirglrenderer.so
+ '[' -n make-check-amdgpu ']'
+ VRENDTEST_USE_EGL_SURFACELESS=1
+ meson test --num-processes 8
+ /usr/bin/ninja -j8 -C /w/ci/amdgpu-werror-tests-main/_build meson-test-prereq
ninja: Entering directory `/w/ci/amdgpu-werror-tests-main/_build'
[1/34] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
1/9 virglrenderer:test_virgl_strbuf        OK              0.01s
2/9 virglrenderer:test_virgl_fence         OK              0.36s
3/9 virglrenderer:test_virgl_cursor        OK              0.94s
4/9 virglrenderer:test_virgl_init          OK              2.62s
5/9 virglrenderer:test_virgl_cmd           OK              3.12s
6/9 virglrenderer:test_virgl_resource      OK              7.49s
7/9 virglrenderer:test_virgl_transfer      OK             10.32s
8/9 virglrenderer:test_virgl_gbm_resources OK              0.04s
9/9 virglrenderer:test_fuzzer_formats      OK              0.01s

Ok:                9   
Fail:              0   

Full log written to /w/ci/amdgpu-werror-tests-main/_build/meson-logs/testlog.txt
+ mkdir -p /w/ci/amdgpu-werror-tests-main/results/make-check-amdgpu
+ mv -f meson-logs/testlog.txt /w/ci/amdgpu-werror-tests-main/results/make-check-amdgpu/
+ popd
/w/ci/amdgpu-werror-tests-main
+ exit 0
Ok:                9   
Fail:              0   
meson-log warning lines: 0
JOB amdgpu-werror-tests tree main rc=0 end=2026-12-14T18:16:45Z

# ===== amdgpu renderer alone with -Werror (not a CI job)
$ EXTRA_OPTION='-D werror=true -D drm-renderers=amdgpu-experimental -D vrend=false -D tests=false' CC=clang-19 .gitlab-ci/meson/build.sh
date=2026-12-14T18:16:45Z image=registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a
tree main = 8b5ac358b3cb84253f0b853c5dcf22c1633a5af2 vkr: support AHB import and prepare for export support (tree 11076d3f280ee2352fac7a7cab4513a206175fc3) job=amdgpu-novrend-werror
+ CROSS_FILE=/cross_file-.txt
+ test -n 19
+ LLVM_CONFIG=llvm-config-19
++ which llvm-config-19
+ echo -e '[binaries]\nllvm-config = '\''/usr/bin/llvm-config-19'\'''
+ '[' -n '' ']'
+ llvm-config-19 --version
19.1.7
+ '[' -n '' ']'
+ case $CI_JOB_NAME in
+ test -f /usr/bin/time -a -f /usr/bin/strace
+ MESON_TEST_ARGS+=--wrapper=/w/ci/amdgpu-novrend-werror-main/.gitlab-ci/meson/time-strace.sh
+ RET=0
++ pwd
+ RESULTS_DIR=/w/ci/amdgpu-novrend-werror-main/results/build
+ rm -rf _build
+ meson_subprojects=(venus-protocol ${FORCE_FALLBACK_FOR:-})
++ comma_separated venus-protocol
++ local IFS=,
++ echo venus-protocol
++ no_werror venus-protocol
++ for i in $*
++ echo '-Dvenus-protocol:werror=false '
++ pwd
++ echo -n
++ echo -n
+ meson setup _build --native-file=native.file --wrap-mode=nofallback --force-fallback-for venus-protocol -Dvenus-protocol:werror=false -D prefix=/w/ci/amdgpu-novrend-werror-main/install -D libdir=lib -D buildtype=debug -D c_args= -D cpp_args= -D tests=true -D render-server-worker=process -D venus=true -Dtracing=none --fatal-meson-warnings -D werror=true -D drm-renderers=amdgpu-experimental -D vrend=false -D tests=false
Cloning into 'venus-protocol-1.1.3'...
+ /usr/bin/ninja -j8 -t compdb -x c_COMPILER_FOR_BUILD c_COMPILER_FOR_BUILD_RSP c_PCH_FOR_BUILD c_PCH_FOR_BUILD_RSP c_COMPILER c_COMPILER_RSP c_PCH c_PCH_RSP
The Meson build system
Version: 1.9.2
Source dir: /w/ci/amdgpu-novrend-werror-main
Build dir: /w/ci/amdgpu-novrend-werror-main/_build
Build type: native build
Project name: virglrenderer
Project version: 1.3.0
C compiler for the host machine: clang-19 (clang 19.1.7 "Debian clang version 19.1.7 (3+b1)")
C linker for the host machine: clang-19 ld.mold 2.40.1
Host machine cpu family: x86_64
Host machine cpu: x86_64
Compiler for C supports arguments -Werror=enum-int-mismatch: NO 
Compiler for C supports arguments -Werror=implicit-function-declaration: YES 
Compiler for C supports arguments -Werror=missing-prototypes: YES 
Compiler for C supports arguments -Werror=pedantic: YES 
Compiler for C supports arguments -Wmissing-prototypes: YES 
Compiler for C supports arguments -Werror=incompatible-pointer-types: YES 
Compiler for C supports arguments -Werror=int-to-pointer-cast: YES 
Compiler for C supports arguments -Werror=switch: YES 
Compiler for C supports arguments -Wno-overlength-strings: YES 
Compiler for C supports arguments -Wno-missing-field-initializers: YES 
Compiler for C supports arguments -Werror=format: YES 
Compiler for C supports arguments -fvisibility=hidden: YES 
Compiler for C supports arguments -fno-strict-aliasing: YES 
Program python3 found: YES (/usr/bin/python3)
Run-time dependency threads found: YES
Found pkg-config: YES (/usr/bin/pkg-config) 1.8.1
Run-time dependency epoxy found: YES 1.5.10
Library m found: YES
Checking for function "dlopen" : YES 
Run-time dependency libdrm found: YES 2.4.133
Run-time dependency libdrm_amdgpu found: YES 2.4.133
Has header "sys/uio.h" : YES 
Has header "dlfcn.h" : YES 
Checking for function "pthread_setaffinity_np" with dependency threads: YES 
Has header "pthread_np.h" : NO 
Has header "sys/eventfd.h" : YES 
Has header "sys/select.h" : YES 
Has header "linux/dma-buf.h" : YES 
Has header "linux/udmabuf.h" : YES 
Checking for function "bswap32" : YES 
Checking for function "bswap64" : YES 
Checking for function "clz" : YES 
Checking for function "clzll" : YES 
Checking for function "expect" : YES 
Checking for function "ffs" : YES 
Checking for function "ffsll" : YES 
Checking for function "popcount" : YES 
Checking for function "popcountll" : YES 
Checking for function "types_compatible_p" : YES 
Checking for function "unreachable" : YES 
Compiler for C supports function attribute const: YES 
Compiler for C supports function attribute flatten: YES 
Compiler for C supports function attribute format: YES 
Compiler for C supports function attribute malloc: YES 
Compiler for C supports function attribute noreturn: YES 
Compiler for C supports function attribute packed: YES 
Compiler for C supports function attribute pure: YES 
Compiler for C supports function attribute returns_nonnull: YES 
Compiler for C supports function attribute unused: YES 
Compiler for C supports function attribute warn_unused_result: YES 
Compiler for C supports function attribute weak: YES 
Compiler for C supports function attribute aligned: YES 
Checking for function "memfd_create" : YES 
Checking for function "strtok_r" : YES 
Checking for function "timespec_get" : YES 
Header "stdlib.h" has symbol "__STDC_NO_VLA__" : NO 
Looking for a fallback subproject for the dependency venus-protocol because:
Use of fallback dependencies is forced.

Executing subproject venus-protocol 

venus-protocol| Project name: venus-protocol
venus-protocol| Project version: 1.1.3
venus-protocol| C compiler for the host machine: clang-19 (clang 19.1.7 "Debian clang version 19.1.7 (3+b1)")
venus-protocol| C linker for the host machine: clang-19 ld.mold 2.40.1
venus-protocol| Program python3 (mako) found: YES (/usr/bin/python3) modules: mako
venus-protocol| Build targets in project: 3
venus-protocol| Subproject venus-protocol finished.

Dependency venus-protocol from subproject subprojects/venus-protocol-1.1.3 found: YES 1.1.3
Configuring config.h using configuration
Configuring virgl-version.h using configuration
Build targets in project: 10

virglrenderer 1.3.0

  Directories
    prefix               : /w/ci/amdgpu-novrend-werror-main/install
    libdir               : lib

  Configuration
    c_args               : 
    vrend                : false
    egl                  : false
    glx                  : false
    gbm                  : false
    venus                : true
    drm-amdgpu           : true
    drm-asahi            : false
    drm-i915             : false
    drm-panfrost         : false
    drm-panthor          : false
    drm-msm              : false
    render server mode   : process
    render server worker : process
    video                : false
    tests                : false
    fuzzer               : false
    tracing              : none
    unstable-apis        : false

  Subprojects
    venus-protocol       : YES

  User defined options
    Native files         : native.file
    buildtype            : debug
    c_args               : 
    cpp_args             : 
    drm-renderers        : amdgpu-experimental
    force_fallback_for   : venus-protocol
    libdir               : lib
    prefix               : /w/ci/amdgpu-novrend-werror-main/install
    render-server-worker : process
    tests                : false
    tracing              : none
    venus                : true
    vrend                : false
    venus-protocol:werror: false
    werror               : true
    wrap_mode            : nofallback

Found ninja-1.12.1 at /usr/local/bin/ninja
+ pushd _build
/w/ci/amdgpu-novrend-werror-main/_build /w/ci/amdgpu-novrend-werror-main
+ meson compile -j 8
+ /usr/bin/ninja -j8 -j 8
[1/74] Generating src/venus_codegen with a custom command
[2/74] Compiling C object src/mesa/libmesa.a.p/util_bitscan.c.o
[3/74] Compiling C object src/mesa/libmesa.a.p/util_os_misc.c.o
[4/74] Compiling C object src/mesa/libmesa.a.p/util_os_file.c.o
[5/74] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
[6/74] Compiling C object src/mesa/libmesa.a.p/util_u_hash_table.c.o
[7/74] Compiling C object src/mesa/libmesa.a.p/util_hash_table.c.o
[8/74] Compiling C object src/mesa/libmesa.a.p/util_ralloc.c.o
[9/74] Compiling C object src/mesa/libmesa.a.p/util_u_cpu_detect.c.o
[10/74] Compiling C object src/mesa/libmesa.a.p/util_u_debug.c.o
[11/74] Compiling C object src/mesa/libmesa.a.p/util_anon_file.c.o
[12/74] Compiling C object vtest/libvtest.a.p/vtest_shm.c.o
[13/74] Compiling C object vtest/libvtest.a.p/util.c.o
[14/74] Compiling C object vtest/virgl_test_server.p/vtest_main.c.o
[15/74] Compiling C object vtest/libvtest.a.p/threadpool.c.o
[16/74] Compiling C object src/mesa/libmesa.a.p/util_u_math.c.o
[17/74] Compiling C object server/virgl_render_server.p/render_common.c.o
[18/74] Linking static target src/mesa/libmesa.a
[19/74] Compiling C object server/virgl_render_server.p/main.c.o
[20/74] Compiling C object vtest/libvtest.a.p/vtest_server.c.o
[21/74] Compiling C object server/virgl_render_server.p/render_server.c.o
[22/74] Compiling C object server/virgl_render_server.p/render_client.c.o
[23/74] Compiling C object server/virgl_render_server.p/render_socket.c.o
[24/74] Compiling C object server/virgl_render_server.p/render_context.c.o
[25/74] Compiling C object server/virgl_render_server.p/render_state.c.o
[26/74] Compiling C object server/virgl_render_server.p/render_worker.c.o
[27/74] Compiling C object vtest/libvtest.a.p/vtest_renderer.c.o
[28/74] Linking static target vtest/libvtest.a
[29/74] Generating subprojects/venus-protocol-1.1.3/vn_protocol_renderer with a custom command
[30/74] Compiling C object src/libvirgl.a.p/virgl_iov.c.o
[31/74] Compiling C object src/libvirgl.a.p/virgl_resource.c.o
[32/74] Compiling C object src/libvirgl.a.p/virgl_fence.c.o
[33/74] Compiling C object src/libvirgl.a.p/virgl_util.c.o
[34/74] Compiling C object src/libvirgl.a.p/virgl_context.c.o
[35/74] Compiling C object src/libvirgl.a.p/venus_vkr_allocator.c.o
[36/74] Compiling C object src/libvirgl.a.p/venus_vkr_buffer.c.o
[37/74] Compiling C object src/libvirgl.a.p/venus_vkr_acceleration_structure.c.o
[38/74] Compiling C object src/libvirgl.a.p/venus_vkr_cs.c.o
[39/74] Compiling C object src/libvirgl.a.p/venus_vkr_common.c.o
[40/74] Compiling C object src/libvirgl.a.p/venus_vkr_descriptor_heap.c.o
[41/74] Compiling C object src/libvirgl.a.p/venus_vkr_descriptor_set.c.o
[42/74] Compiling C object src/libvirgl.a.p/venus_vkr_command_buffer.c.o
[43/74] Compiling C object src/libvirgl.a.p/venus_vkr_host_copy.c.o
[44/74] Compiling C object src/libvirgl.a.p/venus_vkr_device_memory.c.o
[45/74] Compiling C object src/libvirgl.a.p/venus_vkr_library.c.o
[46/74] Compiling C object src/libvirgl.a.p/venus_vkr_image.c.o
[47/74] Compiling C object src/libvirgl.a.p/venus_vkr_instance.c.o
[48/74] Compiling C object src/libvirgl.a.p/venus_vkr_device.c.o
[49/74] Compiling C object src/libvirgl.a.p/venus_vkr_query_pool.c.o
[50/74] Compiling C object src/libvirgl.a.p/venus_vkr_pipeline.c.o
[51/74] Compiling C object src/libvirgl.a.p/venus_vkr_renderer.c.o
[52/74] Compiling C object src/libvirgl.a.p/venus_vkr_queue.c.o
[53/74] Compiling C object src/libvirgl.a.p/drm_drm_context.c.o
[54/74] Compiling C object src/libvirgl.a.p/venus_vkr_physical_device.c.o
[55/74] Compiling C object src/libvirgl.a.p/drm_drm_fence.c.o
[56/74] Compiling C object src/libvirgl.a.p/venus_vkr_render_pass.c.o
[57/74] Compiling C object src/libvirgl.a.p/drm_drm_renderer.c.o
[58/74] Compiling C object src/libvirgl.a.p/drm_drm_util.c.o
[59/74] Compiling C object src/libvirgl.a.p/proxy_proxy_common.c.o
[60/74] Compiling C object src/libvirgl.a.p/proxy_proxy_client.c.o
[61/74] Compiling C object src/libvirgl.a.p/proxy_proxy_renderer.c.o
[62/74] Compiling C object src/libvirgl.a.p/proxy_proxy_context.c.o
[63/74] Compiling C object src/libvirgl.a.p/proxy_proxy_server.c.o
[64/74] Compiling C object src/libvirgl.a.p/proxy_proxy_socket.c.o
[65/74] Compiling C object src/libvirgl.a.p/drm_amdgpu_amdgpu_renderer.c.o
[66/74] Compiling C object src/libvirglrenderer.so.1.11.0.p/virglrenderer.c.o
[67/74] Compiling C object src/libvirgl.a.p/venus_vkr_context.c.o
[68/74] Compiling C object src/libvirgl.a.p/venus_vkr_ring.c.o
[69/74] Compiling C object src/libvirgl.a.p/venus_vkr_transport.c.o
[70/74] Linking static target src/libvirgl.a
[71/74] Linking target src/libvirglrenderer.so.1.11.0
[72/74] Generating symbol file src/libvirglrenderer.so.1.11.0.p/libvirglrenderer.so.1.11.0.symbols
[73/74] Linking target vtest/virgl_test_server
[74/74] Linking target server/virgl_render_server
INFO: autodetecting backend as ninja
INFO: calculating backend command to run: /usr/local/bin/ninja -j 8
+ meson install
+ /usr/bin/ninja -j8 -C /w/ci/amdgpu-novrend-werror-main/_build
ninja: Entering directory `/w/ci/amdgpu-novrend-werror-main/_build'
[1/28] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
Installing src/libvirglrenderer.so.1.11.0 to /w/ci/amdgpu-novrend-werror-main/install/lib
Installing vtest/virgl_test_server to /w/ci/amdgpu-novrend-werror-main/install/bin
Installing server/virgl_render_server to /w/ci/amdgpu-novrend-werror-main/install/libexec
Installing /w/ci/amdgpu-novrend-werror-main/src/virglrenderer.h to /w/ci/amdgpu-novrend-werror-main/install/include/virgl
Installing /w/ci/amdgpu-novrend-werror-main/_build/meson-private/virglrenderer.pc to /w/ci/amdgpu-novrend-werror-main/install/lib/pkgconfig
Installing /w/ci/amdgpu-novrend-werror-main/_build/src/virgl-version.h to /w/ci/amdgpu-novrend-werror-main/install/include/virgl
Installing symlink pointing to libvirglrenderer.so.1.11.0 to /w/ci/amdgpu-novrend-werror-main/install/lib/libvirglrenderer.so.1
Installing symlink pointing to libvirglrenderer.so.1 to /w/ci/amdgpu-novrend-werror-main/install/lib/libvirglrenderer.so
+ '[' -n '' ']'
+ popd
/w/ci/amdgpu-novrend-werror-main
+ exit 0
meson-log warning lines: 0
JOB amdgpu-novrend-werror tree main rc=0 end=2026-12-14T18:16:51Z
```

</details>

<details><summary>Builds and tests in the CI image on main + patch: two CI jobs and two extra -Werror builds (complete output)</summary>

```
# tree patched = 3e917e432994e574d2e19345cb61130eae45f021 drm/amdgpu: Validate blob size of GEM buffers (tree 798e8e38ebae66c3985c215412445c2cccc4ee20)
# each job runs .gitlab-ci/meson/build.sh in registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a with FDO_CI_CONCURRENT=8

# ===== debian/x86_64_build_amdgpu
$ EXTRA_OPTION='-D drm-renderers=amdgpu-experimental' .gitlab-ci/meson/build.sh
date=2026-12-14T18:16:51Z image=registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a
tree patched = 3e917e432994e574d2e19345cb61130eae45f021 drm/amdgpu: Validate blob size of GEM buffers (tree 798e8e38ebae66c3985c215412445c2cccc4ee20) job=amdgpu
+ CROSS_FILE=/cross_file-.txt
+ test -n ''
+ rm -f native.file
+ touch native.file
+ '[' -n '' ']'
+ case $CI_JOB_NAME in
+ test -f /usr/bin/time -a -f /usr/bin/strace
+ MESON_TEST_ARGS+=--wrapper=/w/ci/amdgpu-patched/.gitlab-ci/meson/time-strace.sh
+ RET=0
++ pwd
+ RESULTS_DIR=/w/ci/amdgpu-patched/results/build
+ rm -rf _build
+ meson_subprojects=(venus-protocol ${FORCE_FALLBACK_FOR:-})
++ comma_separated venus-protocol
++ local IFS=,
++ echo venus-protocol
++ no_werror venus-protocol
++ for i in $*
++ echo '-Dvenus-protocol:werror=false '
++ pwd
++ echo -n
++ echo -n
+ meson setup _build --native-file=native.file --wrap-mode=nofallback --force-fallback-for venus-protocol -Dvenus-protocol:werror=false -D prefix=/w/ci/amdgpu-patched/install -D libdir=lib -D buildtype=debug -D c_args= -D cpp_args= -D tests=true -D render-server-worker=process -D venus=true -Dtracing=none --fatal-meson-warnings -D drm-renderers=amdgpu-experimental
Cloning into 'venus-protocol-1.1.3'...
+ /usr/bin/ninja -j8 -t compdb -x c_COMPILER_FOR_BUILD c_COMPILER_FOR_BUILD_RSP c_PCH_FOR_BUILD c_PCH_FOR_BUILD_RSP c_COMPILER c_COMPILER_RSP c_PCH c_PCH_RSP
The Meson build system
Version: 1.9.2
Source dir: /w/ci/amdgpu-patched
Build dir: /w/ci/amdgpu-patched/_build
Build type: native build
Project name: virglrenderer
Project version: 1.3.0
C compiler for the host machine: ccache cc (gcc 14.2.0 "cc (Debian 14.2.0-19) 14.2.0")
C linker for the host machine: cc ld.mold 2.40.1
Host machine cpu family: x86_64
Host machine cpu: x86_64
Compiler for C supports arguments -Werror=enum-int-mismatch: YES 
Compiler for C supports arguments -Werror=implicit-function-declaration: YES 
Compiler for C supports arguments -Werror=missing-prototypes: YES 
Compiler for C supports arguments -Werror=pedantic: YES 
Compiler for C supports arguments -Wmissing-prototypes: YES 
Compiler for C supports arguments -Werror=incompatible-pointer-types: YES 
Compiler for C supports arguments -Werror=int-to-pointer-cast: YES 
Compiler for C supports arguments -Werror=switch: YES 
Compiler for C supports arguments -Wno-overlength-strings: YES 
Compiler for C supports arguments -Wno-missing-field-initializers: YES 
Compiler for C supports arguments -Werror=format: YES 
Compiler for C supports arguments -fvisibility=hidden: YES 
Compiler for C supports arguments -fno-strict-aliasing: YES 
Program python3 found: YES (/usr/bin/python3)
Run-time dependency threads found: YES
Found pkg-config: YES (/usr/bin/pkg-config) 1.8.1
Run-time dependency epoxy found: YES 1.5.10
Library m found: YES
Checking for function "dlopen" : YES 
Run-time dependency libdrm found: YES 2.4.133
Run-time dependency libdrm_amdgpu found: YES 2.4.133
Has header "sys/uio.h" : YES 
Has header "dlfcn.h" : YES 
Checking for function "pthread_setaffinity_np" with dependency threads: YES 
Has header "pthread_np.h" : NO 
Has header "sys/eventfd.h" : YES 
Has header "sys/select.h" : YES 
Has header "linux/dma-buf.h" : YES 
Has header "linux/udmabuf.h" : YES 
Checking for function "bswap32" : YES 
Checking for function "bswap64" : YES 
Checking for function "clz" : YES 
Checking for function "clzll" : YES 
Checking for function "expect" : YES 
Checking for function "ffs" : YES 
Checking for function "ffsll" : YES 
Checking for function "popcount" : YES 
Checking for function "popcountll" : YES 
Checking for function "types_compatible_p" : YES 
Checking for function "unreachable" : YES 
Compiler for C supports function attribute const: YES 
Compiler for C supports function attribute flatten: YES 
Compiler for C supports function attribute format: YES 
Compiler for C supports function attribute malloc: YES 
Compiler for C supports function attribute noreturn: YES 
Compiler for C supports function attribute packed: YES 
Compiler for C supports function attribute pure: YES 
Compiler for C supports function attribute returns_nonnull: YES 
Compiler for C supports function attribute unused: YES 
Compiler for C supports function attribute warn_unused_result: YES 
Compiler for C supports function attribute weak: YES 
Compiler for C supports function attribute aligned: YES 
Checking for function "memfd_create" : YES 
Checking for function "strtok_r" : YES 
Checking for function "timespec_get" : YES 
Has header "epoxy/egl.h" with dependency epoxy: YES 
Run-time dependency gbm found: YES 25.1.0~git20250303.b6b819-1
Has header "sys/mman.h" : YES 
Has header "epoxy/glx.h" with dependency epoxy: YES 
Run-time dependency x11 found: YES 1.8.12
Header "stdlib.h" has symbol "__STDC_NO_VLA__" : NO 
Looking for a fallback subproject for the dependency venus-protocol because:
Use of fallback dependencies is forced.

Executing subproject venus-protocol 

venus-protocol| Project name: venus-protocol
venus-protocol| Project version: 1.1.3
venus-protocol| C compiler for the host machine: ccache cc (gcc 14.2.0 "cc (Debian 14.2.0-19) 14.2.0")
venus-protocol| C linker for the host machine: cc ld.mold 2.40.1
venus-protocol| Program python3 (mako) found: YES (/usr/bin/python3) modules: mako
venus-protocol| Build targets in project: 3
venus-protocol| Subproject venus-protocol finished.

Dependency venus-protocol from subproject subprojects/venus-protocol-1.1.3 found: YES 1.1.3
Configuring config.h using configuration
Program python3 (yaml) found: YES (/usr/bin/python3) modules: yaml
Configuring virgl-version.h using configuration
Run-time dependency check found: YES 0.15.2
Build targets in project: 23

virglrenderer 1.3.0

  Directories
    prefix               : /w/ci/amdgpu-patched/install
    libdir               : lib

  Configuration
    c_args               : 
    vrend                : true
    egl                  : true
    glx                  : true
    gbm                  : true
    venus                : true
    drm-amdgpu           : true
    drm-asahi            : false
    drm-i915             : false
    drm-panfrost         : false
    drm-panthor          : false
    drm-msm              : false
    render server mode   : process
    render server worker : process
    video                : false
    tests                : true
    fuzzer               : false
    tracing              : none
    unstable-apis        : false

  Subprojects
    venus-protocol       : YES

  User defined options
    Native files         : native.file
    buildtype            : debug
    c_args               : 
    cpp_args             : 
    drm-renderers        : amdgpu-experimental
    force_fallback_for   : venus-protocol
    libdir               : lib
    prefix               : /w/ci/amdgpu-patched/install
    render-server-worker : process
    tests                : true
    tracing              : none
    venus                : true
    venus-protocol:werror: false
    wrap_mode            : nofallback

Found ninja-1.12.1 at /usr/local/bin/ninja
+ pushd _build
/w/ci/amdgpu-patched/_build /w/ci/amdgpu-patched
+ meson compile -j 8
+ /usr/bin/ninja -j8 -j 8
[1/142] Compiling C object src/mesa/libmesa.a.p/util_bitscan.c.o
[2/142] Generating src/venus_codegen with a custom command
[3/142] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
[4/142] Compiling C object src/mesa/libmesa.a.p/util_os_file.c.o
[5/142] Compiling C object src/mesa/libmesa.a.p/util_os_misc.c.o
[6/142] Compiling C object src/mesa/libmesa.a.p/util_u_hash_table.c.o
[7/142] Compiling C object src/mesa/libmesa.a.p/util_hash_table.c.o
[8/142] Compiling C object src/mesa/libmesa.a.p/util_u_debug.c.o
[9/142] Compiling C object src/mesa/libmesa.a.p/util_ralloc.c.o
[10/142] Compiling C object src/mesa/libmesa.a.p/util_u_cpu_detect.c.o
[11/142] Generating src/gallium/u_format_gen.h with a custom command (wrapped by meson to capture output)
[12/142] Compiling C object src/mesa/libmesa.a.p/util_anon_file.c.o
[13/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_texture.c.o
[14/142] Generating src/gallium/u_format_table.c with a custom command (wrapped by meson to capture output)
[15/142] Compiling C object src/mesa/libmesa.a.p/util_u_math.c.o
[16/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_cso_cache_cso_cache.c.o
[17/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_debug_describe.c.o
[18/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_cso_cache_cso_hash.c.o
[19/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_format.c.o
[20/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_parse.c.o
[21/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_info.c.o
[22/142] Compiling C object src/gallium/libgallium.a.p/meson-generated_.._u_format_table.c.o
[23/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_build.c.o
[24/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_scan.c.o
[25/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_dump.c.o
[26/142] Linking static target src/mesa/libmesa.a
[27/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_strings.c.o
[28/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_sanity.c.o
[29/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_iterate.c.o
[30/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_util.c.o
[31/142] Compiling C object vtest/libvtest.a.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[32/142] Compiling C object vtest/libvtest.a.p/util.c.o
[33/142] Compiling C object vtest/libvtest.a.p/threadpool.c.o
[34/142] Compiling C object vtest/libvtest.a.p/vtest_shm.c.o
[35/142] Compiling C object tests/libvrtest.a.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[36/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_text.c.o
[37/142] Linking static target src/gallium/libgallium.a
[38/142] Compiling C object vtest/virgl_test_server.p/vtest_main.c.o
[39/142] Compiling C object vtest/libvtest.a.p/vtest_server.c.o
[40/142] Compiling C object tests/libvrtest.a.p/testvirgl.c.o
[41/142] Compiling C object server/virgl_render_server.p/main.c.o
[42/142] Compiling C object vtest/virgl_test_server.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[43/142] Compiling C object server/virgl_render_server.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[44/142] Compiling C object server/virgl_render_server.p/render_common.c.o
[45/142] Compiling C object tests/libvrtest.a.p/testvirgl_encode.c.o
[46/142] Compiling C object server/virgl_render_server.p/render_context.c.o
[47/142] Linking static target tests/libvrtest.a
[48/142] Compiling C object server/virgl_render_server.p/render_server.c.o
[49/142] Compiling C object server/virgl_render_server.p/render_state.c.o
[50/142] Compiling C object server/virgl_render_server.p/render_socket.c.o
[51/142] Compiling C object server/virgl_render_server.p/render_client.c.o
[52/142] Compiling C object server/virgl_render_server.p/render_worker.c.o
[53/142] Compiling C object tests/test_virgl_init.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[54/142] Compiling C object tests/test_virgl_fence.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[55/142] Compiling C object vtest/libvtest.a.p/vtest_renderer.c.o
[56/142] Linking static target vtest/libvtest.a
[57/142] Compiling C object tests/test_virgl_resource.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[58/142] Compiling C object tests/test_virgl_transfer.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[59/142] Compiling C object tests/test_virgl_fence.p/test_virgl_fence.c.o
[60/142] Compiling C object tests/test_virgl_init.p/test_virgl_init.c.o
[61/142] Compiling C object tests/test_virgl_resource.p/test_virgl_resource.c.o
[62/142] Compiling C object tests/test_virgl_cursor.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[63/142] Compiling C object tests/test_virgl_strbuf.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[64/142] Compiling C object tests/test_virgl_cmd.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[65/142] Compiling C object tests/test_virgl_gbm_resources.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[66/142] Compiling C object tests/test_virgl_transfer.p/test_virgl_transfer.c.o
[67/142] Compiling C object tests/test_fuzzer_formats.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[68/142] Compiling C object tests/test_virgl_cursor.p/test_virgl_cursor.c.o
[69/142] Compiling C object tests/test_virgl_strbuf.p/test_virgl_strbuf.c.o
[70/142] Compiling C object tests/test_virgl_cmd.p/test_virgl_cmd.c.o
[71/142] Generating subprojects/venus-protocol-1.1.3/vn_protocol_renderer with a custom command
[72/142] Compiling C object src/libvirgl.a.p/virgl_iov.c.o
[73/142] Compiling C object src/libvirgl.a.p/meson-generated_.._gallium_u_format_table.c.o
[74/142] Compiling C object tests/test_virgl_gbm_resources.p/test_virgl_gbm_resources.c.o
[75/142] Compiling C object src/libvirgl.a.p/virgl_context.c.o
[76/142] Compiling C object tests/test_fuzzer_formats.p/test_fuzzer_formats.c.o
[77/142] Compiling C object src/libvirgl.a.p/virgl_util.c.o
[78/142] Compiling C object src/libvirgl.a.p/virgl_resource.c.o
[79/142] Compiling C object src/libvirgl.a.p/virgl_fence.c.o
[80/142] Compiling C object src/libvirgl.a.p/vrend_vrend_tweaks.c.o
[81/142] Compiling C object src/libvirgl.a.p/vrend_vrend_object.c.o
[82/142] Compiling C object src/libvirgl.a.p/vrend_vrend_debug.c.o
[83/142] Compiling C object src/libvirgl.a.p/vrend_vrend_formats.c.o
[84/142] Compiling C object src/libvirgl.a.p/vrend_vrend_blitter.c.o
[85/142] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys.c.o
[86/142] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_gbm.c.o
[87/142] Compiling C object src/libvirgl.a.p/vrend_vrend_decode.c.o
[88/142] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_egl.c.o
[89/142] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_glx.c.o
[90/142] Compiling C object src/libvirgl.a.p/venus_vkr_allocator.c.o
[91/142] Compiling C object src/libvirgl.a.p/vrend_vrend_venus_interop.c.o
[92/142] Compiling C object src/libvirgl.a.p/venus_vkr_acceleration_structure.c.o
[93/142] Compiling C object src/libvirgl.a.p/venus_vkr_buffer.c.o
[94/142] Compiling C object src/libvirgl.a.p/venus_vkr_cs.c.o
[95/142] Compiling C object src/libvirgl.a.p/venus_vkr_common.c.o
[96/142] Compiling C object src/libvirgl.a.p/vrend_vrend_shader.c.o
[97/142] Compiling C object src/libvirgl.a.p/venus_vkr_descriptor_heap.c.o
[98/142] Compiling C object src/libvirgl.a.p/venus_vkr_descriptor_set.c.o
[99/142] Compiling C object src/libvirgl.a.p/venus_vkr_host_copy.c.o
[100/142] Compiling C object src/libvirgl.a.p/venus_vkr_device_memory.c.o
[101/142] Compiling C object src/libvirgl.a.p/venus_vkr_command_buffer.c.o
[102/142] Compiling C object src/libvirgl.a.p/vrend_vrend_renderer.c.o
[103/142] Compiling C object src/libvirgl.a.p/venus_vkr_image.c.o
[104/142] Compiling C object src/libvirgl.a.p/venus_vkr_library.c.o
[105/142] Compiling C object src/libvirgl.a.p/venus_vkr_instance.c.o
[106/142] Compiling C object src/libvirgl.a.p/venus_vkr_query_pool.c.o
[107/142] Compiling C object src/libvirgl.a.p/venus_vkr_pipeline.c.o
[108/142] Compiling C object src/libvirgl.a.p/venus_vkr_renderer.c.o
[109/142] Compiling C object src/libvirgl.a.p/venus_vkr_render_pass.c.o
[110/142] Compiling C object src/libvirgl.a.p/venus_vkr_queue.c.o
[111/142] Compiling C object src/libvirgl.a.p/drm_drm_context.c.o
[112/142] Compiling C object src/libvirgl.a.p/drm_drm_fence.c.o
[113/142] Compiling C object src/libvirgl.a.p/drm_drm_renderer.c.o
[114/142] Compiling C object src/libvirgl.a.p/drm_drm_util.c.o
[115/142] Compiling C object src/libvirgl.a.p/proxy_proxy_client.c.o
[116/142] Compiling C object src/libvirgl.a.p/proxy_proxy_common.c.o
[117/142] Compiling C object src/libvirgl.a.p/proxy_proxy_renderer.c.o
[118/142] Compiling C object src/libvirgl.a.p/proxy_proxy_context.c.o
[119/142] Compiling C object src/libvirgl.a.p/drm_amdgpu_amdgpu_renderer.c.o
[120/142] Compiling C object src/libvirgl.a.p/proxy_proxy_server.c.o
[121/142] Compiling C object src/libvirglrenderer.so.1.11.0.p/meson-generated_.._gallium_u_format_table.c.o
[122/142] Compiling C object src/libvirgl.a.p/proxy_proxy_socket.c.o
[123/142] Compiling C object src/libvirgl.a.p/venus_vkr_device.c.o
[124/142] Compiling C object src/libvirglrenderer.so.1.11.0.p/virglrenderer.c.o
[125/142] Compiling C object src/libvirgl.a.p/venus_vkr_physical_device.c.o
[126/142] Compiling C object src/libvirgl.a.p/venus_vkr_context.c.o
[127/142] Compiling C object src/libvirgl.a.p/venus_vkr_ring.c.o
[128/142] Compiling C object src/libvirgl.a.p/venus_vkr_transport.c.o
[129/142] Linking static target src/libvirgl.a
[130/142] Linking target src/libvirglrenderer.so.1.11.0
[131/142] Generating symbol file src/libvirglrenderer.so.1.11.0.p/libvirglrenderer.so.1.11.0.symbols
[132/142] Linking target tests/test_virgl_init
[133/142] Linking target tests/test_virgl_resource
[134/142] Linking target vtest/virgl_test_server
[135/142] Linking target tests/test_virgl_fence
[136/142] Linking target tests/test_virgl_cursor
[137/142] Linking target tests/test_virgl_transfer
[138/142] Linking target tests/test_virgl_cmd
[139/142] Linking target tests/test_virgl_strbuf
[140/142] Linking target tests/test_virgl_gbm_resources
[141/142] Linking target server/virgl_render_server
[142/142] Linking target tests/test_fuzzer_formats
INFO: autodetecting backend as ninja
INFO: calculating backend command to run: /usr/local/bin/ninja -j 8
+ meson install
+ /usr/bin/ninja -j8 -C /w/ci/amdgpu-patched/_build
ninja: Entering directory `/w/ci/amdgpu-patched/_build'
[1/37] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
Installing src/libvirglrenderer.so.1.11.0 to /w/ci/amdgpu-patched/install/lib
Installing vtest/virgl_test_server to /w/ci/amdgpu-patched/install/bin
Installing server/virgl_render_server to /w/ci/amdgpu-patched/install/libexec
Installing /w/ci/amdgpu-patched/src/virglrenderer.h to /w/ci/amdgpu-patched/install/include/virgl
Installing /w/ci/amdgpu-patched/_build/meson-private/virglrenderer.pc to /w/ci/amdgpu-patched/install/lib/pkgconfig
Installing /w/ci/amdgpu-patched/_build/src/virgl-version.h to /w/ci/amdgpu-patched/install/include/virgl
Installing symlink pointing to libvirglrenderer.so.1.11.0 to /w/ci/amdgpu-patched/install/lib/libvirglrenderer.so.1
Installing symlink pointing to libvirglrenderer.so.1 to /w/ci/amdgpu-patched/install/lib/libvirglrenderer.so
+ '[' -n '' ']'
+ popd
/w/ci/amdgpu-patched
+ exit 0
meson-log warning lines: 2
JOB amdgpu tree patched rc=0 end=2026-12-14T18:16:59Z

# ===== mesa check meson
$ EXTRA_OPTION='-D werror=true' TEST_SUITE=make-check-meson CC=clang-19 .gitlab-ci/meson/build.sh
date=2026-12-14T18:17:00Z image=registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a
tree patched = 3e917e432994e574d2e19345cb61130eae45f021 drm/amdgpu: Validate blob size of GEM buffers (tree 798e8e38ebae66c3985c215412445c2cccc4ee20) job=check-meson
+ CROSS_FILE=/cross_file-.txt
+ test -n 19
+ LLVM_CONFIG=llvm-config-19
++ which llvm-config-19
+ echo -e '[binaries]\nllvm-config = '\''/usr/bin/llvm-config-19'\'''
+ '[' -n '' ']'
+ llvm-config-19 --version
19.1.7
+ '[' -n '' ']'
+ case $CI_JOB_NAME in
+ test -f /usr/bin/time -a -f /usr/bin/strace
+ MESON_TEST_ARGS+=--wrapper=/w/ci/check-meson-patched/.gitlab-ci/meson/time-strace.sh
+ RET=0
++ pwd
+ RESULTS_DIR=/w/ci/check-meson-patched/results/make-check-meson
+ rm -rf _build
+ meson_subprojects=(venus-protocol ${FORCE_FALLBACK_FOR:-})
++ comma_separated venus-protocol
++ local IFS=,
++ echo venus-protocol
++ no_werror venus-protocol
++ for i in $*
++ echo '-Dvenus-protocol:werror=false '
++ pwd
++ echo -n
++ echo -n
+ meson setup _build --native-file=native.file --wrap-mode=nofallback --force-fallback-for venus-protocol -Dvenus-protocol:werror=false -D prefix=/w/ci/check-meson-patched/install -D libdir=lib -D buildtype=debug -D c_args= -D cpp_args= -D tests=true -D render-server-worker=process -D venus=true -Dtracing=none --fatal-meson-warnings -D werror=true
Cloning into 'venus-protocol-1.1.3'...
+ /usr/bin/ninja -j8 -t compdb -x c_COMPILER_FOR_BUILD c_COMPILER_FOR_BUILD_RSP c_PCH_FOR_BUILD c_PCH_FOR_BUILD_RSP c_COMPILER c_COMPILER_RSP c_PCH c_PCH_RSP
The Meson build system
Version: 1.9.2
Source dir: /w/ci/check-meson-patched
Build dir: /w/ci/check-meson-patched/_build
Build type: native build
Project name: virglrenderer
Project version: 1.3.0
C compiler for the host machine: clang-19 (clang 19.1.7 "Debian clang version 19.1.7 (3+b1)")
C linker for the host machine: clang-19 ld.mold 2.40.1
Host machine cpu family: x86_64
Host machine cpu: x86_64
Compiler for C supports arguments -Werror=enum-int-mismatch: NO 
Compiler for C supports arguments -Werror=implicit-function-declaration: YES 
Compiler for C supports arguments -Werror=missing-prototypes: YES 
Compiler for C supports arguments -Werror=pedantic: YES 
Compiler for C supports arguments -Wmissing-prototypes: YES 
Compiler for C supports arguments -Werror=incompatible-pointer-types: YES 
Compiler for C supports arguments -Werror=int-to-pointer-cast: YES 
Compiler for C supports arguments -Werror=switch: YES 
Compiler for C supports arguments -Wno-overlength-strings: YES 
Compiler for C supports arguments -Wno-missing-field-initializers: YES 
Compiler for C supports arguments -Werror=format: YES 
Compiler for C supports arguments -fvisibility=hidden: YES 
Compiler for C supports arguments -fno-strict-aliasing: YES 
Program python3 found: YES (/usr/bin/python3)
Run-time dependency threads found: YES
Found pkg-config: YES (/usr/bin/pkg-config) 1.8.1
Run-time dependency epoxy found: YES 1.5.10
Library m found: YES
Checking for function "dlopen" : YES 
Run-time dependency libdrm found: YES 2.4.133
Run-time dependency libdrm_amdgpu found: YES 2.4.133
Has header "sys/uio.h" : YES 
Has header "dlfcn.h" : YES 
Checking for function "pthread_setaffinity_np" with dependency threads: YES 
Has header "pthread_np.h" : NO 
Has header "sys/eventfd.h" : YES 
Has header "sys/select.h" : YES 
Has header "linux/dma-buf.h" : YES 
Has header "linux/udmabuf.h" : YES 
Checking for function "bswap32" : YES 
Checking for function "bswap64" : YES 
Checking for function "clz" : YES 
Checking for function "clzll" : YES 
Checking for function "expect" : YES 
Checking for function "ffs" : YES 
Checking for function "ffsll" : YES 
Checking for function "popcount" : YES 
Checking for function "popcountll" : YES 
Checking for function "types_compatible_p" : YES 
Checking for function "unreachable" : YES 
Compiler for C supports function attribute const: YES 
Compiler for C supports function attribute flatten: YES 
Compiler for C supports function attribute format: YES 
Compiler for C supports function attribute malloc: YES 
Compiler for C supports function attribute noreturn: YES 
Compiler for C supports function attribute packed: YES 
Compiler for C supports function attribute pure: YES 
Compiler for C supports function attribute returns_nonnull: YES 
Compiler for C supports function attribute unused: YES 
Compiler for C supports function attribute warn_unused_result: YES 
Compiler for C supports function attribute weak: YES 
Compiler for C supports function attribute aligned: YES 
Checking for function "memfd_create" : YES 
Checking for function "strtok_r" : YES 
Checking for function "timespec_get" : YES 
Has header "epoxy/egl.h" with dependency epoxy: YES 
Run-time dependency gbm found: YES 25.1.0~git20250303.b6b819-1
Has header "sys/mman.h" : YES 
Has header "epoxy/glx.h" with dependency epoxy: YES 
Run-time dependency x11 found: YES 1.8.12
Header "stdlib.h" has symbol "__STDC_NO_VLA__" : NO 
Looking for a fallback subproject for the dependency venus-protocol because:
Use of fallback dependencies is forced.

Executing subproject venus-protocol 

venus-protocol| Project name: venus-protocol
venus-protocol| Project version: 1.1.3
venus-protocol| C compiler for the host machine: clang-19 (clang 19.1.7 "Debian clang version 19.1.7 (3+b1)")
venus-protocol| C linker for the host machine: clang-19 ld.mold 2.40.1
venus-protocol| Program python3 (mako) found: YES (/usr/bin/python3) modules: mako
venus-protocol| Build targets in project: 3
venus-protocol| Subproject venus-protocol finished.

Dependency venus-protocol from subproject subprojects/venus-protocol-1.1.3 found: YES 1.1.3
Configuring config.h using configuration
Program python3 (yaml) found: YES (/usr/bin/python3) modules: yaml
Configuring virgl-version.h using configuration
Run-time dependency check found: YES 0.15.2
Build targets in project: 23

virglrenderer 1.3.0

  Directories
    prefix               : /w/ci/check-meson-patched/install
    libdir               : lib

  Configuration
    c_args               : 
    vrend                : true
    egl                  : true
    glx                  : true
    gbm                  : true
    venus                : true
    drm-amdgpu           : false
    drm-asahi            : false
    drm-i915             : false
    drm-panfrost         : false
    drm-panthor          : false
    drm-msm              : false
    render server mode   : process
    render server worker : process
    video                : false
    tests                : true
    fuzzer               : false
    tracing              : none
    unstable-apis        : false

  Subprojects
    venus-protocol       : YES

  User defined options
    Native files         : native.file
    buildtype            : debug
    c_args               : 
    cpp_args             : 
    force_fallback_for   : venus-protocol
    libdir               : lib
    prefix               : /w/ci/check-meson-patched/install
    render-server-worker : process
    tests                : true
    tracing              : none
    venus                : true
    venus-protocol:werror: false
    werror               : true
    wrap_mode            : nofallback

Found ninja-1.12.1 at /usr/local/bin/ninja
+ pushd _build
/w/ci/check-meson-patched/_build /w/ci/check-meson-patched
+ meson compile -j 8
+ /usr/bin/ninja -j8 -j 8
[1/137] Compiling C object src/mesa/libmesa.a.p/util_bitscan.c.o
[2/137] Generating src/venus_codegen with a custom command
[3/137] Compiling C object src/mesa/libmesa.a.p/util_os_misc.c.o
[4/137] Compiling C object src/mesa/libmesa.a.p/util_os_file.c.o
[5/137] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
[6/137] Compiling C object src/mesa/libmesa.a.p/util_hash_table.c.o
[7/137] Compiling C object src/mesa/libmesa.a.p/util_u_hash_table.c.o
[8/137] Compiling C object src/mesa/libmesa.a.p/util_u_debug.c.o
[9/137] Compiling C object src/mesa/libmesa.a.p/util_ralloc.c.o
[10/137] Compiling C object src/mesa/libmesa.a.p/util_anon_file.c.o
[11/137] Compiling C object src/mesa/libmesa.a.p/util_u_cpu_detect.c.o
[12/137] Compiling C object src/mesa/libmesa.a.p/util_u_math.c.o
[13/137] Generating src/gallium/u_format_gen.h with a custom command (wrapped by meson to capture output)
[14/137] Generating src/gallium/u_format_table.c with a custom command (wrapped by meson to capture output)
[15/137] Linking static target src/mesa/libmesa.a
[16/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_debug_describe.c.o
[17/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_cso_cache_cso_hash.c.o
[18/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_texture.c.o
[19/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_cso_cache_cso_cache.c.o
[20/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_format.c.o
[21/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_parse.c.o
[22/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_info.c.o
[23/137] Compiling C object src/gallium/libgallium.a.p/meson-generated_.._u_format_table.c.o
[24/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_dump.c.o
[25/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_build.c.o
[26/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_scan.c.o
[27/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_strings.c.o
[28/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_iterate.c.o
[29/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_util.c.o
[30/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_sanity.c.o
[31/137] Compiling C object vtest/libvtest.a.p/util.c.o
[32/137] Compiling C object vtest/libvtest.a.p/threadpool.c.o
[33/137] Compiling C object vtest/libvtest.a.p/vtest_shm.c.o
[34/137] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_text.c.o
[35/137] Linking static target src/gallium/libgallium.a
[36/137] Compiling C object vtest/libvtest.a.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[37/137] Compiling C object vtest/virgl_test_server.p/vtest_main.c.o
[38/137] Compiling C object vtest/libvtest.a.p/vtest_server.c.o
[39/137] Compiling C object tests/libvrtest.a.p/testvirgl.c.o
[40/137] Compiling C object tests/libvrtest.a.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[41/137] Compiling C object server/virgl_render_server.p/main.c.o
[42/137] Compiling C object tests/libvrtest.a.p/testvirgl_encode.c.o
[43/137] Compiling C object vtest/libvtest.a.p/vtest_renderer.c.o
[44/137] Compiling C object vtest/virgl_test_server.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[45/137] Compiling C object server/virgl_render_server.p/render_common.c.o
[46/137] Linking static target vtest/libvtest.a
[47/137] Compiling C object server/virgl_render_server.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[48/137] Linking static target tests/libvrtest.a
[49/137] Compiling C object server/virgl_render_server.p/render_server.c.o
[50/137] Compiling C object server/virgl_render_server.p/render_state.c.o
[51/137] Compiling C object server/virgl_render_server.p/render_socket.c.o
[52/137] Compiling C object server/virgl_render_server.p/render_worker.c.o
[53/137] Compiling C object server/virgl_render_server.p/render_context.c.o
[54/137] Compiling C object server/virgl_render_server.p/render_client.c.o
[55/137] Compiling C object tests/test_virgl_fence.p/test_virgl_fence.c.o
[56/137] Compiling C object tests/test_virgl_init.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[57/137] Compiling C object tests/test_virgl_resource.p/test_virgl_resource.c.o
[58/137] Compiling C object tests/test_virgl_init.p/test_virgl_init.c.o
[59/137] Compiling C object tests/test_virgl_fence.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[60/137] Compiling C object tests/test_virgl_resource.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[61/137] Compiling C object tests/test_virgl_transfer.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[62/137] Compiling C object tests/test_virgl_cursor.p/test_virgl_cursor.c.o
[63/137] Compiling C object tests/test_virgl_transfer.p/test_virgl_transfer.c.o
[64/137] Compiling C object tests/test_virgl_cmd.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[65/137] Compiling C object tests/test_virgl_cursor.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[66/137] Compiling C object tests/test_virgl_cmd.p/test_virgl_cmd.c.o
[67/137] Compiling C object tests/test_virgl_strbuf.p/test_virgl_strbuf.c.o
[68/137] Compiling C object tests/test_virgl_strbuf.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[69/137] Compiling C object tests/test_virgl_gbm_resources.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[70/137] Compiling C object tests/test_fuzzer_formats.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[71/137] Compiling C object tests/test_fuzzer_formats.p/test_fuzzer_formats.c.o
[72/137] Compiling C object tests/test_virgl_gbm_resources.p/test_virgl_gbm_resources.c.o
[73/137] Generating subprojects/venus-protocol-1.1.3/vn_protocol_renderer with a custom command
[74/137] Compiling C object src/libvirgl.a.p/virgl_iov.c.o
[75/137] Compiling C object src/libvirgl.a.p/virgl_resource.c.o
[76/137] Compiling C object src/libvirgl.a.p/virgl_context.c.o
[77/137] Compiling C object src/libvirgl.a.p/virgl_fence.c.o
[78/137] Compiling C object src/libvirgl.a.p/virgl_util.c.o
[79/137] Compiling C object src/libvirgl.a.p/vrend_vrend_object.c.o
[80/137] Compiling C object src/libvirgl.a.p/meson-generated_.._gallium_u_format_table.c.o
[81/137] Compiling C object src/libvirgl.a.p/vrend_vrend_debug.c.o
[82/137] Compiling C object src/libvirgl.a.p/vrend_vrend_tweaks.c.o
[83/137] Compiling C object src/libvirgl.a.p/vrend_vrend_blitter.c.o
[84/137] Compiling C object src/libvirgl.a.p/vrend_vrend_formats.c.o
[85/137] Compiling C object src/libvirgl.a.p/vrend_vrend_decode.c.o
[86/137] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys.c.o
[87/137] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_gbm.c.o
[88/137] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_egl.c.o
[89/137] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_glx.c.o
[90/137] Compiling C object src/libvirgl.a.p/vrend_vrend_venus_interop.c.o
[91/137] Compiling C object src/libvirgl.a.p/venus_vkr_allocator.c.o
[92/137] Compiling C object src/libvirgl.a.p/vrend_vrend_shader.c.o
[93/137] Compiling C object src/libvirgl.a.p/venus_vkr_acceleration_structure.c.o
[94/137] Compiling C object src/libvirgl.a.p/venus_vkr_common.c.o
[95/137] Compiling C object src/libvirgl.a.p/venus_vkr_cs.c.o
[96/137] Compiling C object src/libvirgl.a.p/vrend_vrend_renderer.c.o
[97/137] Compiling C object src/libvirgl.a.p/venus_vkr_buffer.c.o
[98/137] Compiling C object src/libvirgl.a.p/venus_vkr_descriptor_heap.c.o
[99/137] Compiling C object src/libvirgl.a.p/venus_vkr_command_buffer.c.o
[100/137] Compiling C object src/libvirgl.a.p/venus_vkr_descriptor_set.c.o
[101/137] Compiling C object src/libvirgl.a.p/venus_vkr_device_memory.c.o
[102/137] Compiling C object src/libvirgl.a.p/venus_vkr_library.c.o
[103/137] Compiling C object src/libvirgl.a.p/venus_vkr_device.c.o
[104/137] Compiling C object src/libvirgl.a.p/venus_vkr_instance.c.o
[105/137] Compiling C object src/libvirgl.a.p/venus_vkr_host_copy.c.o
[106/137] Compiling C object src/libvirgl.a.p/venus_vkr_image.c.o
[107/137] Compiling C object src/libvirgl.a.p/venus_vkr_query_pool.c.o
[108/137] Compiling C object src/libvirgl.a.p/venus_vkr_physical_device.c.o
[109/137] Compiling C object src/libvirgl.a.p/venus_vkr_render_pass.c.o
[110/137] Compiling C object src/libvirgl.a.p/venus_vkr_pipeline.c.o
[111/137] Compiling C object src/libvirgl.a.p/proxy_proxy_client.c.o
[112/137] Compiling C object src/libvirgl.a.p/venus_vkr_queue.c.o
[113/137] Compiling C object src/libvirgl.a.p/proxy_proxy_common.c.o
[114/137] Compiling C object src/libvirgl.a.p/venus_vkr_renderer.c.o
[115/137] Compiling C object src/libvirgl.a.p/proxy_proxy_renderer.c.o
[116/137] Compiling C object src/libvirgl.a.p/proxy_proxy_server.c.o
[117/137] Compiling C object src/libvirgl.a.p/proxy_proxy_context.c.o
[118/137] Compiling C object src/libvirgl.a.p/proxy_proxy_socket.c.o
[119/137] Compiling C object src/libvirglrenderer.so.1.11.0.p/meson-generated_.._gallium_u_format_table.c.o
[120/137] Compiling C object src/libvirglrenderer.so.1.11.0.p/virglrenderer.c.o
[121/137] Compiling C object src/libvirgl.a.p/venus_vkr_context.c.o
[122/137] Compiling C object src/libvirgl.a.p/venus_vkr_ring.c.o
[123/137] Compiling C object src/libvirgl.a.p/venus_vkr_transport.c.o
[124/137] Linking static target src/libvirgl.a
[125/137] Linking target src/libvirglrenderer.so.1.11.0
[126/137] Generating symbol file src/libvirglrenderer.so.1.11.0.p/libvirglrenderer.so.1.11.0.symbols
[127/137] Linking target tests/test_virgl_cursor
[128/137] Linking target tests/test_virgl_resource
[129/137] Linking target tests/test_virgl_fence
[130/137] Linking target tests/test_virgl_transfer
[131/137] Linking target tests/test_virgl_init
[132/137] Linking target vtest/virgl_test_server
[133/137] Linking target server/virgl_render_server
[134/137] Linking target tests/test_virgl_cmd
[135/137] Linking target tests/test_virgl_strbuf
[136/137] Linking target tests/test_fuzzer_formats
[137/137] Linking target tests/test_virgl_gbm_resources
INFO: autodetecting backend as ninja
INFO: calculating backend command to run: /usr/local/bin/ninja -j 8
+ meson install
+ /usr/bin/ninja -j8 -C /w/ci/check-meson-patched/_build
ninja: Entering directory `/w/ci/check-meson-patched/_build'
[1/37] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
Installing src/libvirglrenderer.so.1.11.0 to /w/ci/check-meson-patched/install/lib
Installing vtest/virgl_test_server to /w/ci/check-meson-patched/install/bin
Installing server/virgl_render_server to /w/ci/check-meson-patched/install/libexec
Installing /w/ci/check-meson-patched/src/virglrenderer.h to /w/ci/check-meson-patched/install/include/virgl
Installing /w/ci/check-meson-patched/_build/meson-private/virglrenderer.pc to /w/ci/check-meson-patched/install/lib/pkgconfig
Installing /w/ci/check-meson-patched/_build/src/virgl-version.h to /w/ci/check-meson-patched/install/include/virgl
Installing symlink pointing to libvirglrenderer.so.1.11.0 to /w/ci/check-meson-patched/install/lib/libvirglrenderer.so.1
Installing symlink pointing to libvirglrenderer.so.1 to /w/ci/check-meson-patched/install/lib/libvirglrenderer.so
+ '[' -n make-check-meson ']'
+ VRENDTEST_USE_EGL_SURFACELESS=1
+ meson test --num-processes 8
+ /usr/bin/ninja -j8 -C /w/ci/check-meson-patched/_build meson-test-prereq
ninja: Entering directory `/w/ci/check-meson-patched/_build'
[1/34] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
1/9 virglrenderer:test_virgl_strbuf        OK              0.01s
2/9 virglrenderer:test_virgl_fence         OK              0.36s
3/9 virglrenderer:test_virgl_cursor        OK              0.86s
4/9 virglrenderer:test_virgl_init          OK              2.46s
5/9 virglrenderer:test_virgl_cmd           OK              2.93s
6/9 virglrenderer:test_virgl_resource      OK              7.22s
7/9 virglrenderer:test_virgl_transfer      OK              9.95s
8/9 virglrenderer:test_virgl_gbm_resources OK              0.04s
9/9 virglrenderer:test_fuzzer_formats      OK              0.01s

Ok:                9   
Fail:              0   

Full log written to /w/ci/check-meson-patched/_build/meson-logs/testlog.txt
+ mkdir -p /w/ci/check-meson-patched/results/make-check-meson
+ mv -f meson-logs/testlog.txt /w/ci/check-meson-patched/results/make-check-meson/
/w/ci/check-meson-patched
+ popd
+ exit 0
Ok:                9   
Fail:              0   
meson-log warning lines: 0
JOB check-meson tree patched rc=0 end=2026-12-14T18:17:17Z

# ===== amdgpu renderer with -Werror, then meson test (not a CI job)
$ EXTRA_OPTION='-D werror=true -D drm-renderers=amdgpu-experimental' TEST_SUITE=make-check-amdgpu CC=clang-19 .gitlab-ci/meson/build.sh
date=2026-12-14T18:17:17Z image=registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a
tree patched = 3e917e432994e574d2e19345cb61130eae45f021 drm/amdgpu: Validate blob size of GEM buffers (tree 798e8e38ebae66c3985c215412445c2cccc4ee20) job=amdgpu-werror-tests
+ CROSS_FILE=/cross_file-.txt
+ test -n 19
+ LLVM_CONFIG=llvm-config-19
++ which llvm-config-19
+ echo -e '[binaries]\nllvm-config = '\''/usr/bin/llvm-config-19'\'''
+ '[' -n '' ']'
+ llvm-config-19 --version
19.1.7
+ '[' -n '' ']'
+ case $CI_JOB_NAME in
+ test -f /usr/bin/time -a -f /usr/bin/strace
+ MESON_TEST_ARGS+=--wrapper=/w/ci/amdgpu-werror-tests-patched/.gitlab-ci/meson/time-strace.sh
+ RET=0
++ pwd
+ RESULTS_DIR=/w/ci/amdgpu-werror-tests-patched/results/make-check-amdgpu
+ rm -rf _build
+ meson_subprojects=(venus-protocol ${FORCE_FALLBACK_FOR:-})
++ comma_separated venus-protocol
++ local IFS=,
++ echo venus-protocol
++ no_werror venus-protocol
++ for i in $*
++ echo '-Dvenus-protocol:werror=false '
++ pwd
++ echo -n
++ echo -n
+ meson setup _build --native-file=native.file --wrap-mode=nofallback --force-fallback-for venus-protocol -Dvenus-protocol:werror=false -D prefix=/w/ci/amdgpu-werror-tests-patched/install -D libdir=lib -D buildtype=debug -D c_args= -D cpp_args= -D tests=true -D render-server-worker=process -D venus=true -Dtracing=none --fatal-meson-warnings -D werror=true -D drm-renderers=amdgpu-experimental
Cloning into 'venus-protocol-1.1.3'...
+ /usr/bin/ninja -j8 -t compdb -x c_COMPILER_FOR_BUILD c_COMPILER_FOR_BUILD_RSP c_PCH_FOR_BUILD c_PCH_FOR_BUILD_RSP c_COMPILER c_COMPILER_RSP c_PCH c_PCH_RSP
The Meson build system
Version: 1.9.2
Source dir: /w/ci/amdgpu-werror-tests-patched
Build dir: /w/ci/amdgpu-werror-tests-patched/_build
Build type: native build
Project name: virglrenderer
Project version: 1.3.0
C compiler for the host machine: clang-19 (clang 19.1.7 "Debian clang version 19.1.7 (3+b1)")
C linker for the host machine: clang-19 ld.mold 2.40.1
Host machine cpu family: x86_64
Host machine cpu: x86_64
Compiler for C supports arguments -Werror=enum-int-mismatch: NO 
Compiler for C supports arguments -Werror=implicit-function-declaration: YES 
Compiler for C supports arguments -Werror=missing-prototypes: YES 
Compiler for C supports arguments -Werror=pedantic: YES 
Compiler for C supports arguments -Wmissing-prototypes: YES 
Compiler for C supports arguments -Werror=incompatible-pointer-types: YES 
Compiler for C supports arguments -Werror=int-to-pointer-cast: YES 
Compiler for C supports arguments -Werror=switch: YES 
Compiler for C supports arguments -Wno-overlength-strings: YES 
Compiler for C supports arguments -Wno-missing-field-initializers: YES 
Compiler for C supports arguments -Werror=format: YES 
Compiler for C supports arguments -fvisibility=hidden: YES 
Compiler for C supports arguments -fno-strict-aliasing: YES 
Program python3 found: YES (/usr/bin/python3)
Run-time dependency threads found: YES
Found pkg-config: YES (/usr/bin/pkg-config) 1.8.1
Run-time dependency epoxy found: YES 1.5.10
Library m found: YES
Checking for function "dlopen" : YES 
Run-time dependency libdrm found: YES 2.4.133
Run-time dependency libdrm_amdgpu found: YES 2.4.133
Has header "sys/uio.h" : YES 
Has header "dlfcn.h" : YES 
Checking for function "pthread_setaffinity_np" with dependency threads: YES 
Has header "pthread_np.h" : NO 
Has header "sys/eventfd.h" : YES 
Has header "sys/select.h" : YES 
Has header "linux/dma-buf.h" : YES 
Has header "linux/udmabuf.h" : YES 
Checking for function "bswap32" : YES 
Checking for function "bswap64" : YES 
Checking for function "clz" : YES 
Checking for function "clzll" : YES 
Checking for function "expect" : YES 
Checking for function "ffs" : YES 
Checking for function "ffsll" : YES 
Checking for function "popcount" : YES 
Checking for function "popcountll" : YES 
Checking for function "types_compatible_p" : YES 
Checking for function "unreachable" : YES 
Compiler for C supports function attribute const: YES 
Compiler for C supports function attribute flatten: YES 
Compiler for C supports function attribute format: YES 
Compiler for C supports function attribute malloc: YES 
Compiler for C supports function attribute noreturn: YES 
Compiler for C supports function attribute packed: YES 
Compiler for C supports function attribute pure: YES 
Compiler for C supports function attribute returns_nonnull: YES 
Compiler for C supports function attribute unused: YES 
Compiler for C supports function attribute warn_unused_result: YES 
Compiler for C supports function attribute weak: YES 
Compiler for C supports function attribute aligned: YES 
Checking for function "memfd_create" : YES 
Checking for function "strtok_r" : YES 
Checking for function "timespec_get" : YES 
Has header "epoxy/egl.h" with dependency epoxy: YES 
Run-time dependency gbm found: YES 25.1.0~git20250303.b6b819-1
Has header "sys/mman.h" : YES 
Has header "epoxy/glx.h" with dependency epoxy: YES 
Run-time dependency x11 found: YES 1.8.12
Header "stdlib.h" has symbol "__STDC_NO_VLA__" : NO 
Looking for a fallback subproject for the dependency venus-protocol because:
Use of fallback dependencies is forced.

Executing subproject venus-protocol 

venus-protocol| Project name: venus-protocol
venus-protocol| Project version: 1.1.3
venus-protocol| C compiler for the host machine: clang-19 (clang 19.1.7 "Debian clang version 19.1.7 (3+b1)")
venus-protocol| C linker for the host machine: clang-19 ld.mold 2.40.1
venus-protocol| Program python3 (mako) found: YES (/usr/bin/python3) modules: mako
venus-protocol| Build targets in project: 3
venus-protocol| Subproject venus-protocol finished.

Dependency venus-protocol from subproject subprojects/venus-protocol-1.1.3 found: YES 1.1.3
Configuring config.h using configuration
Program python3 (yaml) found: YES (/usr/bin/python3) modules: yaml
Configuring virgl-version.h using configuration
Run-time dependency check found: YES 0.15.2
Build targets in project: 23

virglrenderer 1.3.0

  Directories
    prefix               : /w/ci/amdgpu-werror-tests-patched/install
    libdir               : lib

  Configuration
    c_args               : 
    vrend                : true
    egl                  : true
    glx                  : true
    gbm                  : true
    venus                : true
    drm-amdgpu           : true
    drm-asahi            : false
    drm-i915             : false
    drm-panfrost         : false
    drm-panthor          : false
    drm-msm              : false
    render server mode   : process
    render server worker : process
    video                : false
    tests                : true
    fuzzer               : false
    tracing              : none
    unstable-apis        : false

  Subprojects
    venus-protocol       : YES

  User defined options
    Native files         : native.file
    buildtype            : debug
    c_args               : 
    cpp_args             : 
    drm-renderers        : amdgpu-experimental
    force_fallback_for   : venus-protocol
    libdir               : lib
    prefix               : /w/ci/amdgpu-werror-tests-patched/install
    render-server-worker : process
    tests                : true
    tracing              : none
    venus                : true
    venus-protocol:werror: false
    werror               : true
    wrap_mode            : nofallback

Found ninja-1.12.1 at /usr/local/bin/ninja
+ pushd _build
/w/ci/amdgpu-werror-tests-patched/_build /w/ci/amdgpu-werror-tests-patched
+ meson compile -j 8
+ /usr/bin/ninja -j8 -j 8
[1/142] Generating src/venus_codegen with a custom command
[2/142] Compiling C object src/mesa/libmesa.a.p/util_bitscan.c.o
[3/142] Compiling C object src/mesa/libmesa.a.p/util_os_file.c.o
[4/142] Compiling C object src/mesa/libmesa.a.p/util_os_misc.c.o
[5/142] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
[6/142] Compiling C object src/mesa/libmesa.a.p/util_u_hash_table.c.o
[7/142] Compiling C object src/mesa/libmesa.a.p/util_hash_table.c.o
[8/142] Compiling C object src/mesa/libmesa.a.p/util_ralloc.c.o
[9/142] Compiling C object src/mesa/libmesa.a.p/util_u_cpu_detect.c.o
[10/142] Compiling C object src/mesa/libmesa.a.p/util_u_debug.c.o
[11/142] Compiling C object src/mesa/libmesa.a.p/util_anon_file.c.o
[12/142] Compiling C object src/mesa/libmesa.a.p/util_u_math.c.o
[13/142] Generating src/gallium/u_format_table.c with a custom command (wrapped by meson to capture output)
[14/142] Linking static target src/mesa/libmesa.a
[15/142] Generating src/gallium/u_format_gen.h with a custom command (wrapped by meson to capture output)
[16/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_texture.c.o
[17/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_cso_cache_cso_cache.c.o
[18/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_debug_describe.c.o
[19/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_cso_cache_cso_hash.c.o
[20/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_util_u_format.c.o
[21/142] Compiling C object src/gallium/libgallium.a.p/meson-generated_.._u_format_table.c.o
[22/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_parse.c.o
[23/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_dump.c.o
[24/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_strings.c.o
[25/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_info.c.o
[26/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_build.c.o
[27/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_scan.c.o
[28/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_iterate.c.o
[29/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_sanity.c.o
[30/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_text.c.o
[31/142] Compiling C object vtest/libvtest.a.p/util.c.o
[32/142] Compiling C object src/gallium/libgallium.a.p/auxiliary_tgsi_tgsi_util.c.o
[33/142] Compiling C object vtest/libvtest.a.p/threadpool.c.o
[34/142] Linking static target src/gallium/libgallium.a
[35/142] Compiling C object vtest/libvtest.a.p/vtest_shm.c.o
[36/142] Compiling C object vtest/libvtest.a.p/vtest_server.c.o
[37/142] Compiling C object vtest/libvtest.a.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[38/142] Compiling C object vtest/virgl_test_server.p/vtest_main.c.o
[39/142] Compiling C object tests/libvrtest.a.p/testvirgl.c.o
[40/142] Compiling C object tests/libvrtest.a.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[41/142] Compiling C object server/virgl_render_server.p/main.c.o
[42/142] Compiling C object vtest/virgl_test_server.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[43/142] Compiling C object tests/libvrtest.a.p/testvirgl_encode.c.o
[44/142] Compiling C object server/virgl_render_server.p/render_common.c.o
[45/142] Compiling C object server/virgl_render_server.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[46/142] Compiling C object server/virgl_render_server.p/render_client.c.o
[47/142] Linking static target tests/libvrtest.a
[48/142] Compiling C object vtest/libvtest.a.p/vtest_renderer.c.o
[49/142] Compiling C object server/virgl_render_server.p/render_context.c.o
[50/142] Compiling C object server/virgl_render_server.p/render_socket.c.o
[51/142] Compiling C object server/virgl_render_server.p/render_server.c.o
[52/142] Linking static target vtest/libvtest.a
[53/142] Compiling C object server/virgl_render_server.p/render_state.c.o
[54/142] Compiling C object server/virgl_render_server.p/render_worker.c.o
[55/142] Compiling C object tests/test_virgl_fence.p/test_virgl_fence.c.o
[56/142] Compiling C object tests/test_virgl_resource.p/test_virgl_resource.c.o
[57/142] Compiling C object tests/test_virgl_init.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[58/142] Compiling C object tests/test_virgl_fence.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[59/142] Compiling C object tests/test_virgl_init.p/test_virgl_init.c.o
[60/142] Compiling C object tests/test_virgl_transfer.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[61/142] Compiling C object tests/test_virgl_resource.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[62/142] Compiling C object tests/test_virgl_transfer.p/test_virgl_transfer.c.o
[63/142] Compiling C object tests/test_virgl_cmd.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[64/142] Compiling C object tests/test_virgl_cursor.p/test_virgl_cursor.c.o
[65/142] Compiling C object tests/test_virgl_cursor.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[66/142] Compiling C object tests/test_virgl_cmd.p/test_virgl_cmd.c.o
[67/142] Compiling C object tests/test_virgl_strbuf.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[68/142] Compiling C object tests/test_virgl_strbuf.p/test_virgl_strbuf.c.o
[69/142] Compiling C object tests/test_virgl_gbm_resources.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[70/142] Compiling C object tests/test_fuzzer_formats.p/meson-generated_.._.._src_gallium_u_format_table.c.o
[71/142] Compiling C object tests/test_virgl_gbm_resources.p/test_virgl_gbm_resources.c.o
[72/142] Compiling C object tests/test_fuzzer_formats.p/test_fuzzer_formats.c.o
[73/142] Generating subprojects/venus-protocol-1.1.3/vn_protocol_renderer with a custom command
[74/142] Compiling C object src/libvirgl.a.p/virgl_iov.c.o
[75/142] Compiling C object src/libvirgl.a.p/virgl_resource.c.o
[76/142] Compiling C object src/libvirgl.a.p/virgl_context.c.o
[77/142] Compiling C object src/libvirgl.a.p/virgl_util.c.o
[78/142] Compiling C object src/libvirgl.a.p/virgl_fence.c.o
[79/142] Compiling C object src/libvirgl.a.p/vrend_vrend_object.c.o
[80/142] Compiling C object src/libvirgl.a.p/vrend_vrend_tweaks.c.o
[81/142] Compiling C object src/libvirgl.a.p/meson-generated_.._gallium_u_format_table.c.o
[82/142] Compiling C object src/libvirgl.a.p/vrend_vrend_debug.c.o
[83/142] Compiling C object src/libvirgl.a.p/vrend_vrend_formats.c.o
[84/142] Compiling C object src/libvirgl.a.p/vrend_vrend_decode.c.o
[85/142] Compiling C object src/libvirgl.a.p/vrend_vrend_blitter.c.o
[86/142] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys.c.o
[87/142] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_glx.c.o
[88/142] Compiling C object src/libvirgl.a.p/vrend_vrend_venus_interop.c.o
[89/142] Compiling C object src/libvirgl.a.p/venus_vkr_allocator.c.o
[90/142] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_gbm.c.o
[91/142] Compiling C object src/libvirgl.a.p/vrend_vrend_winsys_egl.c.o
[92/142] Compiling C object src/libvirgl.a.p/vrend_vrend_shader.c.o
[93/142] Compiling C object src/libvirgl.a.p/venus_vkr_buffer.c.o
[94/142] Compiling C object src/libvirgl.a.p/venus_vkr_acceleration_structure.c.o
[95/142] Compiling C object src/libvirgl.a.p/venus_vkr_common.c.o
[96/142] Compiling C object src/libvirgl.a.p/venus_vkr_cs.c.o
[97/142] Compiling C object src/libvirgl.a.p/venus_vkr_command_buffer.c.o
[98/142] Compiling C object src/libvirgl.a.p/vrend_vrend_renderer.c.o
[99/142] Compiling C object src/libvirgl.a.p/venus_vkr_descriptor_heap.c.o
[100/142] Compiling C object src/libvirgl.a.p/venus_vkr_device_memory.c.o
[101/142] Compiling C object src/libvirgl.a.p/venus_vkr_host_copy.c.o
[102/142] Compiling C object src/libvirgl.a.p/venus_vkr_descriptor_set.c.o
[103/142] Compiling C object src/libvirgl.a.p/venus_vkr_library.c.o
[104/142] Compiling C object src/libvirgl.a.p/venus_vkr_instance.c.o
[105/142] Compiling C object src/libvirgl.a.p/venus_vkr_image.c.o
[106/142] Compiling C object src/libvirgl.a.p/venus_vkr_device.c.o
[107/142] Compiling C object src/libvirgl.a.p/venus_vkr_query_pool.c.o
[108/142] Compiling C object src/libvirgl.a.p/venus_vkr_physical_device.c.o
[109/142] Compiling C object src/libvirgl.a.p/venus_vkr_pipeline.c.o
[110/142] Compiling C object src/libvirgl.a.p/venus_vkr_renderer.c.o
[111/142] Compiling C object src/libvirgl.a.p/venus_vkr_render_pass.c.o
[112/142] Compiling C object src/libvirgl.a.p/venus_vkr_queue.c.o
[113/142] Compiling C object src/libvirgl.a.p/drm_drm_context.c.o
[114/142] Compiling C object src/libvirgl.a.p/drm_drm_util.c.o
[115/142] Compiling C object src/libvirgl.a.p/drm_drm_renderer.c.o
[116/142] Compiling C object src/libvirgl.a.p/drm_drm_fence.c.o
[117/142] Compiling C object src/libvirgl.a.p/proxy_proxy_client.c.o
[118/142] Compiling C object src/libvirgl.a.p/proxy_proxy_common.c.o
[119/142] Compiling C object src/libvirgl.a.p/proxy_proxy_server.c.o
[120/142] Compiling C object src/libvirgl.a.p/proxy_proxy_renderer.c.o
[121/142] Compiling C object src/libvirgl.a.p/proxy_proxy_context.c.o
[122/142] Compiling C object src/libvirgl.a.p/proxy_proxy_socket.c.o
[123/142] Compiling C object src/libvirgl.a.p/drm_amdgpu_amdgpu_renderer.c.o
[124/142] Compiling C object src/libvirglrenderer.so.1.11.0.p/meson-generated_.._gallium_u_format_table.c.o
[125/142] Compiling C object src/libvirglrenderer.so.1.11.0.p/virglrenderer.c.o
[126/142] Compiling C object src/libvirgl.a.p/venus_vkr_context.c.o
[127/142] Compiling C object src/libvirgl.a.p/venus_vkr_ring.c.o
[128/142] Compiling C object src/libvirgl.a.p/venus_vkr_transport.c.o
[129/142] Linking static target src/libvirgl.a
[130/142] Linking target src/libvirglrenderer.so.1.11.0
[131/142] Generating symbol file src/libvirglrenderer.so.1.11.0.p/libvirglrenderer.so.1.11.0.symbols
[132/142] Linking target tests/test_virgl_fence
[133/142] Linking target tests/test_virgl_init
[134/142] Linking target tests/test_virgl_cmd
[135/142] Linking target vtest/virgl_test_server
[136/142] Linking target server/virgl_render_server
[137/142] Linking target tests/test_virgl_cursor
[138/142] Linking target tests/test_virgl_resource
[139/142] Linking target tests/test_virgl_transfer
[140/142] Linking target tests/test_virgl_strbuf
[141/142] Linking target tests/test_fuzzer_formats
[142/142] Linking target tests/test_virgl_gbm_resources
INFO: autodetecting backend as ninja
INFO: calculating backend command to run: /usr/local/bin/ninja -j 8
+ meson install
+ /usr/bin/ninja -j8 -C /w/ci/amdgpu-werror-tests-patched/_build
ninja: Entering directory `/w/ci/amdgpu-werror-tests-patched/_build'
[1/37] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
Installing src/libvirglrenderer.so.1.11.0 to /w/ci/amdgpu-werror-tests-patched/install/lib
Installing vtest/virgl_test_server to /w/ci/amdgpu-werror-tests-patched/install/bin
Installing server/virgl_render_server to /w/ci/amdgpu-werror-tests-patched/install/libexec
Installing /w/ci/amdgpu-werror-tests-patched/src/virglrenderer.h to /w/ci/amdgpu-werror-tests-patched/install/include/virgl
Installing /w/ci/amdgpu-werror-tests-patched/_build/meson-private/virglrenderer.pc to /w/ci/amdgpu-werror-tests-patched/install/lib/pkgconfig
Installing /w/ci/amdgpu-werror-tests-patched/_build/src/virgl-version.h to /w/ci/amdgpu-werror-tests-patched/install/include/virgl
Installing symlink pointing to libvirglrenderer.so.1.11.0 to /w/ci/amdgpu-werror-tests-patched/install/lib/libvirglrenderer.so.1
Installing symlink pointing to libvirglrenderer.so.1 to /w/ci/amdgpu-werror-tests-patched/install/lib/libvirglrenderer.so
+ '[' -n make-check-amdgpu ']'
+ VRENDTEST_USE_EGL_SURFACELESS=1
+ meson test --num-processes 8
+ /usr/bin/ninja -j8 -C /w/ci/amdgpu-werror-tests-patched/_build meson-test-prereq
ninja: Entering directory `/w/ci/amdgpu-werror-tests-patched/_build'
[1/34] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
1/9 virglrenderer:test_virgl_strbuf        OK              0.01s
2/9 virglrenderer:test_virgl_fence         OK              0.37s
3/9 virglrenderer:test_virgl_cursor        OK              0.93s
4/9 virglrenderer:test_virgl_init          OK              2.60s
5/9 virglrenderer:test_virgl_cmd           OK              3.14s
6/9 virglrenderer:test_virgl_resource      OK              7.37s
7/9 virglrenderer:test_virgl_transfer      OK             10.22s
8/9 virglrenderer:test_virgl_gbm_resources OK              0.04s
9/9 virglrenderer:test_fuzzer_formats      OK              0.01s

Ok:                9   
Fail:              0   

Full log written to /w/ci/amdgpu-werror-tests-patched/_build/meson-logs/testlog.txt
+ mkdir -p /w/ci/amdgpu-werror-tests-patched/results/make-check-amdgpu
+ mv -f meson-logs/testlog.txt /w/ci/amdgpu-werror-tests-patched/results/make-check-amdgpu/
+ popd
/w/ci/amdgpu-werror-tests-patched
+ exit 0
Ok:                9   
Fail:              0   
meson-log warning lines: 0
JOB amdgpu-werror-tests tree patched rc=0 end=2026-12-14T18:17:35Z

# ===== amdgpu renderer alone with -Werror (not a CI job)
$ EXTRA_OPTION='-D werror=true -D drm-renderers=amdgpu-experimental -D vrend=false -D tests=false' CC=clang-19 .gitlab-ci/meson/build.sh
date=2026-12-14T18:17:35Z image=registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a
tree patched = 3e917e432994e574d2e19345cb61130eae45f021 drm/amdgpu: Validate blob size of GEM buffers (tree 798e8e38ebae66c3985c215412445c2cccc4ee20) job=amdgpu-novrend-werror
+ CROSS_FILE=/cross_file-.txt
+ test -n 19
+ LLVM_CONFIG=llvm-config-19
++ which llvm-config-19
+ echo -e '[binaries]\nllvm-config = '\''/usr/bin/llvm-config-19'\'''
+ '[' -n '' ']'
+ llvm-config-19 --version
19.1.7
+ '[' -n '' ']'
+ case $CI_JOB_NAME in
+ test -f /usr/bin/time -a -f /usr/bin/strace
+ MESON_TEST_ARGS+=--wrapper=/w/ci/amdgpu-novrend-werror-patched/.gitlab-ci/meson/time-strace.sh
+ RET=0
++ pwd
+ RESULTS_DIR=/w/ci/amdgpu-novrend-werror-patched/results/build
+ rm -rf _build
+ meson_subprojects=(venus-protocol ${FORCE_FALLBACK_FOR:-})
++ comma_separated venus-protocol
++ local IFS=,
++ echo venus-protocol
++ no_werror venus-protocol
++ for i in $*
++ echo '-Dvenus-protocol:werror=false '
++ pwd
++ echo -n
++ echo -n
+ meson setup _build --native-file=native.file --wrap-mode=nofallback --force-fallback-for venus-protocol -Dvenus-protocol:werror=false -D prefix=/w/ci/amdgpu-novrend-werror-patched/install -D libdir=lib -D buildtype=debug -D c_args= -D cpp_args= -D tests=true -D render-server-worker=process -D venus=true -Dtracing=none --fatal-meson-warnings -D werror=true -D drm-renderers=amdgpu-experimental -D vrend=false -D tests=false
Cloning into 'venus-protocol-1.1.3'...
+ /usr/bin/ninja -j8 -t compdb -x c_COMPILER_FOR_BUILD c_COMPILER_FOR_BUILD_RSP c_PCH_FOR_BUILD c_PCH_FOR_BUILD_RSP c_COMPILER c_COMPILER_RSP c_PCH c_PCH_RSP
The Meson build system
Version: 1.9.2
Source dir: /w/ci/amdgpu-novrend-werror-patched
Build dir: /w/ci/amdgpu-novrend-werror-patched/_build
Build type: native build
Project name: virglrenderer
Project version: 1.3.0
C compiler for the host machine: clang-19 (clang 19.1.7 "Debian clang version 19.1.7 (3+b1)")
C linker for the host machine: clang-19 ld.mold 2.40.1
Host machine cpu family: x86_64
Host machine cpu: x86_64
Compiler for C supports arguments -Werror=enum-int-mismatch: NO 
Compiler for C supports arguments -Werror=implicit-function-declaration: YES 
Compiler for C supports arguments -Werror=missing-prototypes: YES 
Compiler for C supports arguments -Werror=pedantic: YES 
Compiler for C supports arguments -Wmissing-prototypes: YES 
Compiler for C supports arguments -Werror=incompatible-pointer-types: YES 
Compiler for C supports arguments -Werror=int-to-pointer-cast: YES 
Compiler for C supports arguments -Werror=switch: YES 
Compiler for C supports arguments -Wno-overlength-strings: YES 
Compiler for C supports arguments -Wno-missing-field-initializers: YES 
Compiler for C supports arguments -Werror=format: YES 
Compiler for C supports arguments -fvisibility=hidden: YES 
Compiler for C supports arguments -fno-strict-aliasing: YES 
Program python3 found: YES (/usr/bin/python3)
Run-time dependency threads found: YES
Found pkg-config: YES (/usr/bin/pkg-config) 1.8.1
Run-time dependency epoxy found: YES 1.5.10
Library m found: YES
Checking for function "dlopen" : YES 
Run-time dependency libdrm found: YES 2.4.133
Run-time dependency libdrm_amdgpu found: YES 2.4.133
Has header "sys/uio.h" : YES 
Has header "dlfcn.h" : YES 
Checking for function "pthread_setaffinity_np" with dependency threads: YES 
Has header "pthread_np.h" : NO 
Has header "sys/eventfd.h" : YES 
Has header "sys/select.h" : YES 
Has header "linux/dma-buf.h" : YES 
Has header "linux/udmabuf.h" : YES 
Checking for function "bswap32" : YES 
Checking for function "bswap64" : YES 
Checking for function "clz" : YES 
Checking for function "clzll" : YES 
Checking for function "expect" : YES 
Checking for function "ffs" : YES 
Checking for function "ffsll" : YES 
Checking for function "popcount" : YES 
Checking for function "popcountll" : YES 
Checking for function "types_compatible_p" : YES 
Checking for function "unreachable" : YES 
Compiler for C supports function attribute const: YES 
Compiler for C supports function attribute flatten: YES 
Compiler for C supports function attribute format: YES 
Compiler for C supports function attribute malloc: YES 
Compiler for C supports function attribute noreturn: YES 
Compiler for C supports function attribute packed: YES 
Compiler for C supports function attribute pure: YES 
Compiler for C supports function attribute returns_nonnull: YES 
Compiler for C supports function attribute unused: YES 
Compiler for C supports function attribute warn_unused_result: YES 
Compiler for C supports function attribute weak: YES 
Compiler for C supports function attribute aligned: YES 
Checking for function "memfd_create" : YES 
Checking for function "strtok_r" : YES 
Checking for function "timespec_get" : YES 
Header "stdlib.h" has symbol "__STDC_NO_VLA__" : NO 
Looking for a fallback subproject for the dependency venus-protocol because:
Use of fallback dependencies is forced.

Executing subproject venus-protocol 

venus-protocol| Project name: venus-protocol
venus-protocol| Project version: 1.1.3
venus-protocol| C compiler for the host machine: clang-19 (clang 19.1.7 "Debian clang version 19.1.7 (3+b1)")
venus-protocol| C linker for the host machine: clang-19 ld.mold 2.40.1
venus-protocol| Program python3 (mako) found: YES (/usr/bin/python3) modules: mako
venus-protocol| Build targets in project: 3
venus-protocol| Subproject venus-protocol finished.

Dependency venus-protocol from subproject subprojects/venus-protocol-1.1.3 found: YES 1.1.3
Configuring config.h using configuration
Configuring virgl-version.h using configuration
Build targets in project: 10

virglrenderer 1.3.0

  Directories
    prefix               : /w/ci/amdgpu-novrend-werror-patched/install
    libdir               : lib

  Configuration
    c_args               : 
    vrend                : false
    egl                  : false
    glx                  : false
    gbm                  : false
    venus                : true
    drm-amdgpu           : true
    drm-asahi            : false
    drm-i915             : false
    drm-panfrost         : false
    drm-panthor          : false
    drm-msm              : false
    render server mode   : process
    render server worker : process
    video                : false
    tests                : false
    fuzzer               : false
    tracing              : none
    unstable-apis        : false

  Subprojects
    venus-protocol       : YES

  User defined options
    Native files         : native.file
    buildtype            : debug
    c_args               : 
    cpp_args             : 
    drm-renderers        : amdgpu-experimental
    force_fallback_for   : venus-protocol
    libdir               : lib
    prefix               : /w/ci/amdgpu-novrend-werror-patched/install
    render-server-worker : process
    tests                : false
    tracing              : none
    venus                : true
    vrend                : false
    venus-protocol:werror: false
    werror               : true
    wrap_mode            : nofallback

Found ninja-1.12.1 at /usr/local/bin/ninja
+ pushd _build
/w/ci/amdgpu-novrend-werror-patched/_build /w/ci/amdgpu-novrend-werror-patched
+ meson compile -j 8
+ /usr/bin/ninja -j8 -j 8
[1/74] Generating src/venus_codegen with a custom command
[2/74] Compiling C object src/mesa/libmesa.a.p/util_bitscan.c.o
[3/74] Compiling C object src/mesa/libmesa.a.p/util_os_file.c.o
[4/74] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
[5/74] Compiling C object src/mesa/libmesa.a.p/util_os_misc.c.o
[6/74] Compiling C object src/mesa/libmesa.a.p/util_u_hash_table.c.o
[7/74] Compiling C object src/mesa/libmesa.a.p/util_u_debug.c.o
[8/74] Compiling C object src/mesa/libmesa.a.p/util_hash_table.c.o
[9/74] Compiling C object src/mesa/libmesa.a.p/util_anon_file.c.o
[10/74] Compiling C object src/mesa/libmesa.a.p/util_ralloc.c.o
[11/74] Compiling C object src/mesa/libmesa.a.p/util_u_cpu_detect.c.o
[12/74] Compiling C object vtest/libvtest.a.p/util.c.o
[13/74] Compiling C object vtest/virgl_test_server.p/vtest_main.c.o
[14/74] Compiling C object vtest/libvtest.a.p/threadpool.c.o
[15/74] Compiling C object vtest/libvtest.a.p/vtest_shm.c.o
[16/74] Compiling C object src/mesa/libmesa.a.p/util_u_math.c.o
[17/74] Linking static target src/mesa/libmesa.a
[18/74] Compiling C object server/virgl_render_server.p/main.c.o
[19/74] Compiling C object server/virgl_render_server.p/render_common.c.o
[20/74] Compiling C object vtest/libvtest.a.p/vtest_server.c.o
[21/74] Compiling C object server/virgl_render_server.p/render_context.c.o
[22/74] Compiling C object server/virgl_render_server.p/render_server.c.o
[23/74] Compiling C object server/virgl_render_server.p/render_socket.c.o
[24/74] Compiling C object server/virgl_render_server.p/render_state.c.o
[25/74] Compiling C object server/virgl_render_server.p/render_client.c.o
[26/74] Compiling C object server/virgl_render_server.p/render_worker.c.o
[27/74] Compiling C object vtest/libvtest.a.p/vtest_renderer.c.o
[28/74] Linking static target vtest/libvtest.a
[29/74] Generating subprojects/venus-protocol-1.1.3/vn_protocol_renderer with a custom command
[30/74] Compiling C object src/libvirgl.a.p/virgl_iov.c.o
[31/74] Compiling C object src/libvirgl.a.p/virgl_resource.c.o
[32/74] Compiling C object src/libvirgl.a.p/virgl_util.c.o
[33/74] Compiling C object src/libvirgl.a.p/virgl_fence.c.o
[34/74] Compiling C object src/libvirgl.a.p/virgl_context.c.o
[35/74] Compiling C object src/libvirgl.a.p/venus_vkr_allocator.c.o
[36/74] Compiling C object src/libvirgl.a.p/venus_vkr_cs.c.o
[37/74] Compiling C object src/libvirgl.a.p/venus_vkr_acceleration_structure.c.o
[38/74] Compiling C object src/libvirgl.a.p/venus_vkr_buffer.c.o
[39/74] Compiling C object src/libvirgl.a.p/venus_vkr_common.c.o
[40/74] Compiling C object src/libvirgl.a.p/venus_vkr_descriptor_heap.c.o
[41/74] Compiling C object src/libvirgl.a.p/venus_vkr_descriptor_set.c.o
[42/74] Compiling C object src/libvirgl.a.p/venus_vkr_command_buffer.c.o
[43/74] Compiling C object src/libvirgl.a.p/venus_vkr_host_copy.c.o
[44/74] Compiling C object src/libvirgl.a.p/venus_vkr_library.c.o
[45/74] Compiling C object src/libvirgl.a.p/venus_vkr_device_memory.c.o
[46/74] Compiling C object src/libvirgl.a.p/venus_vkr_instance.c.o
[47/74] Compiling C object src/libvirgl.a.p/venus_vkr_image.c.o
[48/74] Compiling C object src/libvirgl.a.p/venus_vkr_device.c.o
[49/74] Compiling C object src/libvirgl.a.p/venus_vkr_renderer.c.o
[50/74] Compiling C object src/libvirgl.a.p/venus_vkr_query_pool.c.o
[51/74] Compiling C object src/libvirgl.a.p/venus_vkr_pipeline.c.o
[52/74] Compiling C object src/libvirgl.a.p/venus_vkr_render_pass.c.o
[53/74] Compiling C object src/libvirgl.a.p/drm_drm_context.c.o
[54/74] Compiling C object src/libvirgl.a.p/venus_vkr_queue.c.o
[55/74] Compiling C object src/libvirgl.a.p/drm_drm_fence.c.o
[56/74] Compiling C object src/libvirgl.a.p/drm_drm_util.c.o
[57/74] Compiling C object src/libvirgl.a.p/drm_drm_renderer.c.o
[58/74] Compiling C object src/libvirgl.a.p/venus_vkr_physical_device.c.o
[59/74] Compiling C object src/libvirgl.a.p/proxy_proxy_client.c.o
[60/74] Compiling C object src/libvirgl.a.p/proxy_proxy_common.c.o
[61/74] Compiling C object src/libvirgl.a.p/proxy_proxy_renderer.c.o
[62/74] Compiling C object src/libvirgl.a.p/proxy_proxy_server.c.o
[63/74] Compiling C object src/libvirgl.a.p/proxy_proxy_context.c.o
[64/74] Compiling C object src/libvirgl.a.p/proxy_proxy_socket.c.o
[65/74] Compiling C object src/libvirgl.a.p/drm_amdgpu_amdgpu_renderer.c.o
[66/74] Compiling C object src/libvirglrenderer.so.1.11.0.p/virglrenderer.c.o
[67/74] Compiling C object src/libvirgl.a.p/venus_vkr_context.c.o
[68/74] Compiling C object src/libvirgl.a.p/venus_vkr_transport.c.o
[69/74] Compiling C object src/libvirgl.a.p/venus_vkr_ring.c.o
[70/74] Linking static target src/libvirgl.a
[71/74] Linking target src/libvirglrenderer.so.1.11.0
[72/74] Generating symbol file src/libvirglrenderer.so.1.11.0.p/libvirglrenderer.so.1.11.0.symbols
[73/74] Linking target vtest/virgl_test_server
[74/74] Linking target server/virgl_render_server
INFO: autodetecting backend as ninja
INFO: calculating backend command to run: /usr/local/bin/ninja -j 8
+ meson install
+ /usr/bin/ninja -j8 -C /w/ci/amdgpu-novrend-werror-patched/_build
ninja: Entering directory `/w/ci/amdgpu-novrend-werror-patched/_build'
[1/28] Generating subprojects/venus-protocol-1.1.3/banner with a custom command
Installing src/libvirglrenderer.so.1.11.0 to /w/ci/amdgpu-novrend-werror-patched/install/lib
Installing vtest/virgl_test_server to /w/ci/amdgpu-novrend-werror-patched/install/bin
Installing server/virgl_render_server to /w/ci/amdgpu-novrend-werror-patched/install/libexec
Installing /w/ci/amdgpu-novrend-werror-patched/src/virglrenderer.h to /w/ci/amdgpu-novrend-werror-patched/install/include/virgl
Installing /w/ci/amdgpu-novrend-werror-patched/_build/meson-private/virglrenderer.pc to /w/ci/amdgpu-novrend-werror-patched/install/lib/pkgconfig
Installing /w/ci/amdgpu-novrend-werror-patched/_build/src/virgl-version.h to /w/ci/amdgpu-novrend-werror-patched/install/include/virgl
Installing symlink pointing to libvirglrenderer.so.1.11.0 to /w/ci/amdgpu-novrend-werror-patched/install/lib/libvirglrenderer.so.1
Installing symlink pointing to libvirglrenderer.so.1 to /w/ci/amdgpu-novrend-werror-patched/install/lib/libvirglrenderer.so
+ '[' -n '' ']'
+ popd
/w/ci/amdgpu-novrend-werror-patched
+ exit 0
meson-log warning lines: 0
JOB amdgpu-novrend-werror tree patched rc=0 end=2026-12-14T18:17:42Z

# ===== clang-format on the changed lines, with the repository's src/drm/.clang-format
$ clang-format-diff-19 -p1 < patched.diff
date=2026-12-14T18:17:42Z image=registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a
tree patched = 3e917e432994e574d2e19345cb61130eae45f021 drm/amdgpu: Validate blob size of GEM buffers (tree 798e8e38ebae66c3985c215412445c2cccc4ee20) job=fmt
Debian clang-format version 19.1.7 (3+b1)
clang-format-diff output lines: 0
JOB fmt tree patched rc=0 end=2026-12-14T18:17:43Z
```

</details>

<details><summary>The scripts that ran inside the image: run-harness.sh and run-ci.sh</summary>

```
# ===== run-harness.sh
#!/bin/bash
# Runs inside the project's CI build image with the run dir mounted at /w.
# Builds libvirglrenderer.a (clang, ASan+UBSan) for each tree, links the
# blob-size cases of verify_virgl.c and the fuzzer target against it (libdrm and
# libdrm_amdgpu replaced by the mock in fuzz_drm.c, no GPU), and runs them.
set -u
W=/w
TREES="${TREES:-main patched reverted 1.3.0 1.3.0-patched draft-no-free}"
CASE_TREES="${CASE_TREES:-main patched reverted 1.3.0 1.3.0-patched}"
LSAN_TREES="${LSAN_TREES:-main patched draft-no-free 1.3.0-patched}"
JOBS="${JOBS:-8}"
mkdir -p $W/build $W/logs/harness
echo "date=$(date -u +%FT%TZ) $(cat $W/HOSTINFO)"
echo "image=$(cat $W/IMAGE)"
echo "compiler=$(clang-19 --version | head -1)"
for t in $TREES; do echo "tree $t = $(cat $W/src/$t.commit)"; done

# The mock in fuzz_drm.c, with its sparse memfds enlarged and the mock allocator's
# 256 MiB cap raised so a GEM buffer over 4 GiB can
# be created (the mock stores the size only; nothing is allocated for it).
sed -e 's/ftruncate(g_dev_memfd, 1 << 20)/ftruncate(g_dev_memfd, 512LL << 20)/' \
    -e 's/ftruncate(g_dmabuf_memfd, 65536)/ftruncate(g_dmabuf_memfd, 512LL << 20)/' \
    -e 's/alloc_buffer->alloc_size > (256ULL << 20)/alloc_buffer->alloc_size > (8ULL << 30)/' \
    $W/harness/fuzz_drm.c > $W/build/fuzz_drm.c
grep -q '(8ULL << 30)' $W/build/fuzz_drm.c || { echo "mock size cap not raised"; exit 1; }
cp $W/harness/verify_virgl.c $W/build/verify_virgl.c
CFLAGS_PKG="$(pkg-config --cflags libdrm libdrm_amdgpu epoxy gbm)"
LIBS_PKG="$(pkg-config --libs epoxy gbm x11) -lm -lpthread -ldl"

for t in $TREES; do
  S=$W/build/src-$t
  rm -rf "$S" "$W/build/$t"
  mkdir -p "$S"
  tar -C "$S" -xf "$W/src/$t.tar"
  echo "=== build $t"
  VREND_OPT=
  grep -q "'vrend'" "$S/meson_options.txt" && VREND_OPT=-Dvrend=true
  CC=clang-19 CXX=clang++-19 meson setup "$W/build/$t" "$S" -Ddefault_library=static \
    -Db_sanitize=address,undefined -Db_lundef=false \
    -Ddrm-renderers=amdgpu-experimental \
    $VREND_OPT -Dvenus=false -Dtests=false > "$W/logs/harness/meson-$t.log" 2>&1 ||
    { echo "BUILD FAIL meson $t"; tail -20 "$W/logs/harness/meson-$t.log"; exit 1; }
  ninja -j "$JOBS" -C "$W/build/$t" src/libvirglrenderer.a > "$W/logs/harness/ninja-$t.log" 2>&1 ||
    { echo "BUILD FAIL ninja $t"; tail -30 "$W/logs/harness/ninja-$t.log"; exit 1; }
  INCS="$(python3 - "$W/build/$t" <<'PY'
import json, os, shlex, sys
build = sys.argv[1]
for e in json.load(open(os.path.join(build, 'compile_commands.json'))):
    if not e['file'].endswith('drm/amdgpu/amdgpu_renderer.c'):
        continue
    args = e.get('arguments') or shlex.split(e['command'])
    dirs = []
    for i, a in enumerate(args):
        if a.startswith('-I'):
            d = a[2:] or args[i + 1]
            dirs.append('-I' + os.path.normpath(os.path.join(e['directory'], d)))
    print(' '.join(dict.fromkeys(dirs)))
    break
PY
) -I$S/src/drm/amdgpu -I$S/src/drm/drm-uapi $CFLAGS_PKG"
  echo "include flags $t: $INCS" >> "$W/logs/harness/incs.log"
  clang-19 -O1 -g -fsanitize=address,undefined $INCS "$W/build/verify_virgl.c" \
    "$W/build/$t/src/libvirglrenderer.a" $LIBS_PKG -o "$W/build/verify_$t" \
    > "$W/logs/harness/cc-verify-$t.log" 2>&1 ||
    { echo "BUILD FAIL verify $t"; tail -30 "$W/logs/harness/cc-verify-$t.log"; exit 1; }
  clang-19 -O1 -g -fsanitize=fuzzer,address,undefined $INCS "$W/build/fuzz_drm.c" \
    "$W/build/$t/src/libvirglrenderer.a" $LIBS_PKG -o "$W/build/fuzz_$t" \
    > "$W/logs/harness/cc-fuzz-$t.log" 2>&1 ||
    { echo "BUILD FAIL fuzz $t"; tail -30 "$W/logs/harness/cc-fuzz-$t.log"; exit 1; }
done

run() {
  local t=$1 label=$2
  shift 2
  local out="$W/logs/harness/$t-$label.log"
  (cd "$W/build" && ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 \
     UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1 FUZZ_DRM_DRIVER=amdgpu \
     timeout 60 "$@") > "$out" 2>&1
  local rc=$?
  local key
  key=$(grep -m2 -E '^RESULT|ERROR: AddressSanitizer|runtime error|^Executed|in drm_timeline_fini' "$out" | tr '\n' ' ')
  printf '  %-13s %-28s rc=%-4s %s\n' "$t" "$label" "$rc" "$key"
}

echo
echo "=== cases (rc 0 = clean exit, 3 = page after the mapping unmapped, 4 = canary past the slot overwritten; RESULT lines come from verify_virgl.c)"
for t in $CASE_TREES; do
  for c in oversize-unmap oversize-unmap-touch undersize-map-fixed unaligned-blob \
           huge-blob shareable-oversize large-buffer-mismatch \
           control-exact control-page-rounded control-map-fixed-exact \
           control-shareable-exact control-large-buffer-exact; do
    run "$t" "$c" ./verify_$t "$c"
  done
  run "$t" fuzzer-input-157B ./fuzz_$t "$W/harness/fuzzer-input-blob-size.bin" -runs=1
done

echo
echo "=== leak check: LeakSanitizer on, blobs the fix rejects (control: an accepted blob)"
for t in $LSAN_TREES; do
  for c in oversize-unmap shareable-oversize control-exact; do
    out="$W/logs/harness/lsan-$t-$c.log"
    (cd "$W/build" && ASAN_OPTIONS=detect_leaks=1 FUZZ_DRM_DRIVER=amdgpu \
       timeout 60 ./verify_$t "$c") > "$out" 2>&1
    rc=$?
    res=$(grep -m1 '^RESULT' "$out" | sed 's/^RESULT [^:]*: //')
    sum=$(grep -m1 'SUMMARY: AddressSanitizer' "$out" || echo 'no leak reported')
    printf '  %-13s %-24s rc=%-3s %s | %s | amdgpu_object_create in leak stacks: %s\n' \
      "$t" "$c" "$rc" "$res" "$sum" "$(grep -c amdgpu_object_create "$out")"
  done
done

echo
echo "=== strace: mappings of the GPU device fd and what happens to them"
for t in $CASE_TREES; do
  for c in oversize-unmap undersize-map-fixed; do
    tr_out="$W/logs/harness/strace-$t-$c.txt"
    (cd "$W/build" && ASAN_OPTIONS=detect_leaks=0 FUZZ_DRM_DRIVER=amdgpu \
       timeout 60 strace -f -e trace=mmap,munmap -o "$tr_out" ./verify_$t "$c" > /dev/null 2>&1)
    echo "--- $t $c"
    python3 - "$tr_out" <<'PY'
import re, sys
shared = set()
for line in open(sys.argv[1]):
    body = line.split(None, 1)[1].rstrip() if line[:1].isdigit() else line.rstrip()
    m = re.match(r'mmap\((\w+), (\d+), .*MAP_SHARED.* = (0x[0-9a-f]+)$', body)
    if m:
        shared.add(m.group(3))
        print('    ' + body)
        continue
    m = re.match(r'munmap\((0x[0-9a-f]+), (\d+)\)', body)
    if m and m.group(1) in shared:
        print('    ' + body)
        continue
    if body.startswith('--- SIGSEGV') or body.startswith('+++'):
        print('    ' + body)
PY
  done
done
echo "end=$(date -u +%FT%TZ)"
# ===== run-ci.sh
#!/bin/bash
# Runs inside the project's CI build image with the run dir mounted at /w.
# usage: run-ci.sh <tree> <job>; jobs follow .gitlab-ci.yml on the tested tree:
#   amdgpu       debian/x86_64_build_amdgpu
#   check-meson  mesa check meson (extends debian/x86_64_build)
#   amdgpu-werror-tests  not a CI job: the amdgpu renderer built with -Werror, then meson test
#   amdgpu-novrend-werror  not a CI job: the amdgpu renderer alone (-D vrend=false) with -Werror
#   fmt          clang-format-diff on the changed lines (/w/src/<tree>.diff), src/drm/.clang-format
set -u
t=$1
job=$2
S=/w/ci/$job-$t
rm -rf "$S"
mkdir -p "$S"
tar -C "$S" -xf "/w/src/$t.tar"
cd "$S"
echo "date=$(date -u +%FT%TZ) $(cat /w/HOSTINFO) image=$(cat /w/IMAGE)"
echo "tree $t = $(cat /w/src/$t.commit) job=$job"
export FDO_CI_CONCURRENT=8
use_clang() {
  if [ -n ${AUTO_LLVM_VERSION+x} ]; then export LLVM_VERSION=$(ls /usr/bin/llvm-config-[0-9]* | sed -e 's./usr/bin/llvm-config-..'); export CC=clang-${LLVM_VERSION}; fi
}
case $job in
  amdgpu)
    export EXTRA_OPTION="-D drm-renderers=amdgpu-experimental"
    ;;
  check-meson)
    export EXTRA_OPTION="-D werror=true" TEST_SUITE=make-check-meson
    use_clang
    ;;
  amdgpu-werror-tests)
    export EXTRA_OPTION="-D werror=true -D drm-renderers=amdgpu-experimental" TEST_SUITE=make-check-amdgpu
    use_clang
    ;;
  amdgpu-novrend-werror)
    export EXTRA_OPTION="-D werror=true -D drm-renderers=amdgpu-experimental -D vrend=false -D tests=false"
    use_clang
    ;;
  fmt)
    clang-format-19 --version
    out=$(clang-format-diff-19 -p1 < "/w/src/$t.diff")
    rc=$?
    [ -n "$out" ] && { echo "$out"; rc=1; }
    echo "clang-format-diff output lines: $(printf '%s' "$out" | grep -c '')"
    echo "JOB $job tree $t rc=$rc end=$(date -u +%FT%TZ)"
    exit $rc
    ;;
  *)
    echo "unknown job $job"
    exit 2
    ;;
esac
.gitlab-ci/meson/build.sh
rc=$?
if [ -f "results/${TEST_SUITE:-build}/testlog.txt" ]; then
  grep -E '^ *[0-9]+/[0-9]+ |^Ok:|^Fail:|^Expected Fail:|^Unexpected Pass:|^Skipped:|^Timeout:' "results/${TEST_SUITE}/testlog.txt" | tail -40
fi
grep -c 'warning:' _build/meson-logs/meson-log.txt 2>/dev/null | sed 's/^/meson-log warning lines: /'
echo "JOB $job tree $t rc=$rc end=$(date -u +%FT%TZ)"
exit $rc
```

</details>

Models used: finding by Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5, verification by Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5, patch by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2.

Written with AI assistance.
