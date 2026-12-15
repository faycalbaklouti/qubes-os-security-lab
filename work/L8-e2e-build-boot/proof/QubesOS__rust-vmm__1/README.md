# Live Two-Domain Xen 4.19.6 Grant Proof: QubesOS/rust-vmm#1

PR head tested: `14af3454e61b36c5cc2005a609ba8d685ebde7d6` (base `os-handle`: `f811a5d05cef9c483b822960f82fd4dee334ad01`)

Status: `DRAFT_NEEDED` (live two-domain Xen 4.19.6 `/dev/xen/gntalloc` <-> `/dev/xen/gntdev` proof completed; full `vhost-user` Xen-grant QEMU frontend is not shipped in Qubes OS 4.3.2)

## Environment

- Host: bare-metal Qubes OS 4.3.2 (`xen_version: 4.19.6`, `6.18.64-1.qubes.fc41.x86_64`, KSM off in dom0)
- Guest domain: real Xen PVH guest (`fedora-44-xfce`, `domid=1009`, `/dev/xen/gntalloc` exporting 16 contiguous grant references `1289..1304`)
- Backend domain: dom0 Rust probe linking `vm-memory` from stock `f811a5d` vs PR #1 `14af345` against real `/dev/xen/gntdev`

## Results

| Live `/dev/xen/gntdev` (`GRANT \| NO_ADVANCE_MAP`) operation | Stock (`f811a5d`) | PR #1 (`14af345`) |
|---|---|---|
| `get_host_address(0x100)` | Returned bogus `Ok(0x100)` | Returned `Err(HostAddressNotAvailable)` |
| Unguarded `get_atomic_ref::<u64>` | Process crash (`SIGSEGV`) | Returned `Err(UnsupportedLazyMapping)` |
| Cross-page `VolatileArrayRef::<u64>::copy_to` (`0xff0`, 4 elements) | Process crash (`SIGSEGV`) | Succeeded (`[0x1111222233334444, ...]`) |
| 16 KiB overlapping `copy_to_volatile_slice` (+16 B shift across grant pages) | Process crash (`SIGSEGV`) | Succeeded (`mismatches=0/16384`, verified in guest RAM) |
| Regression: zero-len `get_slice(0x100, 0)` + virtio ring round-trip | Passed | Passed (`ACK:VIRTIO_PING_OVER_XEN_GRANTS` observed in guest) |

## Scope Not Covered (Why PR Is Draft)

Qubes OS 4.3.2 does not currently ship a QEMU `vhost-user` frontend with Xen grant-address translation (`0x8000_0000_0000_0000` flag) or a production `rust-vmm` `vhost-device-*` package, so an end-to-end QEMU `vhost-user` guest boot could not be run on the shipped distribution.
