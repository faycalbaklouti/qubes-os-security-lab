Block detach and reattach fail on your branch. The `device-list-attached:block` cache misses the new attachment, so detach reports none. The map keeps the old frontend, so reattach reports an existing attachment. Listing dom0's PCI attachments raises `AttributeError` because the PVH check reads dom0's missing `virt_mode`. Xen lacks reliable cache invalidation: the libxl driver in libvirt emits neither device-added nor device-removed events.

Dropping the block attachment caches and the `blockStats` probe restores the original handlers and `find_unused_frontend`. It also drops the PCI lifetime caches, their attach/detach handlers and the PVH check. Each `PCIDevice` stores only its node XML string and reads it once per listing instead of twice. Each block listing builds one `get_device_attachments()` map and discards it afterward, so it needs no invalidation. Domain XML isn't cached.

On main, each device scans running qubes for its frontend. A single pass reads each running qube's XML once per listing.

Individual lookups still read every running qube's XML.

[collapsed: Testing and verification]

[collapsed: Integration test in dom0, qubesd stopped]

[collapsed: Unit tests in the CI container]

[collapsed: Timing on main, before and after the same commits]

Related to QubesOS/qubes-core-admin#855.

Written with AI assistance: Claude Fable 5.1 wrote the six commits, ran the measurements and wrote this text; Claude Opus 5.5 put the commits on this branch, adapted the tests and three commit messages, ran the tests here and edited this text; GPT 6.3 Astra reviewed the plan, the patch and both trees, and reviewed and cut this text; nothing was checked by hand.
