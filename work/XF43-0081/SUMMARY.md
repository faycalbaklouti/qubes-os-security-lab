# Summary: XF43-0081 (`X43-0081` — `tools/libs/vchan/io.c:1-394`, tree `r43`)

## Counts

- **Functions reviewed:** 26 (all `built=yes`)
- **clean:** 24
- **lead:** 2 (`libxenvchan_write`, `libxenvchan_close`)
- **unreachable:** 0
- **not-built:** 0
- **Leads recorded in `FINDINGS.md`:** 3 (`X43-0081-01`, `X43-0081-02`, `X43-0081-03`)

## Reachability check (`scope.tsv`)

`scope.tsv` assigns `tools/libs/vchan/io.c` to class `G` with the note:
`libxenvchan and vchan-socket-proxy: libxl relays the stub domain's QMP socket through them; ring indexes and data live in memory the stub domain shares`.

Class `G` is accurate, but the reachability note is incomplete: Qubes OS's `qubes-core-vchan-xen` (`libvchan-xen`) wraps Xen's `libxenvchan.so` and invokes all 10 exported functions of `tools/libs/vchan/io.c`. Under Qubes OS defaults, every PVH/HVM AppVM, stub domain, and driver domain (`sys-net`, `sys-usb`) shares `struct vchan_interface` memory with dom0 daemons running `tools/libs/vchan/io.c` in both server mode (`qubesdb-daemon`, `qrexec-client`) and client mode (`qrexec-daemon`, `qubes-guid`, `pacat-simple-vchan`, `vchan-socket-proxy`).

## Leads by confidence

### High defect, high trigger under Qubes defaults (duplicate of open PR)
1. **`X43-0081-01`** (`tools/libs/vchan/io.c:364`, `libxenvchan_close`) — `defect: high`, `trigger under Qubes defaults: high`.
   - `libxenvchan_close()` calls `xengntshr_unshare()` on `ctrl->read.buffer` / `ctrl->write.buffer` outside `if (ctrl->ring)` and calls `close_xs_srv(ctrl)` unconditionally when invoked from `libxenvchan_server_init()` error paths (`init.c:369, 372, 375`), reading uninitialized/stale `read.buffer`, `write.buffer`, and `xs_path` pointers (`munmap()` on uninitialized/stale address + `xs_rm()` and `free()` / double-free on reconnect in dom0 `qubesdb-daemon` when a guest exhausts dom0 `xen_gntalloc` limit or exits during `libvchan_server_init()`).
   - Duplicate status: already tracked and patched by open PR `QubesOS/qubes-vmm-xen#224` (`work/L3-e2e-ipc/build/xen/0640-tools-libs-vchan-initialize-the-structure-before-err.patch`). Still unfixed in `r43`, `r44`, and `dev-qubes`.

### High defect, low trigger under Qubes defaults (duplicate of tracker item)
2. **`X43-0081-03`** (`tools/libs/vchan/io.c:266`, `libxenvchan_write`) — `defect: high`, `trigger under Qubes defaults: low`.
   - Blocking path runs `pos += do_send(ctrl, data + pos, avail)` without checking for `-1`. If `do_send()` returns `-1` at `pos == 0`, `size_t pos` underflows to `SIZE_MAX`, causing the next iteration to read out-of-bounds from `data - 1` into the peer-shared ring and (when `size >= wr_ring_size`) pass `avail = size + 1 > wr_ring_size` to `do_send()`, overflowing `wr_ring(ctrl)` in the second `memcpy()`.
   - Trigger assessment: on Linux dom0, `IOCTL_EVTCHN_NOTIFY` (`drivers/xen/evtchn.c:837-852`) does not propagate hypervisor send errors and never fails due to remote peer state on a locally bound port.
   - Duplicate status: duplicate of tracker item `LXV-09(c)` (`audit/tcb/linux-xen-vchan-qemu-tcb.md:37, 205`). Still unfixed in `r43`, `r44`, and `dev-qubes`.

### Medium defect, high trigger under Qubes defaults, benign on Linux dom0 (duplicate of tracker item)
3. **`X43-0081-02`** (`tools/libs/vchan/io.c:365`, `libxenvchan_close`) — `defect: medium`, `trigger under Qubes defaults: high` (benign on Linux dom0).
   - Qubes patch `0602-libvchan-use-xengntshr_unshare-instead-of-munmap-dir.patch` calls `xengntshr_unshare(ctrl->gntshr, ...)` on multi-page rings (`order >= 12`) without checking `ctrl->is_server`, passing the client's `xengnttab_handle *` union member to `xengntshr_unshare()` instead of calling `xengnttab_unmap()`. On Linux dom0, `osdep_gntshr_unshare()` ignores `xgs` and calls `munmap()`, and `xengnttab_close()` at line 389 closes `/dev/xen/gntdev` (`gntdev_release`), so no crash or permanent leak occurs on Linux (whereas `gntshr_unimp.c` calls `abort()`).
   - Duplicate status: duplicate of tracker item `LXV-09(b)` (`audit/tcb/linux-xen-vchan-qemu-tcb.md:37, 204`). Still present in `r43`, `r44`, and `dev-qubes` (and not changed by PR `QubesOS/qubes-vmm-xen#224`).

## Cross-file / non-lead notes

- Uninitialized `ctrl->blocking` read at `io.c:245, 259, 321, 340` originates in `tools/libs/vchan/init.c:338, 416` and `tools/vchan/vchan-socket-proxy.c:546` (outside this chunk; tracked in `X44-0247-04` and `QubesOS/qubes-vmm-xen#224`).
- `do_send` (`io.c:215-219`) and `do_recv` (`io.c:291-295`) read shared `wr_prod`/`rd_cons` without `READ_ONCE`/`volatile` before `xen_mb()`/`xen_rmb()`; inspecting GCC 13.3 x86_64 assembly across `-O0`, `-O1`, `-O2`, `-O3`, and `-Os` confirmed a single memory load in all builds (no double-fetch generated).
- `libxenvchan_is_open` (`io.c:347-353`) returns the raw `uint8_t` peer liveness byte (`0..255`) without clamping to the `{0, 1, 2}` values documented in `libxenvchan.h:172-177`; verified in-tree and `qubes-core-vchan-xen` callers have no memory-safety impact.

## Model record

- Session model (from `PI_PROVIDER` / `PI_MODEL` / `PI_REASONING_LEVEL` and transcript): `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning) performed all steps (metadata inspection, source-order function audit, compiler codegen verification, bug-class checklist, duplicate and variant search, and internal report authoring). No refusal fallback occurred. No submitted code or public prose was written.
