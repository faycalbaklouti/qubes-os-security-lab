# Lane N3 Security Review: Qubes Experimental Rust vhost/virtio Stack (12 Dec 2026)

None of the repositories reviewed here is installed or enabled in Qubes OS R4.3 (4.3.2), so standard Qubes users are unaffected. Only developers and early testers opting into Qubes' upcoming x86-64 PVH `virtio-gpu` technical preview (`qubes-vhost-frontend` paired with `qubes-virtgpu-host` and out-of-tree Linux kernel patches) are affected.

In this architecture, `qubes-vhost-frontend` runs in the backend domain (such as dom0 or a GuiVM) as the privileged broker with access to `/dev/xen/privcmd`, `/dev/xen/evtchn`, `/dev/xen/gntdev`, and `xenstored`. One process serves `virtio-mmio` devices across one or more PVH guests and forwards memory tables and vring fds over Unix sockets to unprivileged `vhost-user` device backends.

---

## 1. `QubesOS/qubes-vhost-frontend` (`xenbus`: `3c14c57b1621..890f0694ddef`)

| Field | Value |
|---|---|
| Verdict | `BUG` (non-QSB; experimental, unshipped technical-preview code) |
| Reviewed commit | `890f0694ddeff74a9ddf6790456b0d779dcddaee` ("Make the fork official", 2026-12-12) |
| Baseline commit | `3c14c57b16212d9c722d40b24cc9ad788ed2be03` (history rewritten: 6 commits replaced, 35 commits ahead of merge base `66ee282`) |
| Evidence tier | Harness (`RUSTFLAGS="-D warnings" cargo test` against unmodified production code at `890f0694ddef`, 6/6 tests passing in `cargo-test-verification.log`) + Source reading (all 2,279 lines) |

### What improved since `3c14c57b1621`

The branch inlined `vhost-user-frontend` into `src/vhost_user_frontend.rs` (`f13b8e779137`) and switched from `QubesOS/vhost` to crates.io `vhost 0.18.1` (`a6deea43dce1`). It removed foreign-mapping mode (`b02396b816e5`), leaving Xen grant mappings (`MmapXenFlags::GRANT`) as the only guest memory path, and drops `mem: GM` at the end of `VhostUserDevice::activate()` (`src/vhost_user_frontend.rs:431-481`) so `qubes-vhost-frontend` does not retain guest grant mappings in its own address space after sending `SET_MEM_TABLE` and `SET_VRING_ADDR` to the backend.

Commits `9420384a529b` and `a589dfb62000` fixed five of the six guest MMIO panics reported in `sub-a1`:
- `queue_sel` out-of-bounds indexing (`src/mmio.rs:170-173, 218-225, 395-398`)
- `ioreq.size > 8` config-buffer slice bounds (`src/mmio.rs:151, 164`)
- `device_features_sel` / `driver_features_sel > 1` shift overflow (`src/mmio.rs:185, 229, 235`)
- `panic!()` on zero ring addresses (`src/mmio.rs:410-412`)
- `Queue::new(...).unwrap()` on zero or non-power-of-two `u16` queue sizes (`src/mmio.rs:402-404, 414-415`)

Commit `e97681e2c224` also stopped holding the global `XenFrontend.guests` mutex across `guest.remove_device(dev_id)` (`src/frontend.rs:75-93`) and stopped holding `guest.devices` across `dev.io_event(ioreq)` (`src/guest.rs:157-161`). Commit `03c1f62e6888` replaced `handle.join().unwrap()` on guest thread exit (`src/guest.rs:229-231`).

### Verified bugs in `890f0694ddeff74a9ddf6790456b0d779dcddaee`

#### BUG-1 (Functional / Lifetime Regression): Premature `Drop` of `XenEventChannel` in `XenDevice::setup` unbinds every device's guest interrupt port

Location: `src/device.rs:79-80, 114-130` and `src/xec.rs:49-55, 81-85` (introduced in `5fd299ac5aeed77e45ea8f3542229e77ce19a20b`, "Remove dead code"). Evidence tier: Source reading.

