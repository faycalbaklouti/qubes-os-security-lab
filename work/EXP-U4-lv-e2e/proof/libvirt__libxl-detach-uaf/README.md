# libvirt libxl driver: failed live detach frees a device that is still in the domain definition

When a live detach fails in libvirt's libxl driver, `libxlDomainDetachHostPCIDevice()` frees the device
definition but leaves the pointer in `vm->def->hostdevs[]`. `libxlDomainDetachControllerDevice()` and
`libxlDomainDetachHostUSBDevice()` have the same pattern. libvirt `master` still has it (checked at
`1ee0aa4abda9`, 2026-12-12).

On a Qubes OS 4.3.2 dom0 with the shipped `libvirt-daemon-driver-libxl-10.5.0-3.fc41`, one failed
`virsh detach-device --live` of a PCI NIC was enough to:

- drop the NIC from the live XML while it was still in the qube,
- make the qube impossible to start again (`PCI device 0000:00:05.0 is in use by driver xenlight`) until
  `virtxend` was restarted,
- and, earlier in the same lab boot, crash `virtxend` twice with SIGSEGV in
  `virDomainHostdevDefFree()` called from `libxlDomainCleanup()` when the qube shut down.

With the 14-line fix built into the same RPM, the same steps keep the device in the XML, the qube restarts
normally and `virtxend` does not crash.

**Qubes impact: none found through Qubes tools.** On R4.3.2, `qvm-pci detach` never reaches this libvirt
call. `qubes/ext/pci.py` first looks the device up with `xl pci-list <qube>`, which is empty for HVM qubes
with a stubdomain (the device is listed under the `-dm` stubdomain). qubesd logs `Device 00_05.0 already
detached` and returns success without calling libvirt (`live/12-qvm-pci-detach-does-not-reach-libvirt.txt`).
So this is an upstream libvirt bug; only a dom0 root user calling libvirt directly can trigger it on Qubes.

## Environment

| | |
|---|---|
| System | Qubes OS 4.3.2 nested lab under KVM (KSM on at L0), emulated VT-d (`virt_caps ... hvm_directio`), 3 emulated e1000e NICs passed through |
| dom0 | kernel 6.18.64-1, `xen-hypervisor-4.19.6-7.fc41`, `xen-libs-4.19.6-7.fc41`, `qubes-core-dom0-4.3.53-1.fc41` |
| Stock | shipped `libvirt-daemon-driver-libxl-10.5.0-3.fc41` (`libvirt_driver_libxl.so` sha256 `fc559d92...`, identical to the Qubes repository RPM) |
| Patched | same spec (`qubes-core-libvirt` release4.3 `6075db6be6e7`) plus `patch/0020-...backport.patch`, built in a Fedora 41 container; `%check`: 139 OK, 0 fail (`build/build-summary.txt`) |
| Test qube | `e2e-u4lv-pci`: AppVM, HVM with stubdomain, 800 MiB, NIC `dom0:00_05.0` assigned; `sys-net` with 3 NICs for the second scenario |

## Result

| Scenario | Stock 10.5.0-3 | Patched 10.5.0-3 + fix |
|---|---|---|
| `virsh detach-device --live` of the NIC | `libxenlight failed to detach pci device 0000:00:05.0` | same error (libxl still fails; expected) |
| hostdevs in live XML after the failure (NIC still in qube) | **0** | 1 |
| restart the qube after the failure (5 cycles) | cycle 1 ok, cycles 2-5: **`PCI device 0000:00:05.0 is in use by driver xenlight`** | 5/5 ok |
| `sys-net` (3 NICs): failed detach of `00:04.0`, shutdown, start | hostdevs 3 -> **2**, restart fails: **`0000:00:04.0 is in use by driver xenlight`** | hostdevs 3 -> 3, restart ok |
| `virtxend` crash | SIGSEGV x2 earlier in the same boot after failed `sys-net` detach + shutdown (`live/04-...`); none in my 5 scripted stock failed-detach runs | none |

Stock, verbatim (`live/02-stock-5-cycles.txt`):

```
cycle 1: hostdevs before=1 detach='libxenlight failed to detach pci device 0000:00:05.0' hostdevs after=0 nic-in-qube=1 shutdown-rc=0 virtxend pid=16621 NRestarts=0
Error: Start failed: Requested operation is not valid: PCI device 0000:00:05.0 is in use by driver xenlight, domain e2e-u4lv-pci, see /var/log/libvirt/libxl/libxl-driver.log for details
```

