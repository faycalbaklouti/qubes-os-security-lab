# Facts for the draft PR body (QubesOS/qubes-core-admin, branch on top of ben-grande's #855 commits)

## What breaks / what is slow (user-visible)
- Listing block devices (qvm-block ls, the device widget) makes one libvirt domain XML read per exposed device per
  running qube: qubesd serializes every exposed device and BlockDevice.attachment walks the running qubes for each.
  With six devices and 13 running qubes that is 63 XMLDesc calls per admin.vm.device.block.Available call, 20-35 ms;
  listing dom0's 23 PCI devices reads every node device XML twice (46 lookups + 46 reads, 46-49 ms).
- Measured on a bare-metal Qubes OS 4.3 host (libvirt 10.5.0, Xen 4.19.6, KSM off), 13 running qubes.

## What the change does
- ben-grande's four commits of #855 come first, rebased on main (two conflicts resolved, authorship kept), as he asked
  that modifications reusing his commits be separate commits.
- Then six commits: (1) ext/block: drop the attachment caches and blockStats probe (restores main's handlers);
  (2) ext/pci: drop the lifetime device caches (_all_devices, _attached, _all_attached, their attach/detach handlers,
  the pvh check that raised AttributeError on dom0); keeps the node-XML memo per PCIDevice object holding only the XML
  string; (3) tests: fixture; (4) ext/block: look attachments up once per device listing: the device-list:block
  handler builds the attachment map once with get_device_attachments() and gives it to every listed device; a device
  built elsewhere reads libvirt on every access through the same pass; each listing takes one snapshot, nothing is kept
  between listings, nothing to invalidate; the domain-load and qdb-change callers take the frontend from the listed
  devices instead of a second pass; a listing of a qube without devices reads no XML; (5) tests: unit; (6) tests:
  integration assertions.
- Why this design: ben does not want the libvirt XMLDesc cached; libvirt's libxl driver emits no device-added/removed
  events to invalidate a cache; one XMLDesc costs 0.15 ms, so one pass per listing is cheap and always fresh.
- Diff against main: qubes/ext/block.py +40 -30, qubes/ext/pci.py +15 -18, tests +126 -5. Draft PR, for ben to look at;
  it is the proposal asked for in #855, not a replacement of it.

## Testing and verification (for the bold spoiler)
- In-process on the live libvirt of the bare-metal host, main vs this branch, two interleaved passes: block Available
  of the six-device backend 35.3/20.1 ms (63 XML reads) -> 5.9/5.4 ms (13 reads); dom0's three devices 13.7/17.4 ms
  (38 reads) -> 4.6/7.5 ms (13 reads); pci Available of dom0 46.3/49.2 ms (93 libvirt calls) -> 22.1/23.2 ms (47);
  qubesd load 312 XML reads -> 26. Attached listings unchanged (0.2-1 ms per qube, one read).
- Shipped package: the four code commits backported onto qubes-core-dom0 4.3.53, built with the repository's spec,
  installed with rpm, stock/patched/stock interleaved, 3 warm-up + 10 timed runs: qvm-block ls 402/406 ms -> 237 ms;
  qvm-block attach 182 -> 147 ms, detach 171 -> 135 ms; qubesd restart 1112/1089 -> 912 ms. A second run on a busier
  host: qvm-block ls 659/633 -> 370 ms. Outputs of qvm-block ls, qvm-pci ls, qvm-usb ls and of the Attached and
  Available API answers identical between arms. Attach, refused second attach, detach, an attachment made with virsh
  attach-disk outside qubesd, backend shutdown and restart behave as on stock; qubesd journal unchanged.
- Unit tests in the CI container: 82 pass (main's 80 plus 2 new); whole suite: the same 103 failures and 36 errors as
  main (storage_reflink, storage_file, devices entry points in the container). pylint 10/10, black clean, mypy has the
  same one pre-existing error as main.
- Integration test qubes.tests.integ.devices_block TC_10_Attach test_000_attach_reattach with the new assertions, qubesd
  stopped, fedora-44-xfce template, on the installed patched package: OK (23 s); stock: OK.
- Not covered: no PCI device attached to a qube on this host; the stock 4.3.53 package lacks main's libvirt state cache
  and #852's PCI enumeration, so the shipped-package numbers are not main's.
- Proof page: PROOF_URL (method, raw JSON and logs, the patches).

## Decisive lines (for the trace folds)
- Before (main, in-process): `block available: dom0=13.73ms/38xml/46lv, e2e-p855-back=35.32ms/63xml/78lv` (logs/inproc-main-pass1.log)
- After (prototype, in-process): `block available: dom0=4.64ms/13xml/16lv, e2e-p855-back=5.9ms/13xml/16lv` (logs/inproc-4933032b-pass1.log)
- Shipped: `qvm-block ls       401.6 ms median` (stock-a), `qvm-block ls       236.8 ms median` (patched), `qvm-block ls       405.8 ms median` (stock-b) (logs/session-*.log)
- Integration: `qubes.tests.integ.devices_block/TC_10_Attach_fedora-44-xfce/test_000_attach_reattach ... ok` / `Ran 1 test in 23.136s` / `OK` (logs/integ-patched-final.log)
- Unit: `82 passed, 2 subtests passed` (devices_block.py + devices_pci.py on the branch)

## Trailer
- Related to #855 (do not use Fixes).
- Written with AI assistance: Claude Fable 5.1 wrote the code, the tests and this text and ran the measurements; GPT 6.3
  Astra reviewed the plan, the patch and the final tree; nothing was checked by hand.
