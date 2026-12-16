Listing block devices reads the libvirt XML of every running qube once per listed device: qubesd serializes each exposed device, and `BlockDevice.attachment` walks the running qubes for each one. With six devices on one backend and 13 running qubes that is 63 XMLDesc calls per `admin.vm.device.block.Available` call, 20-35 ms. Listing dom0's 23 PCI devices reads every node device XML twice, 46-49 ms.

This is the proposal ben-grande asked for in #855, as a draft for him to look at, not a replacement. His four commits come first, rebased on main with authorship kept, since he asked that modifications reusing his commits be separate commits. My six commits follow. They drop the lifetime caches that #855 adds to the block and PCI extensions, with their attach and detach handlers, the blockStats probe and the virt_mode check that raised AttributeError on dom0. Two smaller things stay. The `device-list:block` handler builds the attachment map once with `get_device_attachments()` and hands it to every device it yields. A listing walks the running qubes once instead of once per device, and a listing of a qube without devices reads no XML. A `PCIDevice` object keeps the node XML string it read, so a listing reads each node device once. Nothing is kept between listings, so there is nothing to invalidate. A `BlockDevice` built outside a listing still reads libvirt on every access, through the same pass as before. The domain-load and qdb-change handlers take the frontend from the listed devices instead of a second pass.

I did not cache the XMLDesc itself because ben did not want that, and libvirt's libxl driver emits no device-added or device-removed events that could invalidate such a cache. One XMLDesc costs about 0.15 ms, so one pass per listing is cheap and always fresh. Against main the diff is +40 -30 in block.py, +15 -18 in pci.py and +126 -5 in tests. Ben, please check that the per-object XML memo in `PCIDevice` is within what you meant by not caching the XML.

<details><summary><strong>Testing and verification</strong></summary>

I measured in-process on the live libvirt of a bare-metal Qubes OS 4.3 host (libvirt 10.5.0, Xen 4.19.6) with 13 running qubes, main against this branch in two interleaved passes. Block Available of a backend with six devices went from 35.3/20.1 ms and 63 XML reads to 5.9/5.4 ms and 13 reads, dom0's three devices from 13.7/17.4 ms to 4.6/7.5 ms, PCI Available of dom0 from 46.3/49.2 ms and 93 libvirt calls to 22.1/23.2 ms and 47, and qubesd load from 312 XML reads to 26; Attached listings are unchanged. With the four code commits backported onto qubes-core-dom0 4.3.53, built with the spec and installed with rpm, stock/patched/stock interleaved with 3 warm-up and 10 timed runs, qvm-block ls went from 402/406 ms to 237 ms (659/633 to 370 ms on a busier host), attach from 182 to 147 ms, detach from 171 to 135 ms and qubesd restart from 1112/1089 to 912 ms. The outputs of qvm-block ls, qvm-pci ls and qvm-usb ls and the Attached and Available answers are identical between arms; attach, a refused second attach, detach, an attachment made with virsh attach-disk outside qubesd, and backend shutdown and restart behave as on stock, and the qubesd journal is unchanged. In the CI container 82 unit tests pass (main's 80 plus 2 new), the whole suite has the same 103 failures and 36 errors as main, pylint is 10/10, black is clean and mypy has the same one pre-existing error as main; the integration test `qubes.tests.integ.devices_block` `TC_10_Attach` `test_000_attach_reattach` with the new assertions passes on the installed patched package and on stock. Not covered: no PCI device is attached to a qube on this host, and the shipped 4.3.53 package lacks main's libvirt state cache and #852's PCI enumeration, so the shipped-package numbers are not main's. Method, raw JSON, logs and patches: PROOF_URL

</details>

<details><summary>In-process, main vs branch</summary>

```
block available: dom0=13.73ms/38xml/46lv, backend=35.32ms/63xml/78lv   (logs/inproc-main-pass1.log)
block available: dom0=4.64ms/13xml/16lv, backend=5.9ms/13xml/16lv      (logs/inproc-4933032b-pass1.log)
```

</details>

<details><summary>Shipped package, stock/patched/stock</summary>

```
qvm-block ls       401.6 ms median   (stock-a)
qvm-block ls       236.8 ms median   (patched)
qvm-block ls       405.8 ms median   (stock-b)
```

</details>

<details><summary>Tests</summary>

```
qubes.tests.integ.devices_block/TC_10_Attach_fedora-44-xfce/test_000_attach_reattach ... ok
Ran 1 test in 23.136s
OK
82 passed, 2 subtests passed
```

</details>

Related to QubesOS/qubes-core-admin#855

Written with AI assistance: Claude Fable 5.1 wrote the code, the tests and this text and ran the measurements, GPT 6.3 Astra reviewed the plan, the patch and the final tree, and nothing was checked by hand.