`XenDevice::setup` creates `let mut xec = XenEventChannel::new()?;`, binds the guest's `event-channel` from Xenstore via `let local_evtch = xec.just_bind(guest.fe_domid, evtchn)?;`, and registers an `EventFd` on `(xec, local_evtch)` via `XenInterrupt::new(&mut xec, local_evtch)` (`IOCTL_EVTCHN_EVENTFD`). Commit `5fd299ac5aee` deleted the `xec: XenEventChannel` field from `struct XenDevice` because it was never read after construction.

`XenEventChannel` implements `Drop` (`self.unbind()`, calling `IOCTL_EVTCHN_UNBIND` on every port in `self.ports`) and owns the `/dev/xen/evtchn` `File`. As soon as `XenDevice::setup` returns `Ok(dev)` at line 129, `xec` goes out of scope, unbinds `local_evtch`, and closes `/dev/xen/evtchn` before the device even enters `XenbusStateConnected`. This breaks backend-to-guest virtqueue interrupt delivery (`SET_VRING_CALL`). It is a functional regression rather than a privilege escalation.

#### BUG-2 (Guest-to-Backend DoS / Panics): Remaining guest-controlled MMIO panics, `u64` underflow, and `u32 -> u16` queue-size truncation in `src/mmio.rs`

Location: `src/mmio.rs:242, 269-281, 313-314, 371-385, 394-452`. Evidence tier: Harness (`cargo test` against `890f0694ddef` in `cargo-test-verification.log`).

Untrusted guest MMIO writes still trigger panics on the `guest <domid>` thread through four paths:

1. Stale regions across `VIRTIO_MMIO_QUEUE_READY = 0` or duplicate `QUEUE_READY = 1` (`src/mmio.rs:270-280, 394-440`). `init_vq` never checks `vq.ready != 0`, and `destroy_vq()` (`QUEUE_READY = 0`) drains `self.queues` without clearing `self.regions`. Writing `QUEUE_READY = 1` twice for the same `queue_sel` (on any multi-queue device such as 2-queue `gpu`) or toggling `QUEUE_READY` `1 -> 0 -> 1` pushes duplicate `GuestRegion` entries into `self.regions` and panics at `GuestRegionCollection::from_regions(...).unwrap()` (`src/mmio.rs:439`, verified by `verify_destroy_vq_leaves_stale_regions_and_panics_mem_while_poisoning_gdev`).
2. Arithmetic underflow when a guest ring address lacks `XEN_GRANT_ADDR_OFF` (`src/mmio.rs:382`). Commit `a589dfb62000` added `.saturating_sub(...)` at lines 372 and 382, leaving the inner `(offset - XEN_GRANT_ADDR_OFF)` subtraction at line 382 unchecked. If any sorted region ends below `XEN_GRANT_ADDR_OFF` (`1 << 63`), lines 374-375 set `offset < XEN_GRANT_ADDR_OFF` and line 382 underflows `u64` (panicking in debug builds and wrapping in release builds, verified by `verify_grant_remaining_regions_underflow_when_addr_below_grant_off`).
3. Overlapping, nested, or ungranted ring addresses (`src/mmio.rs:313-314, 374-375, 439`). Guest-controlled `desc`, `avail`, and `used` addresses reach `MmapRegion::from_range(range).unwrap()` (panicking when `/dev/xen/gntdev` `IOCTL_GNTDEV_MAP_GRANT_REF` rejects an ungranted ref) and `GuestRegion::new(mapping, addr).unwrap()` (panicking if `addr + size` overflows `u64`). Overlapping ring addresses (or nested regions that move `offset` backwards at lines 374-375) panic at `GuestRegionCollection::from_regions(...).unwrap()` (`src/mmio.rs:439`, verified by `verify_nested_queue_regions_move_offset_backwards_and_panic_mem`).
4. `u32 -> u16` truncation and missing `size_max` check on `VIRTIO_MMIO_QUEUE_NUM` (`src/mmio.rs:242, 400, 414, 426`). `vq.size` is stored as an unchecked `u32` without enforcing `vq.size <= vq.size_max`. `Queue::new(vq_size as u16)` validates only the truncated low 16 bits (for example, `0x0010_0400` truncates to `1024` and passes), whereas `map_grant_queue_regions(&queue, vq_size as usize, domid)` uses the full `u32` (`1,049,600` descriptors = `16,793,600` bytes = 4,100 grant entries), causing transient multi-megabyte heap allocations in `GntDevMapGrantRef` followed by a `.unwrap()` panic at `src/mmio.rs:313` (verified by `verify_vq_size_u32_truncation_passes_queue_new_with_oversized_length`).

