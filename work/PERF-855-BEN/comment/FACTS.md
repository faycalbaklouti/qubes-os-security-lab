# Facts for the reply to ben-grande on QubesOS/qubes-core-admin#855 (comment 7781453270, 16 Dec 2026)

## What ben asked
- Proposals for the implementation side, since he does not like caching the libvirt XMLDesc at all; see his TODOs and
  commit messages; keep his commits separate, don't squash with them; benchmarks and the method used.

## Where the time goes (measured; all numbers in the proof page, PROOF_URL)
- Host: a bare-metal Qubes OS 4.3 machine (qubes-core-dom0 4.3.53, libvirt 10.5.0, Xen 4.19.6, KSM off), 13 running
  qubes of 23, 9 exposed block devices (6 from one backend qube, 3 from dom0), 4 of them attached, 23 PCI devices.
- One virDomain.XMLDesc() takes 0.14-0.15 ms (XML 2.3-2.8 kB), parsing it 0.02 ms. What costs is the number of calls.
- admin.vm.device.block.Available of the backend with 6 devices: 63 XMLDesc calls per call on main (BlockDevice.attachment
  reads the XML of running qube after running qube for every device it serializes), 20-35 ms per call in-process.
  dom0's 3 devices: 38 calls, 14-17 ms.
- admin.vm.device.pci.Available of dom0 (23 devices): 46 nodeDeviceLookupByName + 46 node XMLDesc per listing (two per
  device: device_id and interfaces each read it), 46-49 ms median, up to 97 ms.
- The per-qube Attached handlers (block and pci) read one XML each: 0.2-1 ms per qube. These are what #855 caches; the
  cache would save under 1 ms per running qube per listing.
- libvirt's libxl driver emits no VIR_DOMAIN_EVENT_ID_DEVICE_ADDED/REMOVED (0 occurrences in libvirt master src/libxl/,
  the qemu driver has them), so the invalidation source named in the TODO does not exist on Xen.
- Reading the attachments from xenstore instead (/libxl/<domid>/device/vbd records, dom0-private) is slower: 0.75-1 ms
  per qube, 10 ms for all 13, against 2 ms for 13 XMLDesc calls, because every key is one xenstored round trip.
- qubesd load: 312 XMLDesc calls on main here (one pass over the running qubes for every qube loaded, 24 qubes x 13).
- The qvm-block/qvm-device tool itself is most of a listing on the stock package: `qvm-usb ls` takes 253-264 ms with 0.5 ms
  of Admin API time; python3 + `import qubesadmin.tools.qvm_device` take 67 ms.

## The draft (#855 rebased on main), measured in-process against the same libvirt
- block Available unchanged (63 and 38 XMLDesc calls): the draft's caches don't cover BlockDevice.attachment.
- Listing dom0's attached PCI devices raised AttributeError: 'AdminVM' object has no attribute 'virt_mode' (the pvh
  check runs on dom0), so `qvm-pci ls` would fail; on_device_attach calls .append() on a dict; _attachments is keyed by
  port id in one handler and by qube in another.
- Its get_device_attachments cache cut the load reads from 312 to 13.

