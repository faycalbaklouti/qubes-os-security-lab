1. This is a proposed revision of #855 to reduce repeated libvirt XML reads when listing block and PCI devices. It shares attachment information within a listing without keeping a cache that could go stale between listings.

2. Users listing devices pay for redundant libvirt calls. For block devices, qubesd reads every running qube's XML once per device. For PCI devices, it reads each node's XML twice. The effect on elapsed time isn't stated.

3. Each block listing builds one attachment map, and each `PCIDevice` retains its node XML. Empty block listings skip XML reads. Standalone attachment lookups still query libvirt directly. The proposal removes #855's persistent caches and their supporting machinery.

4. The libxl driver doesn't emit the events needed to invalidate cached domain XML. At roughly 0.15 ms per XML read, scanning running qubes once per listing is cheap enough.

5. I'd check whether a `PCIDevice` can outlive a listing, whether successive listings reflect attachment changes, and whether the domain-load and qdb-change handlers still report the right attachments. I'd also compare elapsed times on the stock and patched packages.

6. I'd have skimmed these sentences:

   > As requested, my six commits follow his four, rebased on main with authorship preserved.

   > They drop #855's lifetime block and PCI caches, their attach and detach handlers, the blockStats probe and the virt_mode check that raised AttributeError on dom0.

   > Written with AI assistance: Claude Fable 5.1 wrote the code, the tests and this text and ran the measurements, GPT 6.3 Astra reviewed the plan, the patch and the final tree, and nothing was checked by hand.

7. Yes. I'd want to see how much faster a complete listing gets and whether the tests cover attachment changes between listings. The cost of one XML read doesn't tell me either.
