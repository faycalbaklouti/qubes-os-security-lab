# Proof: `xenvbd` runtime `sector-size` mutation and `AdapterGetNextSGEntry` bounds

- **Upstream commit:** `xenbits/pvdrivers/win/xenvbd` `master` `df4cd2c55715cbca1e8f5739e346830e5f09d297` (and Qubes OS 4.3 `qubes-windows-tools-4.3.0-1` pin `db1af4dede92`).
- **Environment:** Bare-metal Qubes OS 4.3.2 (`xen_version 4.19.6`, `qubes-core-dom0-4.3.53-1.fc41`, `KSM off`), Windows 11 Enterprise Evaluation Build `26300.9457` with Driver Verifier standard flags (`0x001209bb`, Special Pool enabled) active on `xenbus.sys`, `xeniface.sys`, `xenvbd.sys`, `xenvif.sys`, and `xennet.sys`. Shared-host qube names are mapped consistently in `pv-e2e-live.log` (`e2e-u33-win` -> `win11-qwt`, `e2e-u33-blk` -> `test-blk`, `e2e-u33-net` -> `test-net`).
- **Stock drivers:** QWT 4.3.0-1 `<public-ip>` (`xenvbd.sys` SHA-256 `ab8487bff3c339663aa872e67fe8095da8be33470ac5c8d76610951452286613`).
- **Patched drivers:** Built with EWDK/MSVC as matched `<public-ip>` set (`xen.sys`, `xenbus.sys`, `xenfilt.sys`, `xeniface.sys`, `xenvbd.sys`, `xencrsh.sys`, `xenvif.sys`, `xennet.sys`), test-signed SHA-256 (`Status=Valid`) under `testsigning Yes` (`xenvbd.sys` SHA-256 `daee4ab0d3deeb7ce6a0c1b5b6e40420d00ac0a4d0d6121c864483839c364c28`).

## Before / after / reverted results

| Check | Stock (`<public-ip>`) | Patched (`<public-ip>`) | Reverted (`<public-ip>`) |
|---|---|---|---|
| Source-bound ASan (`df4cd2c` verbatim `FrontendReadDiskInfo` + `BlkifRingPrepareReadWrite` + `AdapterGetNextSGEntry`) | `heap-buffer-overflow` READ 8B past 40B `SGList` | Rejected `512 -> 4096`; `grants=1`, `SGIndex=1/1`, `rc=0` | `heap-buffer-overflow` reproduced |
| Live XenStore `sector-size 512 -> 4096` on mounted 128 MiB PV block disk | `logicalSector` flipped `512 -> 4096`, GPT `D:` disappeared (`style=MBR`), raw 512B read failed, 4x Disk Event ID 51 errors | Kept `logicalSector=512`, `style=GPT`, `D:` intact, 512B `WriteThrough` readback `match=True`, raw 512B read `bytes=512`, 0 errors | Immediate Windows kernel bugcheck **`0x0000001a (0x1233, 0x89073, 0x1, 0x0)`** (`MEMORY_MANAGEMENT`, invalid/unowned PFN `0x89073` in MDL; Event ID 1001, `MEMORY.DMP` saved) |

## Must-keep-working checks (patched `<public-ip>` stack under Driver Verifier)

- Clean boot to Windows 11 desktop with Driver Verifier active on all 5 Xen PV drivers (0 violations, 0 pool allocation failures).
- PV block attach, GPT NTFS mount, 512-byte `WriteThrough` write/readback (`match=True`), raw 512-byte `PhysicalDrive3` read (`bytes=512`), and detach.
- PV network delivery of 32 malformed/edge-case frames (14B runt, truncated IPv4/IPv6, bad IHL/checksum/TCP data offset, 802.1p priority-tagged VLAN 0, 1514B MTU) followed by 4/4 ICMP ping replies (`0% loss`).
- Clean shutdown and revert back to stock `<public-ip>`.

## Not covered

- Upstream `xenvbd` `master` (`df4cd2c`) was verified via verbatim source-bound ASan/UBSan and clean `git apply --check`; the live Windows guest ran the QWT 4.3.0-1 pinned driver tree with the equivalent patch applied.
