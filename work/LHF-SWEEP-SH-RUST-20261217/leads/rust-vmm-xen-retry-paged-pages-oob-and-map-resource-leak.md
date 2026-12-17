# Lead: rust-vmm-xen retry_paged_pages() out-of-bounds array read/write and xenforeignmemory_map_resource() inverted munmap cleanup

- **Plausible severity:** Medium in planned R4.4/VirtIO driver domain (Low / unshipped on Qubes OS 4.3)
- **Detected by:** `semgrep p/rust` (`unsafe-usage` in `xen-ioctls/src/xfm/xfm.rs`)
- **Known-finding check:** `N3-rust-vhost-fresh` briefly noted *"Pre-existing privileged FFI cleanup bugs in xen-ioctls/src/xfm/xfm.rs"*, but 0 matches exist in `/srv/qubes-lab/tracker/` or `EXP-U35` for the **out-of-bounds read/write in `retry_paged_pages()`** or the exact inverted `!addr.is_null()` condition in `xenforeignmemory_map_resource()`.

## Code reference

- Repository: `QubesOS/rust-vmm-xen` (`virtio-pvh` `96695ad21678`)
- File: `xen-ioctls/src/xfm/xfm.rs`
  1. **Out-of-bounds pointer arithmetic and kernel write in `retry_paged_pages()` (`xfm.rs:145-212`):**
     ```rust
     while i < pages {
         while i < pages {
             if unsafe { *err.add(i as usize) == -ENOENT } {
                 batch_start = i;
                 break;
             }
             i += 1;
         }
         let mut privcmd_mmapbatch_v2 = PrivCmdMmapBatchV2 {
             num: 1,
             dom: domid,
             addr: (addr as *mut u8).add((i << PAGE_SHIFT) as usize) as *mut c_void,
             arr: arr.add(i as usize),
             err: err.add(i as usize),
         };
     ```
     When the inner loop scans remaining entries and finds no `-ENOENT` (which happens on the final iteration after retrying any earlier faulted page before index `pages - 1`), it exits with `i == pages`. Because there is no `if i >= pages { break; }` guard before constructing `PrivCmdMmapBatchV2`, the function passes `arr.add(pages)` and `err.add(pages)`—one element **past the end** of both arrays—to `IOCTL_PRIVCMD_MMAPBATCH_V2`. The kernel privcmd ioctl reads 8 bytes out of bounds from `arr[pages]` and writes the 4-byte status code out of bounds to `err[pages]` (heap buffer overflow past `err_vec` allocated at `xfm.rs:224`).
  2. **Inverted error cleanup and ignored `addr` in `xenforeignmemory_map_resource()` (`xfm.rs:78-125`):**
     Line 78 allocates a VMA via `map_from_address()` only when `addr.is_null() && nr_frames != 0`. On ioctl error, line 105 checks `if !addr.is_null()` (inverted): when `addr` was NULL, the freshly mapped VMA is leaked; when a caller passes a non-NULL `addr`, line 70 ignored it (leaving `privcmd_mmapresource.addr = null_mut()`) and line 108 calls `munmap(NULL, nr_frames << PAGE_SHIFT)`.
  3. **VMA leak in `xenforeignmemory_map()` (`xfm.rs:228-257`):** On any `do_ioctl` error other than `ENOENT` (line 252) or any `retry_paged_pages` error (line 256), the `mmap()`ped `addr` is never unmapped.

## Data path from the other qube

- `rust-vmm-xen` provides the privileged Xen `privcmd` / foreign-memory ioctl wrappers used by Qubes's planned Rust VirtIO/vhost-user host stack (`qubes-vhost-frontend`, `qubes-virtgpu-host`).
- Whenever a privileged host/driver-domain daemon maps guest foreign pages via `xenforeignmemory_map()` and any page initially returns `-ENOENT` (paged-out guest page) before the last page in the batch, `retry_paged_pages()` retries that page and then unconditionally advances to `i == pages`, issuing an out-of-bounds `IOCTL_PRIVCMD_MMAPBATCH_V2` that writes 4 bytes past the end of `err_vec` (heap corruption inside the privileged VMM/driver-domain process).

## Threat-model placement

- **Attacker & controlled input:** A guest qube whose foreign-memory mapping hits a transient `-ENOENT` (or paged page) during a multi-page `xenforeignmemory_map()` call from a privileged driver domain / stubdomain.
- **Boundary crossed:** Guest memory state -> privileged Rust VMM / driver domain heap safety.
- **Precondition:** Unshipped in Qubes OS 4.3; relevant before the Rust VirtIO/vhost stack ships in R4.4 (and upstream in `rust-vmm/xen`).

## Minimal defensive reproduction idea

1. Extract or unit-test `retry_paged_pages()` logic under Miri or ASan with `pages = 2` and `err = [-ENOENT, 0]` (mocking `do_ioctl` to return `Ok(())`): on iteration 1, `i = 0` succeeds and `i` becomes `1`; on iteration 2, the inner loop scans `err[1] == 0`, exits with `i == 2 == pages`, and constructs `arr.add(2)` / `err.add(2)` out of bounds, triggering an immediate Miri/ASan out-of-bounds error.
2. Defensive fix direction (for a Claude writer lane): add `if i >= pages { break; }` immediately after the first inner `while` loop in `retry_paged_pages()`, fix `xenforeignmemory_map_resource()` to unmap `privcmd_mmapresource.addr` when `addr.is_null()` (and honor/reject non-null `addr`), and unmap `addr` on error paths in `xenforeignmemory_map()`.
