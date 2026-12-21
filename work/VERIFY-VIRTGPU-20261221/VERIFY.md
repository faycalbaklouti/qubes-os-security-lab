# Verification of three qubes-virtgpu-host leads at 5b5ebc7c0740

One lead holds and two are code notes. The Xen ring use-after-unmap is real on the reviewed head. With the server's own code in a harness, the ring reply crashes the server in the freed page, or lands in an unrelated host mapping when the address is reused. It is the part of our tracker finding EXP-U35-F01 that upstream commit `20d5660e3291` didn't fix. The epoll-token lead needs a raised open-file limit that nothing sets, and it only affects availability. The `get_os_handle` lead holds as allocation and crash bugs, but none of them crosses into another domain. None of this code ships yet: the README says the server is "NOT used in Qubes YET", so nothing here is a public item now.

| | |
|---|---|
| Code read | QubesOS/qubes-virtgpu-host `5b5ebc7c07408900e8b3adea81eb03d148dcbf6e` (range `b81683f9b12d..5b5ebc7c0740`) and the revisions its `Cargo.lock` pins: QubesOS/rust-vmm `os-handle` `119e328d1daf` (vm-memory, vmm-sys-util), valpackett/rutabaga_gfx `val/xwzmyyozpytx` `ec9b7409aa7b`, and from crates.io vhost-user-backend 0.24.0, vhost 0.18.0, virtio-queue 0.18.0 (checksums equal to `Cargo.lock`). Also QubesOS/qubes-vhost-frontend `2df70bc8c71b` and the guest driver in QubesOS/linux-next `qubes-dev` `3d13cb0c61f3`. |
| Runs | aws2 (boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`, KSM on with 0 pages shared; no result here depends on timing), throwaway Fedora 44 container `localhost/sgl-bins-build:f44`, rustc 1.100.1, virglrenderer 1.3.0, `cargo build --locked --release --features xen`. The harness runs the server's real `Renderer` over a `GRANT \| NO_ADVANCE_MAP` region, the way the frontend maps guest RAM. The tracker's `gntshim.c` stands in for `/dev/xen/gntdev`, so no Xen, frontend or guest kernel took part. One read-only query ran on the bare-metal dom0 perf3bm (boot_id `7824a2b8-eb42-41a8-83e8-a7c58072aefd`). |
| Evidence tiers | source reading; harness (real server code and pinned dependencies, fake gntdev). No live Xen run in this lane. |

## Lead 1: delayed-free eventfd epoll token

VERDICT qubes-virtgpu-host-delayed-free-epoll-token.md: code-note

The mechanism is in the code. The server registers every delayed-free release eventfd with its own fd number as the epoll token, and vhost-user-backend cuts the token to 16 bits before it dispatches the event. So a release eventfd numbered 65536 or higher is handled under the wrong token. The lookup misses, the level-triggered eventfd stays readable, and the worker loops with one error line per wakeup. A cut value of 2 ends the worker loop. A cut value of 0 or 1 makes it read a vring kick fd, so it stops if that fd is non-blocking and stalls until the next kick otherwise. A cut value of 3 calls `event_poll()` and loops like the first case. The author marked the assumption with an XXX comment.

| Where | What |
|---|---|
| device.rs:721-727 | registers each release eventfd with its fd number as the token; the XXX comment is at :722 |
| device.rs:546-561 | looks the token up in `delayed_frees`; a miss only logs |
| event_loop.rs:162-168 | `register_listener` rejects only tokens 0 to 2 |
| event_loop.rs:244 | cuts the token with `event.data() as u16` |
| event_loop.rs:256-305 | tokens 0 and 1 read a kick fd; token 2 ends the loop when the vring-enabled fd is empty |
| vring.rs:249-255 | `read_kick` consumes the kick eventfd |

The two vhost-user-backend files are from 0.24.0.

A qube can't reach the truncation with the default open-file limit. Fd numbers stay below the soft `RLIMIT_NOFILE` of the process, and nothing raises it. There's no `setrlimit` in the server, the rutabaga fork, rust-vmm or the vhost crates. libvirglrenderer neither defines nor imports an rlimit symbol (`harness/osh.log`). The running server kept soft 1024 and hard 1048576 in both capset modes (`harness/fdlimit.log`). A bare-metal Qubes OS 4.3.2 dom0 with systemd 256.17 starts services and sessions with soft 1024 and hard 524288 (`DefaultLimitNOFILESoft`, `DefaultLimitNOFILE`). So the "common default" of 524288 or 1048576 in the lead is the hard limit. The cut becomes reachable only if a launcher raises the soft limit above 65536, for example a future service unit with a high `LimitNOFILE`. With the default limit a qube runs into EMFILE first, which lead 3 covers.

The fd 3 collision can't happen. In the running server, fds 0 to 10 are stdio, six eventfds made at startup, the epoll fd and the listener socket. The process holds all of them for its whole life (`harness/run.log`). A release eventfd comes later and always gets a higher number. With stdio closed, the startup descriptors take the lowest numbers instead, so fd 3 is still taken.

The cursor-queue routing is real, but it only hurts the sender. The server completes a shareable-blob UNREF from the cursor queue on the control queue (device.rs:546-556). The guest then gets a used entry on its own control ring that it didn't submit there. When the index is past the size of the control queue, `add_used` fails (virtio-queue queue.rs:447-453) and the worker stops.

Threat model. In the README's Xen setup the server and qubes-vhost-frontend run in the backend domain, which is dom0 (`backend-id 0`). The qube controls blob creation with the shareable flag, the unref and the queue it sends on. The boundary is qube to the device server in dom0, but every effect is availability: one dom0 core and log volume, or the qube's own GPU device stops. There's no confidentiality or integrity break, so it isn't a Qubes security issue.

Duplicates: none. QubesOS/qubes-virtgpu-host has one issue (#1, license, closed) and no pull requests. rust-vmm/vhost has nothing on the token width: a search for `register_listener` finds only #316, "Use mio to replace Epoll", closed. The tracker, the judge queue and the other lane folders have nothing on it.

A lab run adds nothing while no launcher raises the limit. If a preview package does raise it, a test should create shareable blobs until a release eventfd is numbered above 65535, then unref that blob and watch the server. Expected: one core at 100% with repeated `unhandled device_event` lines, or the worker stopping for a cut value of 2. That needs a Xen qube that can create shareable blobs, with the qubes-dev kernel, the frontend, and the server started with the raised limit.

## Lead 2: PtrGuard use-after-unmap while the ring is attached

VERDICT qubes-virtgpu-host-ptrguard-uaf-attached-context.md: confirmed-source

The lead is right, and the harness shows it on the reviewed head. Since `20d5660e3291` the server keeps the grant mappings of each blob in `mem_guards` on its resource. A cross-domain context that the blob is attached to keeps its own copy of the raw pointers. Three guest commands drop the guards, which unmaps the grant, without detaching the blob from that context: unref, detach-backing and a second attach-backing. The next ring reply then writes through the stale pointer.

| Where | What |
|---|---|
| renderer.rs:103-124 | takes each iovec pointer from a `PtrGuardMut` and returns the guards |
| renderer.rs:133 | keeps the guards in `mem_guards` on the resource |
| renderer.rs:208-219, :221-237, :240-249 | unref drops the resource, a second attach replaces the guards, detach clears them |
| device.rs:236-298 | maps each guest command to these calls |
| rutabaga_core.rs:717-767 | attach, detach and unref in rutabaga never touch contexts |
| rutabaga_core.rs:1109-1121, cross_domain/context.rs:905-913 | attaching to a cross-domain context moves the iovecs into `context_resources` |
| cross_domain/context.rs:750, :261 | a guest ring blob is built from the iovecs; the query reply goes to the query ring |
| cross_domain/common.rs:137-159 | `write_to_ring` rebuilds a slice from `iovecs[0]` |
| volatile_memory.rs:329-375, mmap/xen.rs:1094-1103 | in vm-memory `119e328`, the Xen `PtrGuard` owns the slice mapping, and dropping it unmaps the grant |
| qubes-vhost-frontend src/mmio.rs:421-448 | maps all guest RAM outside the virtqueues as `GRANT \| NO_ADVANCE_MAP` |

The rutabaga files are from the fork at `ec9b7409`.

All three paths work in both documented setups. The default capset is cross-domain only (lib.rs:101), so the cross-domain component is the default, and its `attach_backing` is a no-op that succeeds. With `-c drm,cross-domain` from the README, virglrenderer is the default component. But rutabaga enables virgl only for the `VIRGL2` capset (rutabaga_core.rs:1402), which this server never asks for. So virglrenderer runs with `no_virgl`, and its `attach_backing` returns success early (virgl_renderer.rs:817-837). Detach and unref have no failure path in either setup.

Harness result (`harness/run.log`). One 4 KiB ring on grant ref 9 is attached as the query ring, then `GET_IMAGE_REQUIREMENTS` asks about a 64x64 ARGB8888 image:

| Arm | Without address reuse | With an unrelated mapping made after the step |
|---|---|---|
| plain (control) | exit 0, the guest page gets `strides[0]=256 size=16384` | same, and the unrelated mapping stays 0 |
| unref while attached | SIGSEGV inside the freed ring page, exit 139 | the mapping lands on the freed address and gets the reply (`256`); the guest page stays 0 |
| detach-backing while attached | SIGSEGV, exit 139 | as for unref |
| second attach-backing while attached | SIGSEGV, exit 139, and the new ring page stays 0 | as for unref |
| context detach, then unref | the query fails cleanly, exit 0 | the mapping stays 0 |

The control row shows that `20d5660e3291` fixed the original case. The last row is the order the Linux driver uses: it sends `CTX_DETACH_RESOURCE` when a GEM handle is closed (linux-next qubes-dev drivers/gpu/drm/virtio/virtgpu_gem.c:132-152). So an ordinary guest doesn't hit this, but a qube whose kernel skips the detach does.

Threat model. The attacker is a qube given the VirtIO-GPU device whose kernel sends commands in its own order, which Qubes assumes a compromised qube can do. It controls the context id, the resource ids, the blob type and entries, and the cross-domain commands inside `SUBMIT_3D`. The boundary is qube to the device server process in dom0, as in the README's Xen setup. The precondition is the Xen build with the lazy grant mappings of the frontend and the cross-domain capset, which is the default. The effect is a crash of the server, or a 64-byte reply written into whatever the server mapped at the freed address. The reply values come partly from the width, height and format the qube asked about. That is memory corruption in a dom0 process caused by a qube, which is inside the Qubes threat model once the code ships. Today no package exists and the README says the server isn't used in Qubes yet. So no Qubes user is affected, and the bar for a security claim isn't met.

It isn't a new finding. Our tracker finding EXP-U35-F01 covers the same lifetime bug on `b81683f9`, with live two-domain Xen runs and an unref arm. Its proof page is `proofs/QubesOS__qubes-virtgpu-host__xen-grant-lifetime`, tracker-only and tagged `[bug:low]`. Its prototype fix kept the guards on the resource, detached the resource from every context before dropping them, and rejected a second attach. Upstream took only the first part. That page should get the three residual arms and two corrections. The plain arm now passes. Its reason "the published frontend can't drive the server" stopped holding when `c1a7709aeaa1` made the backend channel optional. The page already says to judge the kind again when the Xen preview ships.

Two things aren't shown here. The cross-thread case is source only: the cross-domain worker can write a channel-ring reply while the vring thread unmaps. The live Xen tier on `5b5ebc7` wasn't run either. The two-domain programs in the tracker (`poc/xen-iovec-live.rs` and its dom0 script) need the same changes as this harness: `Renderer::new` takes `Option<Backend>`, and the build uses the forks that `Cargo.lock` pins. Such a run needs a bare-metal Qubes OS 4.3.2 host with two throwaway PVH qubes. There the plain arm should put the reply into the page of the granting qube. The other three arms should crash or hit the unrelated mapping.

Duplicates: QubesOS/qubes-virtgpu-host has only #1, and valpackett/rutabaga_gfx has no issues or pull requests. The judge queue has nothing on it. The tracker has EXP-U35-F01, as described above.

## Lead 3: shareable guest blobs, get_os_handle and the rutabaga fork

VERDICT qubes-virtgpu-host-shareable-blob-get-os-handle-bounds.md: code-note

Each defect the lead lists is in the code. Since commit `658e9b673a7f`, a shareable guest blob from a qube reaches the Xen `get_os_handle()` (renderer.rs:403-413). The qube controls the blob type, flags and size, and each entry's address and length. It also picks the number of entries, which the decoder caps at 262144 and at a sixteenth of the descriptor bytes (protocol.rs:909-935). But every effect stays inside the grants of the attacking qube, or only affects the availability of the server.

| Sub-claim | Holds | Effect |
|---|---|---|
| only the first entry is checked against the region (vm-memory mmap/mod.rs:219-241) | yes; already in the tracker (`work/EXP-U35/covered-clean.md:58`, 14 Dec) | no route to another domain: each page address becomes a grant ref looked up in the domain the frontend named, the attacking qube (mmap/xen.rs:802-823), and Xen checks every grant |
| `len / 4096` pages per entry, past the entry cap of `0f904497fdce` | yes, harness (`harness/osh.log`) | one 16-byte entry: peak RSS 17 MiB; 16 entries: 197 MiB; 256 entries, a 4 KiB command: `memory allocation of 2147483648 bytes failed` and abort under a 1.5 GiB cap. The allocation comes before the gntdev ioctl, so any limit the kernel applies to the export comes too late |
| `u64` overflow in the page loop (mod.rs:233-235) | yes, source | panic in a debug build; the release profile has no overflow checks, so the address wraps to grant refs of the qube itself |
| `try_clone().unwrap()` on EMFILE (virgl_renderer.rs:976) | yes, source | reached when virglrenderer is the default component (`drm` in the capsets) and the guest uses context 0 or a virgl context. Live resources have no cap, so a qube can probably make the dup fail and panic the server (not run) |
| blob size ignored by the dmabuf import | yes; the author's NOTE at :977 | no effect today: the size only feeds `shmem_map`, which needs the backend channel that the Xen frontend doesn't offer (renderer.rs:450-454) |
| `create_host_shm_blob` without a `use_shareable_ring_blob` check (context.rs:757-760) | yes, source | a guest-sized memfd and mapping per resource; address space, not memory, until something writes to it |
| `cmd_size == 0` loop, empty-ring panic and double INIT (EXP-U35-F02 to F04) | still unfixed in `ec9b7409` (context.rs:898, common.rs:159, `initialize` at :139) | duplicate of tracker `proofs/magma-gpu__rutabaga_gfx__cross-domain-guest-commands` |
| `CMD_SUBMIT_3D` size checked only against `available_bytes` (protocol.rs:884) | yes, source | overlapping descriptors let one command ask for up to 4 GiB; the chain length stops at `u32::MAX` (virtio-queue chain.rs:187) |
| the default non-Xen build fails on `dmabuf.into_buf()` (renderer.rs:413) | yes, `cargo check` in the delta lane's `test-output.txt` | a build break that no qube can reach; the tracker noted the older `RawFd` form |

Threat model. The attacker and boundary are the same as for lead 2: a qube with the device, sending commands to the server in dom0. The effects are a crash or abort of the server, memory pressure in dom0 while it allocates, or a full fd table in the server. The grant check keeps every exported page inside the attacking qube. So this is availability and robustness, not a Qubes security issue, and the server doesn't ship yet.

Duplicates: QubesOS/qubes-virtgpu-host has only #1. Our QubesOS/rust-vmm#1 and rust-vmm/rust-vmm#221 cover lazy grant access, not `get_os_handle`, and the pull request's diff doesn't touch it. The table shows the overlap with the tracker. I couldn't search magma-gpu/rutabaga_gfx or QubesOS/qubes-issues, because the shared anonymous GitHub quota ran out.

## Next steps for the orchestrator

- Lead 2: update the tracker proof `proofs/QubesOS__qubes-virtgpu-host__xen-grant-lifetime` with the three residual arms on `5b5ebc7` (harness, this lane) and the two corrections above. Keep it tracker-only until the preview ships, then judge the kind again. A live two-domain run is optional for the tracker and required before any public claim.
- Leads 1 and 3: tracker notes at most, because non-security submissions are stopped. If a preview package raises the open-file limit, check lead 1 again.

## Evidence in this folder

| File | Content |
|---|---|
| `harness/xen_ring_lifetime.rs` | the harness, built as an example of the crate at `5b5ebc7`; `HARNESS_MODE` picks the arm and `HARNESS_REUSE=1` adds the unrelated mapping |
| `harness/gntshim.c` | the gntdev stand-in, byte-identical to `poc/gntshim.c` in the tracker proof |
| `harness/*-in-container.sh` | the three container scripts |
| `harness/run.log`, `fdlimit.log`, `osh.log` | the outputs quoted above |

To run it again, copy the example into `vhost-device-gpu/examples/` of a `5b5ebc7` checkout. Then run the scripts in the f44 build container with the scratch folder mounted at `/work`, the checkout in `src/qubes-virtgpu-host` and `gntshim.c` in `harness/orig/`. Set `CARGO_TARGET_DIR` and `CARGO_HOME`, and allow network access for the git dependencies.