Patched (`live/07-patched-5-cycles.txt`):

```
cycle 1: hostdevs before=1 detach='libxenlight failed to detach pci device 0000:00:05.0' hostdevs after=1 nic-in-qube=1 shutdown-rc=0 virtxend pid=17333 NRestarts=0
...
cycle 5: hostdevs before=1 detach='libxenlight failed to detach pci device 0000:00:05.0' hostdevs after=1 nic-in-qube=1 shutdown-rc=0 virtxend pid=17333 NRestarts=0
```

Stock crash stack, same lab boot, 15:55 and 16:09 UTC (`live/04-stock-segv-coredumps-same-boot.txt`):

```
Signal: 11 (SEGV)
#0  virDomainNetTeamingInfoFree (libvirt.so.0 + 0xd7075)
#1  virDomainHostdevDefClear (libvirt.so.0 + 0xdd606)
#2  virDomainHostdevDefFree (libvirt.so.0 + 0xdd76a)
#3  virDomainDefFree (libvirt.so.0 + 0xdde04)
#4  virDomainObjRemoveTransientDef (libvirt.so.0 + 0xdeb96)
#5  libxlDomainCleanup (libvirt_driver_libxl.so + 0x12a7f)
#6  libxlDomainShutdownThread (libvirt_driver_libxl.so + 0x147d4)
```

## Why the effects look like this

After the failed detach, `vm->def->hostdevs[0]` points at freed memory. The first 8 bytes of a freed glibc
chunk hold the allocator's free-list pointer, which overlaps `virDomainHostdevDef.parentnet`, so the XML
formatter and the cleanup path treat the stale entry as a hostdev owned by a network interface: it vanishes
from `dumpxml`, it is never re-attached to the host on shutdown (hence "in use by driver xenlight"), and
`virDomainHostdevDefFree()` reads the rest of the stale struct. Once the chunk has been reused, those
fields are garbage and `virDomainHostdevDefClear()` crashes, which is what the two core dumps show.

The crash is not deterministic in the live daemon; the "in use" failure was (every stock cycle after
the first). `LD_PRELOAD` of libasan into the stock `virtxend` did not flag it either, because the reads are
in uninstrumented `libvirt.so` and the `parentnet` check skips the second `g_free()` (`live/extra/`).
The deterministic sanitizer proof is the unit harness below.

## Unit harness (ASan/UBSan/LSan)

`unit/test_libxl_detach_uaf.c` links the real `libxl_driver.c` from libvirt 10.5.0 built with
`-fsanitize=address,undefined` and fakes the libxl calls to fail. Stock: all 5 failure cases report
`heap-use-after-free` (`unit/log_01_stock_*`). Patched: all 8 cases, including the 3 successful-detach
paths, run clean with leak detection on (`unit/log_01_fix_*`).

## Regression (patched RPM installed, `live/09-patched-regression.txt`)

PCI qube start/NIC visible/shutdown, `sys-net` start with 3 NICs up and shutdown, a fresh PVH qube
create/start/`qvm-run`/shutdown: all ok, `virtxend` never restarted.

## Not covered

- A successful live PCI detach could not be shown live: in this lab `libxl_device_pci_remove()` fails
  for every HVM qube with a stubdomain, stock and patched alike. The success paths are covered by the unit
  harness only.
- USB controller and USB device detach are unit-tested only. Qubes does not use libvirt for USB.
- The `refuse` step in `live-detach.sh` (guest disables ACPI GPE 0x01) turned out not to matter: libxl
  fails within the same second either way.
- The two SIGSEGV core dumps come from an earlier test session on the same lab boot (detach of
  `00:05.0` from `sys-net`, then `sys-net` shutdown). Their commands were not recorded; the matching
  `libxenlight failed to detach` lines precede each crash in the journal.
- Nested lab with KSM on at L0; not run on bare metal.

## Files

- `live/01..12`: every run in order (stock, swap to patched, patched, regression, revert, cleanup),
  `live/extra/`: stock runs with `MALLOC_PERTURB_` and with libasan preloaded (no crash, see above).
- `scripts/`: the exact scripts that produced the logs; `build/`: RPM hashes and `%check` summary.
- `patch/01-libvirt-master-libxl-detach-uaf.patch` (libvirt master), `patch/0020-...backport.patch`
  (as built into the tested 10.5.0-3 RPM).
- Restore: the shipped RPM was reinstalled and `rpm -V libvirt-daemon-driver-libxl` is clean
  (`live/10`, `live/11`).
