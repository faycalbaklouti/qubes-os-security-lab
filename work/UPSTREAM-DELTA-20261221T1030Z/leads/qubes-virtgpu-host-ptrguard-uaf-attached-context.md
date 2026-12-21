# Lead: qubes-virtgpu-host Xen PtrGuard use-after-unmap when resource is attached to a cross-domain context

## Status and classification

- Source commit: `20d5660e3291614f4690c57fb995003ff27f78c9` ("Store PtrGuards for locally mmapped sglists"), also reviewed with `c341560eaf71273344bf71743a8a2e09e4bce37e` ("Do not rely on rutabaga to check for duplicate resource ids") on `QubesOS/qubes-virtgpu-host` `origin/main` head `5b5ebc7c07408900e8b3adea81eb03d148dcbf6e`.
- Classification: possible issue (memory safety / use-after-unmap in host device server memory on Xen; currently unreleased technical-preview code, not shipped in Qubes OS R4.3).
- Evidence tier: source reading of `qubes-virtgpu-host` (`5b5ebc7c0740`), `valpackett/rutabaga_gfx` (`ec9b7409aa`), and `QubesOS/rust-vmm` (`119e328d1d`), plus `cargo test --features xen` (9/9 unit tests pass). Live reproduction on `5b5ebc7c0740` is left for the separate verification lane.
- Relation to earlier audit work: `EXP-U35-F01` (`proofs/QubesOS__qubes-virtgpu-host__xen-grant-lifetime`) documented the baseline drop of `PtrGuardMut` inside `sglist_to_rutabaga_iovecs()`. Commit `20d5660e3291` fixed the baseline normal-use case by storing `mem_guards` on `VirtioGpuResource`, but did not close the attached-context paths below.

## Threat-model placement

