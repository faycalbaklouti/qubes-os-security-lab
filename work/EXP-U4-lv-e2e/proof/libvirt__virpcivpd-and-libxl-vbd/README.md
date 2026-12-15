# libvirt: two small upstream bugs (PCI VPD parser, libxl block stats sector size)

Two unrelated, low-impact libvirt bugs, both still present on libvirt `master` (`1ee0aa4abda9`,
2026-12-12; both patches in `patch/` apply there). Neither is reachable from normal Qubes OS 4.3.2
operation, so this is upstream-only material.

## 1. `virpcivpd.c`: CP keyword over-read in a debug message, and a leak on a repeated 0x82 resource

- A binary-format VPD field (`CP`) is copied into a buffer of exactly `fieldDataLen` bytes with no NUL,
  then printed with `%s` in the "unhandled PCI VPD r/w keyword" debug message. Only reachable with debug
  logging on for the node device driver, and the data comes from the PCI device's VPD.
- A second `0x82` (identifier string) resource overwrites `res->name` without freeing the first one
  (10-byte leak per extra resource in the test).

Unit evidence (libvirt 10.5.0 `virpcivpd.c` built with ASan/LSan; the harness wraps `g_strdup_vprintf`
so the read inside uninstrumented glib is visible):

| Case | Stock | Patched (`patch/05a-...`) |
|---|---|---|
| `CP` field, debug logging on | `heap-buffer-overflow ... READ of size 5 ... 0 bytes after 4-byte region` (`unit/log_05_stock_cp_asan.txt`) | clean, `CP` skipped (`unit/log_05_fix_cp_asan.txt`) |
| two `0x82` resources | `Direct leak of 10 byte(s)` (`unit/log_05_stock_vpd-dup-0x82-leak.txt`) | `PASS` (`unit/log_05_fix_vpd-dup-0x82-leak.txt`) |

No live test: the lab has no PCI device with VPD.

## 2. `libxlDiskSectorSize()`: the guest picks the sector size dom0 uses for `virDomainBlockStats`

`libxlDiskSectorSize()` reads `/local/domain/<domid>/device/vbd/<devno>/backend`, which is in the guest's
own frontend directory and writable by the guest, then reads `<that path>/physical-sector-size`. A guest
can point it at a node it owns and choose the multiplier for `rd_bytes`/`wr_bytes`. libxl keeps a
dom0-only copy of the same path under `/libxl/<domid>/device/vbd/<devno>/backend`
(`live/xenstore-permissions.txt`: frontend keys `(n<domid>,r0)`, `/libxl/...` keys `(n0)`).

Impact is wrong statistics only; Qubes OS 4.3.2 has no caller of `virDomainBlockStats`.

Live on a Qubes OS 4.3.2 dom0 (nested lab, KSM on at L0), `virsh domblkstat` after the guest ran, as root:
`xenstore-write device/vbd/51712/backend /local/domain/<id>/data/fake data/fake/physical-sector-size 1048576`

| | Stock `libvirt-daemon-driver-libxl-10.5.0-3.fc41` | Patched (same RPM + `patch/0021-...`) |
|---|---|---|
| `rd_bytes` before | 90910208 (`rd_req` 3397) | 91057664 (`rd_req` 3400) |
| `rd_bytes` after the guest write | **211735805952** (`rd_req` 3782) | 103198208 (`rd_req` 3763), still 512-byte sectors |

(`live/01-stock-domblkstat.txt`, `live/03-patched-domblkstat.txt`. The section headings in the patched
log say "stock domblkstat" because the same script ran both times; the swap logs `live/02`, `live/04` show
which RPM was installed: patched `.so` sha256 `2051a9f2...`, shipped `fc559d92...`.)

The patched RPM also contains the detach fix from the companion proof `libvirt__libxl-detach-uaf`; it was
built from the same Qubes spec (`scripts/build05b.sh`, `%check` skipped for this build).

## Restore

The shipped RPM was reinstalled afterwards and `rpm -V libvirt-daemon-driver-libxl` is clean
(`live/04-revert-to-shipped.txt`).