#### BUG-3 (Cross-Guest DoS): Global `XenFrontend.guests` mutex remains vulnerable to unbounded guest hold, AB-BA deadlock, and multi-device poisoning

Location: `src/frontend.rs:68`, `src/xs.rs:80-100`, `src/guest.rs:139-140`, `src/mmio.rs:113-115, 447-451`, `src/device.rs:202`. Evidence tier: Harness (`cargo test` for resettable `wait_timeout` loop and receiver-first `gdev` mutex poisoning) + Source reading.

Because `qubes-vhost-frontend` runs one multi-guest process (`src/main.rs:100-120`), a malicious guest can still stall, deadlock, or poison device lifecycle management for all other guests through three paths:

1. Resettable per-iteration Xenstore watch timeout while holding `XenFrontend.guests` (`src/frontend.rs:68`, `src/device.rs:72`, `src/xs.rs:80-100`). `XenFrontend::add_device` locks `self.guests` for the entire `XenDevice::new` call. Commit `95ac72e942df` added `WAIT_STATE_TIMEOUT_MS = 10_000`, but passes it per `epoll.wait_timeout` iteration inside `loop` while watching guest-writable `&fe` (`/local/domain/<D>/device/virtio-mmio/<dev>`). Any guest write to `&fe/state` with a non-terminal state (such as `"1"`) or to any subnode under `&fe` within 10 seconds wakes `epoll`, consumes the watch event, and restarts a fresh 10-second wait indefinitely (verified by `verify_wait_timeout_loop_resets_indefinitely_on_periodic_guest_writes`). `VhostUserDevice::new` also retries `Frontend::connect` for up to 60 seconds (`src/vhost_user_frontend.rs:184-199`) while `XenFrontend.guests` is locked.
2. AB-BA lock-order inversion between `guest.xec` and `guest.xfm` while holding `XenFrontend.guests` (`src/guest.rs:139-140` vs `src/mmio.rs:113-115`). On the per-guest I/O thread, `XenGuest::io_event` locks `self.xec` first and `self.xfm` second. When a second device is added for an active guest, `XenFrontend::add_device` locks global `self.guests` and calls `XenMmio::new`, which locks `guest.xfm` first and `guest.xec` second. Concurrent guest MMIO traffic during second-device hotplug can deadlock both threads with `XenFrontend.guests` held.
3. Multi-device global mutex poisoning after any `io_event` panic (`src/mmio.rs:113, 447-451`, `src/device.rs:202`, `src/frontend.rs:68`). Any panic inside `XenMmio::io_event` (BUG-2) unwinds `XenGuest::io_event` while holding `guest.xec` and `guest.xfm`, poisoning both mutexes. In `dev.gdev.lock().unwrap().activate(self.mem(), ...)` (`src/mmio.rs:447-451`), Rust evaluates the receiver `dev.gdev.lock().unwrap()` before argument `self.mem()`, so a panic in `self.mem()` also poisons `dev.gdev` (verified in `cargo test`). That causes `remove_device` -> `dev.exit()` -> `self.gdev.lock().unwrap().reset()` (`src/device.rs:202`) to panic before removing the failed `XenGuest` from `FrontendGuests`. If another device is added for that `fe_domid`, `XenFrontend::add_device` locks `XenFrontend.guests` and calls `XenMmio::new` -> `guest.xfm.lock().unwrap()`, panicking while holding `XenFrontend.guests` and poisoning the global mutex process-wide.

### Additional concerns (`CONCERN` / hardening) in `890f0694ddef`

