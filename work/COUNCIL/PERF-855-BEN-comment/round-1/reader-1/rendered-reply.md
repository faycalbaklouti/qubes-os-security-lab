The cost is the number of XMLDesc calls. One call takes 0.15 ms here, parsing 0.02 ms. BlockDevice.attachment scans the running qubes for each device serialized, so block.Available makes 63 calls for six devices. On dom0, pci.Available reads each node XML twice. #855 caches the Attached handlers, which read one XML each (0.2-1 ms). That saves under 1 ms per running qube per listing and leaves block.Available at 63 reads. Only the qemu driver emits the TODO's VIR_DOMAIN_EVENT_ID_DEVICE_ADDED/REMOVED events, so Xen's libxl driver can't use them for invalidation. Xenstore is slower (0.75-1 ms per qube) because each key costs a xenstored round trip.

I propose no cache between listings. The device-list:block handler calls get_device_attachments() once per listing and shares the map among devices. A device built elsewhere reads libvirt on every access through the same pass. There's nothing to invalidate. Empty listings read no XML. For PCI I drop the lifetime caches but keep your per-PCIDevice memo of just the XML string. Each listing reads each node once. My six commits follow your four, rebased on main with your authorship intact. I also remove the blockStats probe, the PCI cache attach/detach handlers and the pvh check. In the rebased draft that check raised AttributeError on dom0: AdminVM lacks virt_mode. This would break qvm-pci ls. On qubesd load, your cache cut XML reads from 312 to 13, versus 26 without persistent state. Against main: block.py +40 -30, pci.py +15 -18, tests +126 -5.

| Call, 13 running qubes, median per call | main | prototype |
|---|---|---|
| block.Available, backend with 6 devices | 20-35 ms, 63 XML reads | 5-6 ms, 13 reads |
| block.Available, dom0 with 3 devices | 14-17 ms, 38 reads | 5-8 ms, 13 reads |
| pci.Available, dom0 with 23 devices | 46-49 ms, 93 libvirt calls | 22-23 ms, 47 calls |
| qubesd load | 312 XML reads | 26 reads |
| qvm-block ls, shipped 4.3.53 package | 402-406 ms | 237 ms |

[collapsed: Method]

Branch, full results and scripts: PROOF_URL. Please check device-list:block in block.py. The domain-load and qdb-change callers now get the frontend from the listed devices instead of making a second pass.

Written with AI assistance (measurements, code and this text by Claude Fable 5.1, critiques of the plan, the patch and the final tree by GPT 6.3 Astra, checked by running the tests and the benchmark on a Qubes OS 4.3 host).
