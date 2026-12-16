When listing block devices, qubesd reads each running qube's libvirt XML once per device.  Listing dom0's 23 PCI devices reads each node's XML twice.

This draft is the proposal ben-grande requested in #855, not a replacement. As requested, my six commits follow his four, rebased on main with authorship preserved. They drop #855's lifetime block and PCI caches, their attach and detach handlers, the blockStats probe and the virt_mode check that raised AttributeError on dom0.  Each block listing shares one attachment map across all devices, scanning running qubes once. Empty listings read no XML. Each `PCIDevice` keeps its node XML string, so a listing reads each node once. Nothing persists between listings. Outside a listing, `BlockDevice` reads libvirt on every attachment lookup. The domain-load and qdb-change handlers reuse the listed attachments.

As Ben requested, domain XML isn't cached. Libvirt's libxl driver emits no device-added or device-removed events to invalidate it. At about 0.15 ms per XMLDesc, a fresh pass per listing is cheap.  Ben, does keeping node XML per `PCIDevice` fit your request?

[collapsed: Testing and verification]

[collapsed: In-process, main vs branch]

[collapsed: Shipped package, stock/patched/stock]

[collapsed: Tests]

Related to QubesOS/qubes-core-admin#855

Written with AI assistance: Claude Fable 5.1 wrote the code, the tests and this text and ran the measurements, GPT 6.3 Astra reviewed the plan, the patch and the final tree, and nothing was checked by hand.