- Attacker: an untrusted guest qube assigned the VirtIO-GPU device.
- Attacker-controlled input: standard `virtio-gpu` control-queue commands (`CTX_CREATE`, `RESOURCE_CREATE_BLOB`, `CTX_ATTACH_RESOURCE`, `RESOURCE_UNREF`, `RESOURCE_DETACH_BACKING`, `RESOURCE_ATTACH_BACKING`, `CMD_SUBMIT_3D`).
- Boundary crossed: guest qube -> host `qubes-virtgpu-host` device server process (runs in dom0 or the GUI domain, currently without privilege drop, seccomp, or namespaces).
- Precondition: Xen build (`--features xen`) with `qubes-vhost-frontend` mapping non-queue guest RAM lazily via `MmapXenFlags::GRANT | NO_ADVANCE_MAP`, and the default `cross-domain` capset enabled (enabled both by default and in the README's `-c drm,cross-domain` Xen command). Not shipped in Qubes OS 4.3 today ("upcoming TECHNICAL PREVIEW", `README.md:1`), so no shipped Qubes user is affected yet.
- Impact: host-process crash (`SIGSEGV`) or corruption of unrelated host memory in `qubes-virtgpu-host` if another `mmap()` reuses the unmapped virtual address, plus a cross-thread race if `CrossDomainWorker` is active when the grant mapping is unmapped.

## Code references

- `QubesOS/qubes-virtgpu-host` (`5b5ebc7c0740`) `vhost-device-gpu/src/renderer.rs`:
  - `VirtioGpuResource.mem_guards: Vec<PtrGuardMut>` (line 138): owns the `MmapXenSlice` grant mappings on Xen (`QubesOS/rust-vmm` `119e328d` `vm-memory/src/mmap/xen.rs:1066-1075`, whose `Drop` calls `munmap` and `IOCTL_GNTDEV_UNMAP_GRANT_REF`).
  - `Renderer::unref_resource()` (lines 208-219): removes `resource` from `self.resources`, calls `self.rutabaga.unref_resource(resource_id)`, and drops `resource` (and `resource.mem_guards`) on return without detaching `resource_id` from any context.
  - `Renderer::attach_backing()` (lines 221-238): overwrites `resource.mem_guards = guards` (dropping the previous `PtrGuardMut`s) without checking whether the resource is attached to a context.
  - `Renderer::detach_backing()` (lines 240-250): calls `self.rutabaga.detach_backing(resource_id)` and runs `resource.mem_guards.clear()` (dropping all `PtrGuardMut`s) without detaching from contexts.
- `valpackett/rutabaga_gfx` (`ec9b7409aa7bc7119afc301b46dab2197aaeab9b`):
  - `src/cross_domain/context.rs:905-913` (`CrossDomainContext::attach()`): moves `resource.backing_iovecs.take()` (the raw `*mut c_void` pointers produced from `PtrGuardMut::as_ptr()`) into `self.context_resources` (`Arc<Mutex<BTreeMap<u32, ContextResource>>>`), which is also shared with the background `CrossDomainWorker` thread.
  - `src/rutabaga_core.rs:755-767` (`Rutabaga::unref_resource()`): removes `resource_id` from `self.resources` and calls `component.unref_resource(resource_id)` (a no-op on `CrossDomain`, and `virgl_renderer_resource_unref` on `VirglRenderer`). It does not detach the resource from any `CrossDomainContext.context_resources`.
  - `src/rutabaga_core.rs:738-751` (`Rutabaga::detach_backing()`): sets `resource.backing_iovecs = None` (already `None` after `attach()` called `.take()`) and calls `component.detach_backing()`. It does not clear `CrossDomainContext.context_resources`.
  - `src/rutabaga_core.rs:717-734` (`Rutabaga::attach_backing()`): replaces `resource.backing_iovecs = Some(vecs)` on `self.resources`, leaving `CrossDomainContext.context_resources` pointing at the old raw addresses.
  - `src/cross_domain/common.rs:137-160` (`CrossDomainState::write_to_ring()`): reconstructs a mutable slice from `iovecs[0].base` and `iovecs[0].len` via `std::slice::from_raw_parts_mut` and writes cross-domain replies (`GET_IMAGE_REQUIREMENTS`, `RECEIVE`, `READ`) through that raw pointer.

## Mechanism

Three distinct guest command sequences trigger use-after-unmap on Xen (`GRANT | NO_ADVANCE_MAP`):

1. `RESOURCE_UNREF` while attached:
   - `CTX_CREATE` (cross-domain, `ctx_id = 1`)
   - `RESOURCE_CREATE_BLOB` (non-shareable `VIRTIO_GPU_BLOB_MEM_GUEST`, `resource_id = 1`, backing grant page mapped at host VA `P`)
   - `CTX_ATTACH_RESOURCE` (`ctx_id = 1`, `resource_id = 1`): moves raw pointer `P` into `CrossDomainContext.context_resources[1]`.
   - `RESOURCE_UNREF` (`resource_id = 1`): succeeds; `Renderer::unref_resource()` drops `resource.mem_guards`, calling `munmap(P, 4096)` and `IOCTL_GNTDEV_UNMAP_GRANT_REF`. `CrossDomainContext.context_resources[1]` still holds `P`.
   - `CMD_SUBMIT_3D` (`CROSS_DOMAIN_CMD_INIT` with `query_ring_id = 1`, followed by `CROSS_DOMAIN_CMD_GET_IMAGE_REQUIREMENTS`): `write_to_ring()` writes the reply struct to `P`.

2. `RESOURCE_DETACH_BACKING` while attached:
   - Same setup through `CTX_ATTACH_RESOURCE(1, 1)`.
   - `RESOURCE_DETACH_BACKING` (`resource_id = 1`): `Renderer::detach_backing()` calls `resource.mem_guards.clear()`, unmapping `P` while `context_resources[1]` still holds `P`.
   - `CMD_SUBMIT_3D` (`INIT` + `GET_IMAGE_REQUIREMENTS`) writes to unmapped/reused VA `P`.

3. Repeat `RESOURCE_ATTACH_BACKING` while attached:
   - Same setup through `CTX_ATTACH_RESOURCE(1, 1)`.
   - `RESOURCE_ATTACH_BACKING` (`resource_id = 1`, with new or empty `vecs`): `Renderer::attach_backing()` replaces `resource.mem_guards = guards`, dropping the original `PtrGuardMut`s and unmapping `P` while `context_resources[1]` still holds `P`.
   - `CMD_SUBMIT_3D` (`INIT` + `GET_IMAGE_REQUIREMENTS`) writes to unmapped/reused VA `P`.

If the guest already ran `CROSS_DOMAIN_CMD_INIT` with a Wayland channel (`channel_ring_id = 1`), the background `CrossDomainWorker` thread can also dereference `P` concurrently while the vring thread unmaps it.

## Verification plan for the next lane

A verification lane (non-Gemini if any fix code is later needed; Claude for fix code) should test `QubesOS/qubes-virtgpu-host` at `5b5ebc7c0740` built with `--features xen` over real Xen grants between two throwaway PVH qubes (or the existing two-domain `EXP-U35-F01` methodology on a nested Qubes lab, plus an isolated `gntdev` shim harness):

1. Control arm: run `CTX_CREATE` -> `RESOURCE_CREATE_BLOB` -> `CTX_ATTACH_RESOURCE` -> `INIT` + `GET_IMAGE_REQUIREMENTS` without unref/detach/reattach. Expected: succeeds and writes the reply to the guest's granted page (confirming `20d5660e3291` fixed the baseline case).
2. Path 1 (`RESOURCE_UNREF` while attached): expect `SIGSEGV` without VA reuse, and reply bytes written to an unrelated anonymous `mmap()` page if the VA is reused before `GET_IMAGE_REQUIREMENTS`.
3. Path 2 (`RESOURCE_DETACH_BACKING` while attached): same expected result.
4. Path 3 (second `RESOURCE_ATTACH_BACKING` while attached): same expected result.

## What a fix has to do (in words)

Track which contexts each resource is attached to inside `Renderer` (updating on `context_attach_resource`, `context_detach_resource`, and `destroy_context`). Before dropping or clearing `resource.mem_guards` in `unref_resource()` and `detach_backing()`, detach the resource from every context it is still attached to (synchronizing with `CrossDomainContext.context_resources`), and either reject or detach-before-replace on a repeated `attach_backing()` while the resource is attached to any context.
