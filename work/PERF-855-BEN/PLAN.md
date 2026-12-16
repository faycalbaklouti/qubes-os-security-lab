# PLAN: implementation proposals for QubesOS/qubes-core-admin#855 ("Cache devices xml")

## Problem

ben-grande's draft #855 (4 commits, conflicts with main) caches per-qube libvirt `XMLDesc()` results and PCI
node-device XML to speed up device listing; he writes "I don't like caching the libvirt XMLDesc at all" and asks for
implementation proposals with benchmarks. Measured on a bare-metal Qubes OS 4.3.2 host (KSM off, libvirt 10.5.0,
Xen 4.19.6, 13 running qubes, 9 exposed block devices, 23 PCI devices; main's `qubes` package run in-process against
the live libvirt, every libvirt call counted; results/main-inproc.json):

| path on main | time | libvirt calls |
|---|---|---|
| one `virDomain.XMLDesc()` + lxml parse | 0.14 ms + 0.02 ms | 1 |
| `admin.vm.device.block.Attached` (one qube) | 0.2-0.45 ms | 1 XMLDesc |
| `admin.vm.device.block.Available` (backend with 6 devices) | 23.8 ms | 63 XMLDesc + 15 (`BlockDevice.attachment` walks every running qube per device) |
| `admin.vm.device.block.Available` (dom0, 3 devices) | 11.3 ms | 38 XMLDesc |
| `admin.vm.device.pci.Available` (dom0, 23 devices) | 40 ms median, 97 max | 46 `nodeDeviceLookupByName` + 46 node `XMLDesc` (2 per device per listing) |
| `admin.vm.device.pci.Attached` (one qube) | 0.2-1 ms | 1 XMLDesc |
| `get_device_attachments(backend)` (every QubesDB change) | 6.8 ms | 13 XMLDesc |
| `qubes.Qubes()` load | 376 ms | 351 XMLDesc (67 ms) |
| xenstore `/libxl/<domid>/device/vbd` records, one qube / all 13 | 0.75 ms / 10 ms | 0 (xenstore: ~35 us per key, 5 keys per disk) |
| `qvm-block ls` wall clock (stock 4.3.53 package) | 431 ms | server side about 108 ms on 4.3.53; the client tool itself about 270 ms |

So one XMLDesc is cheap here; what costs is the number of calls in two loops: `BlockDevice.attachment`
(devices x running qubes XMLDesc inside `serialize()` of every `Available` call) and the two node-device lookups per PCI
device per listing. The per-qube `Attached` handlers (what #855 mostly caches) cost under 1 ms each.

## Options

A. Answer from the state qubesd already keeps (no XML cache).
   - `BlockDeviceExtension.devices_cache[backend][port_id]` already holds the frontend of every exposed block device:
     filled at domain-load from libvirt, refreshed from libvirt on every `domain-qdb-change:/qubes-block-devices`
     (`get_device_attachments`), updated by `device-pre-attach`/`device-pre-detach`, cleared on backend shutdown, set
     to None on frontend shutdown, and already trusted by `on_domain_shutdown` to detach devices. The extension's
     `device_get()` (owner of the cache, used by both `device-list:block` and `device-get:block`) passes that frontend
     into `BlockDevice(..., attachment=...)`; `BlockDevice.attachment` (the XML walk) and `_is_attached_to` go away.
     The cache entry written before `attachDevice`/`detachDevice` is undone when libvirt fails, so a failed attach
     does not leave the device "attached" (the bug class found in usb-proxy#65).
   - PCI: `on_device_list_pci` yields the existing `_cache_get()` object per port instead of a new `PCIDevice`, so the
     lazily loaded vendor, product and interfaces (static hardware data from the node device XML) are read once per
     qubesd lifetime; `_cache_get` is the cache the file already has (cleared on `qubes-close`, with marmarek's hotplug
     FIXME), so no new `_all_devices`, `hostdev_details_xmldesc()` or `_hostdev_details` fields.
   - Leave alone: the one-XMLDesc-per-qube `Attached` handlers (0.2-1 ms), `find_unused_frontend`, `get_device_attachments`
     (the refresh that keeps `devices_cache` honest against libvirt, and the only place that sees `xl`/`virsh` changes).
   - Risk: a device attached outside qubesd shows its frontend only after the next QubesDB change of that backend (today
     `attachment` sees it at once); libvirt/Xen still refuses a second attach of a device in use. Expected: `Available`
     drops from 24 ms to QubesDB-only (about 1-2 ms); `pci.Available` from 40-97 ms to a few ms after the first listing.
   - Tests: unit tests in `qubes/tests/devices_block.py` and `devices_pci.py` (attachment from the cache, undo on
     failure, no XMLDesc in Available), integration test in `qubes/tests/integ/devices_block.py`.

B. Read attachments from the Xen toolstack's own record (`/libxl/<domid>/device/vbd/*`, dom0-private xenstore).
   No libvirt, no cache, sees `xl`/`virsh` attachments. Measured slower than XMLDesc (0.75 ms per qube, 10 ms for all
   13, vs 0.16 ms per qube) because every key is a xenstored round trip. Rejected on the numbers; kept as evidence.

C. #855 as it is: per-qube XML result caches (`_attachments`, `_attachments_with_options`, `_attached`, `_all_devices`)
   invalidated by qubesd's own attach/detach/shutdown. Saves about 5 ms per `qvm-block ls` here (13 x 0.35 ms) plus the
   PCI part; its TODO invalidation source does not exist on Xen: libvirt's libxl driver emits no
   `VIR_DOMAIN_EVENT_ID_DEVICE_ADDED/REMOVED` (checked in libvirt master `src/libxl/*.c`, 0 occurrences; the qemu driver
   has them); the draft also keys `_attachments` by port_id in one handler and by vm in another, and calls `.append()` on
   a dict in `on_device_attach`. ben rejects this direction himself.

## Maintainers' preference

ben: "I don't like caching the libvirt XMLDesc at all" (#855, 16 Dec) and his hint "see the events to invalidate the
cache" names the events that maintain `devices_cache` (domain-shutdown, domain-load, domain-qdb-change, attach, detach);
his usb-proxy design reads attachments from that same kind of cache (fbe494a "Query attachments from cache"; marmarek
reverted it only for the port bug and said #65 is fine to reopen). marmarek on #999: no extra passes, no duplication;
`_cache_get` and its FIXME are his. So A, as separate commits on top of ben's four (he asked not to squash), with the
benchmark method and numbers in the proof folder and the summary in the comment. The comment also says plainly that the
client tool, not qubesd, is most of a `qvm-block ls` here, and that the per-qube Attached caches of #855 buy about 5 ms.

Choice: A.
