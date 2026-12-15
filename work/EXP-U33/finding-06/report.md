# U33-F06: `xenbus` `StorePermissionToString` debug-only `BufferSize > 1` check (latent kernel-API hardening; unreachable from `xeniface`)

`StorePermissionToString` in `xenbus` checks `BufferSize > 1` only with `ASSERT`, so a kernel caller that fills all 4096 bytes of `PermissionString` in `StorePermissionsSet` and passes one more entry writes 1 byte past the buffer and underflows `BufferSize - 1` to `0xFFFFFFFF` in release builds.

**Reachability note (important):** This is **not** reachable from userspace through `xeniface`. Both the Qubes pin (`xeniface` `7b8732cba3e0`, `src/xeniface/ioctl_store.c:346`) and upstream `master` (`e2ae4b01e407`, `src/xeniface/ioctl_store.c:415`) reject `In->NumberPermissions > 255`. At most 255 permission entries fit well under 4096 bytes (`255 * 12 = 3060 < 4096`), whereas filling 4096 bytes requires ~1366 short entries. It is a latent kernel-API defense-in-depth bug only.

- **Affected versions:** Qubes Windows Tools 4.3.0-1 (`omeg/xenbus` pin `1647577a1f2e`) and upstream `xenbits/pvdrivers/win/xenbus` `master` (`2c88bee40300`).
- **Threat-model classification:** `bug:low` (latent kernel-API hardening; non-security; `tracker-only`).
- **Evidence tier:** Source verification on both `xenbus` (`src/xenbus/store.c:2085-2119`) and `xeniface` (`src/xeniface/ioctl_store.c:346,415`), standalone C UBSan model (`h4_xenbus_store_perms.c` demonstrating the kernel-API invariant directly), and clean EWDK release compilation (`xenbus.sys`).
- **Fix:** Return `STATUS_BUFFER_OVERFLOW` when `BufferSize < 2` (`patches/rfc-xenbus/0001-xenbus-Check-remaining-buffer-size-in-StorePermissio.patch`, authored by `anthropic/claude-fable-5-2`).
