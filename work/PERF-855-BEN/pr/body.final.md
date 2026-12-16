When listing block devices, qubesd reads each running qube's libvirt XML once per device. Listing dom0's 23 PCI devices reads each node's XML twice.

This draft is the proposal ben-grande requested in #855, not a replacement. As requested, my six commits follow his four, rebased on main with authorship preserved. They drop #855's lifetime block and PCI caches, their attach and detach handlers, the blockStats probe and the virt_mode check that raised AttributeError on dom0. Each block listing shares one attachment map across all devices, scanning running qubes once. Empty listings read no XML. Each `PCIDevice` keeps its node XML string, so a listing reads each node once. Nothing persists between listings. Outside a listing, `BlockDevice` reads libvirt on every attachment lookup. The domain-load and qdb-change handlers reuse the listed attachments.

As Ben requested, domain XML isn't cached. Libvirt's libxl driver emits no device-added or device-removed events to invalidate it. At about 0.15 ms per XMLDesc, a fresh pass per listing is cheap. Ben, does keeping node XML per `PCIDevice` fit your request?

<details><summary><strong>Testing and verification</strong></summary>

Two interleaved in-process passes compared main and this branch on bare-metal Qubes OS 4.3 with 13 running qubes, live libvirt 10.5.0 and Xen 4.19.6. Block Available of a backend with six devices went from 35.3/20.1 ms and 63 XML reads to 5.9/5.4 ms and 13 reads, dom0's three devices from 13.7/17.4 ms to 4.6/7.5 ms, PCI Available of dom0 from 46.3/49.2 ms and 93 libvirt calls to 22.1/23.2 ms and 47, and qubesd load from 312 XML reads to 26; Attached listings are unchanged. With the four code commits backported onto qubes-core-dom0 4.3.53, built with the spec and installed with rpm, stock/patched/stock interleaved with 3 warm-up and 10 timed runs, qvm-block ls went from 402/406 ms to 237 ms (659/633 to 370 ms on a busier host), attach from 182 to 147 ms, detach from 171 to 135 ms and qubesd restart from 1112/1088 to 912 ms. Stock and patched builds returned identical qvm-block ls, qvm-pci ls, qvm-usb ls, Attached and Available output; attach, a refused second attach, detach, an external virsh attach-disk attachment, and backend shutdown and restart behave as on stock, and the qubesd journal is unchanged. In the CI container 82 unit tests pass (main's 80 plus 2 new), the whole suite has the same 103 failures and 36 errors as main, pylint is 10/10, black is clean and mypy has the same one pre-existing error as main. The attach/reattach integration test with the new assertions passes on both the installed patched package and stock. No PCI device was attached to a qube. Package timings don't represent main: 4.3.53 lacks main's libvirt state cache and #852's PCI enumeration. Method, raw JSON, logs and patches: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6c76567eb4986aff96f151ad984fcc3742c46d50/proofs/QubesOS__qubes-core-admin__855-benchmarks/README.md.

</details>

<details><summary>In-process, main vs branch</summary>

```
block available: dom0=13.73ms/38xml/46lv, backend=35.32ms/63xml/78lv  (logs/inproc-main-pass1.log)
block available: dom0=4.64ms/13xml/16lv, backend=5.9ms/13xml/16lv   (logs/inproc-4933032b-pass1.log)
```

</details>

<details><summary>Shipped package, stock/patched/stock</summary>

```
qvm-block ls    401.6 ms median  (stock-a)
qvm-block ls    236.8 ms median  (patched)
qvm-block ls    405.8 ms median  (stock-b)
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