1. `XenForeignMemory` aliasing `&mut ioreq` and 128-vCPU page bound (`src/xfm.rs:36-37, 61-71`). `map_resource` maps `nr_frames = 1` (one 4096-byte `shared_iopage` = 128 32-byte `ioreq` slots) without checking `vcpus <= 128` (`vcpu = 128` steps to offset 4096 past the mapping, verified in `cargo test`). `ioreq(&self, vcpu)` also fabricates `&mut ioreq` from `&self` without `UnsafeCell` or volatile reads/writes over memory shared with Xen and the Linux kernel's `privcmd` `ioeventfd` worker. `vcpus` is toolstack-configured rather than guest-controlled, and current callers serialize through `guest.xfm`.
2. Mapping lifetime across guest device reset (`VIRTIO_MMIO_STATUS = 0`) and unpaired `set_ioeventfd` (`src/mmio.rs:124, 241`, `src/xdm.rs:99`). Writing `0` to `VIRTIO_MMIO_STATUS` only stores `self.status = 0` without resetting `VhostUserDevice`, clearing `driver_features`/`queues`/`regions`, or closing the backend's advance-mapped virtqueue grant mappings. Across guest driver reload (`rmmod`/`modprobe`) or guest kexec/reboot, the backend keeps old virtqueue grant refs pinned (preventing guest grant revocation), `driver_features` retains stale OR'd bits, and re-activation leaks the previous worker thread. `clear_ioeventfd` is dead code and never called on device removal.
3. Downstream lazy Xen grant UB in `vm-memory` remains unpatched (`QubesOS/rust-vmm#1` / `rust-vmm/rust-vmm#221`). `qubes-vhost-frontend` now mandates grant mode and maps all non-virtqueue guest address space with `MmapXenFlags::GRANT | MmapXenFlags::NO_ADVANCE_MAP` (`src/mmio.rs:373, 384`), forwarding those regions via `SET_MEM_TABLE` to `qubes-virtgpu-host`. Because `QubesOS/rust-vmm#1` and `rust-vmm/rust-vmm#221` remain open and unmerged (and crates.io `vm-memory 0.18.0` is unpatched), the backend side remains exposed to the lazy-grant UB verified in Advisory 62.
4. Sub-page ring alignment assumption and `get_dom_size` grant bound (`src/mmio.rs:41-55, 344-361`). `vm-memory 0.18.0` `MmapXenGrant::mmap_range` maps `pages(size)` at `(addr & !XEN_GRANT_ADDR_OFF) / page_size()` without adding `addr % page_size()` to the returned pointer, so sub-page virtqueue ring addresses alias offset 0 of the grant page. Also, `get_dom_size` (`(nr_pages - 4) << XC_PAGE_SHIFT`) underflows if `nr_pages < 4` on a dying domain and conflates guest RAM pages with the maximum grant-table reference index (`gref << PAGE_SHIFT`) for small VMs (<128 MiB).

---

## 2. `QubesOS/vhost` (`xen-frontend`: `4c3ab320fafc..479090d4e285`, plus `main`: `..2a8b867a59a2`)

| Field | Value |
|---|---|
| Verdict | `CLEAN` |
| Reviewed range | `4c3ab320fafc7f9654d32813d01aa2971c1b0dea..479090d4e28572a6b3c365c2838dc27edd793807` (6 commits on `xen-frontend`) + `xen-frontend..2a8b867a59a2afe4b63a0fa880cc8e05fb8820cf` (6 commits on `main`) |
| Evidence tier | Harness (`cargo check --workspace --features xen`; `cargo test -p vhost --features vhost-user-frontend,vhost-user-backend,xen` passing 81/81 tests; `cargo test -p vhost-user-frontend --features xen` building cleanly) + Source reading |

### Commit assessment (`xen-frontend`)