## Proposal, prototyped on top of ben's four commits (rebased on main, authorship kept), six commits of ours
1. ext/block: drop the attachment caches and blockStats probe (restores main's handlers and find_unused_frontend).
2. ext/pci: drop the lifetime device caches (_all_devices, _attached, _all_attached, the attach/detach handlers, the pvh
   check); keep ben's node-XML memo per PCIDevice object, holding only the XML string, so a listing reads each node XML
   once instead of twice.
3. tests: fixture (offline_mode False, get_qdb port id).
4. ext/block: look attachments up once per device listing: the device-list:block handler builds the attachment map once
   with get_device_attachments() (the one XML parser that stays; _is_attached_to deleted) and gives it to every device it
   lists; a device built elsewhere reads libvirt on every access through the same pass; no state outlives a request,
   nothing to invalidate; the domain-load and qdb-change callers take the frontend from the listed devices instead of a
   second pass; a listing of a qube without devices reads no XML.
5. tests: unit tests (one XML read per running domain per listing, frontends reported, same port id on two backends, a
   single lookup stays live, empty listing reads nothing, PCI second listing with changed node data reports the new
   identity with one lookup per listing).
6. tests: integration assertions in the existing attach/detach/reattach subtests (the backend's listing names the
   frontend after attach and omits it after detach).
- Branch diff against main: qubes/ext/block.py +40 -30, qubes/ext/pci.py +15 -18, tests +126 -5.

## Results, prototype vs main (in-process, same host, interleaved passes, median ms per call; XML reads per call)
- Quiet host, 13 running qubes (passes 1-2): block Available, backend with 6 devices: 35.3/20.1 ms, 63 reads -> 5.9/5.4 ms,
  13 reads; dom0 with 3 devices: 13.7/17.4 ms, 38 reads -> 4.6/7.5 ms, 13 reads; pci Available, dom0, 23 devices:
  46.3/49.2 ms, 93 libvirt calls -> 22.1/23.2 ms, 47 calls; qubesd load: 312 XML reads -> 26.
- Busier host, 14 running qubes (passes 3-4, final tree): block Available 6 devices: 52.5/33.7 ms, 66 reads ->
  10.2/6.3 ms, 14 reads; dom0: 19.9/24.6 -> 12.4/8.5 ms; pci Available: 89.1/67.5 -> 41.5/45.0 ms; load 336 -> 28 reads.
- block/pci Attached per qube: unchanged, 0.2-1 ms, 1 read each.

## Results, shipped package (4.3.53 stock vs 4.3.53 + the backported commits, same host, interleaved stock/patched/stock,
## 3 warm-up + 10 timed runs, median ms, min-max)
- Run 1 (quiet host, 13 running): qvm-block ls 402 (367-428) and 406 (382-436) stock -> 237 (217-270) patched;
  qvm-pci ls 343 and 366 -> 321; qvm-usb ls 253 and 264 -> 260 (nothing changes on that path); qvm-block attach
  182 -> 147; detach 171 -> 135; qubesd restart until the Admin API answers 1112 and 1089 -> 912.
- Run 2 (busier host, 14 running, final tree's build): qvm-block ls 659 (515-736) and 633 (569-725) -> 370 (277-498);
  qvm-pci ls 448 and 396 -> 424; attach 282 and 284 -> 214; detach 233 and 279 -> 218; restart 1477 and 1383 -> 1128;
  block.Available sum over qubes 135 and 123 -> 55 ms.
- The 4.3.53 package lacks main's libvirt state cache and #852's PCI enumeration, so these are not main's numbers;
  the in-process ones are.
- Outputs of qvm-block ls, qvm-pci ls, qvm-usb ls, the Attached and Available API answers: identical between the arms
  (one serialized line differs only in property order, which DeviceInfo.serialize takes from a set).
- Functional checks on the patched package: attach, second attach refused, detach, the frontend sees /dev/xvdi come and
  go; an attachment made through libvirt outside qubesd (virsh attach-disk) is listed with its frontend; backend shutdown
  removes its devices from the listings and the frontend's Attached list; qubesd journal clean.
- Unit tests: 82 pass in the repository's test container (main's 80 plus the new ones); whole suite: the same 103
  failures and 36 errors as main in that container (LVM/reflink environment), nothing new.
- Integration test TC_10_Attach test_000_attach_reattach (fedora template), qubesd stopped, on the installed patched
  package with the new assertions in its attach/detach/reattach subtests: OK in 23 s; stock: OK in 24 s.

## Method (for the fold)
- bench.py in the proof folder: runs each command or Admin API call 3 times untimed, then 10 timed, reports median and
  min-max; the in-process part runs the qubesd device handlers in a Python process on a read-only copy of qubes.xml
  against the live libvirt, wrapping the libvirt bindings to count every call; three code trees (main, #855 rebased,
  prototype) on PYTHONPATH, interleaved twice; shipped-package arms install the backported package with rpm, restart
  qubesd, run the same script, and restore the stock package; setup.sh creates the qubes and loop devices.

## Disclosure
- Written with AI assistance (measurements, code and this text by Claude Fable 5.1; plan, patch and shape critiques by
  GPT 6.3 Astra; checked by running the tests and the benchmark on a Qubes OS 4.3 host).