- `cb46caf80314` ("vhost-user-frontend: nuke copied seccomp code from orbit") deletes `vhost-user-frontend/src/seccomp_filters.rs` (inherited Cloud Hypervisor thread filters). Inspection of `3c14c57b1621:src/device.rs:121` confirmed the caller always passed `SeccompAction::Allow` (which returned an empty BPF program and applied no filter), so no active sandbox was removed.
- `a13e2044daba`, `a5ce13449803`, and `deb6a4e07735` remove unused backend auto-reconnect, dirty-page live migration (`memfd_create` `unsafe` syscall), pause/resume barriers, inflight tracking, and slave-request handlers.
- `a2e5e2991f82` ("vhost-user-frontend: Don't panic when socket's gone") replaces `.unwrap()` on `get_config` and `set_config` in `Generic::read_config` / `write_config` with `exit_evt.write(1)` and early return (leaving the caller's zero-initialized read buffer intact).
- `479090d4e285` ("vhost-user-frontend: more robustness") fixes a file-descriptor double-close hazard in `VhostUserCommon::shutdown`, which previously called `unsafe { libc::close(vu.lock().unwrap().socket_handle().as_raw_fd()) }` while `Frontend`'s `UnixStream` still owned that fd and would close the same fd number again on `Drop`. Replaced with `self.vu = None;`. Also propagates `update_mem_table` errors and removes `.unwrap()` from `VirtioCommon::reset`.

### Comparison with `main` (`xen-frontend..2a8b867a59a2`) and consumer status

`qubes-vhost-frontend` (`a6deea43dce1`) unforked `vhost` to crates.io `vhost 0.18.1` and inlined `vhost-user-frontend`, and `qubes-virtgpu-host` uses crates.io `vhost 0.17` / `vhost-user-backend 0.23`, so `QubesOS/vhost` currently has no downstream consumer in the stack.

The 6 commits on `main` not on `xen-frontend` were also inspected: `ed821c2bb802` (`SET_LOG_BASE` variable reply length for live migration, unused on Xen), `0ec89b0c9a7b` and `d53025279476` (fixes a 1-fd leak per dropped `VringEpollHandler` in `vhost-user-backend`), `c4cf84660ba7` (replaces `userfaultfd` crate with sound `#[repr(C)]` `ioctl` wrappers behind `postcopy`, which is compile-time mutually exclusive with `xen`), `a3a6b98` (release metadata for `vhost 0.18.1` / `vhost-user-backend 0.24.1`), and `2a8b867` (`nix` 0.31 to 0.32). None introduces a security issue.

---

## 3. `QubesOS/rust-vmm-xen` (`virtio-pvh`: `a521dc7f11d6..96695ad21678`)

| Field | Value |
|---|---|
| Verdict | `CLEAN` for the 2 diverged commits (`CONCERN` unchanged for pre-existing privileged FFI wrappers in `xen-ioctls/src/xfm/xfm.rs`) |
| Reviewed range | `a521dc7f11d6ffeda73ab1e04a0dc70e97cb82a8..96695ad21678039c0e39757989076f27675ededd` (diverged by 1, 2 new commits on `virtio-pvh`, pinned in `qubes-vhost-frontend/Cargo.lock`) |
| Evidence tier | Harness (`cargo test --workspace`, 62 `xen-sys` layout tests passing) + Source reading |

### Commit assessment

- `c5e352a2c665` ("xen-store: Remove unnecessary nix dependency") drops `nix = "0.24.1"` from `xen-store/Cargo.toml` and imports `iovec` and `E2BIG` directly from `libc`. Zero functional or ABI change.
- `96695ad21678` ("xec: [XXX] add wrapper for IOCTL_EVTCHN_EVENTFD") is an identical rebase of previously audited `a521dc7f11d6` onto `c5e352a2c665`. It defines `#[repr(C)] pub struct XenIoctlEvtchnEventfd { pub port: u32, pub event_fd: i32, pub flags: u32 }` (`_IOW('E', 8, ...)`) and `XenEventChannelHandle::assign_eventfd(&mut self, port: u32, event_fd: RawFd)`, passing a stack-initialized struct via `std::ptr::addr_of_mut!(eventfd)` and checking `ret == 0`. No memory-safety defect in the wrapper itself.

Pre-existing privileged-caller error-cleanup defects noted in the earlier audit in `xen-ioctls/src/xfm/xfm.rs` (`if !addr.is_null()` inversion on `IOCTL_PRIVCMD_MMAP_RESOURCE` failure at line 105, VMA leak on non-`ENOENT` `IOCTL_PRIVCMD_MMAPBATCH_V2` failure, `vaddr as i8 == -1` instead of `vaddr == libc::MAP_FAILED`, and unchecked page-count shifts) were not modified and remain unreachable from untrusted guest input.
