Block detach and reattach fail on your branch. The `device-list-attached:block` cache misses the new attachment, so detach reports none. The map keeps the old frontend, so reattach reports an existing attachment. Listing dom0's PCI attachments raises AttributeError: the pvh check reads `virt_mode`, which dom0 lacks. Xen lacks reliable cache invalidation: libvirt's libxl driver emits neither device-added nor device-removed events.

Dropping the block attachment caches and blockStats probe restores the original handlers and `find_unused_frontend`. This also drops the PCI lifetime caches, their attach/detach handlers and the pvh check. Each `PCIDevice` stores only its node XML string and reads it once per listing instead of twice. The `device-list:block` handler shares one `get_device_attachments()` map per listing. The map lasts one listing, so it needs no invalidation. Domain XML isn't cached.

On main, each device scans running qubes for its frontend. Listing six devices with 13 running qubes took 63 XMLDesc calls at about 0.15 ms each. One pass cuts the listing to 13 XML reads and qubesd load from 312 to 26.

Individual lookups still read every running qube's XML.

[collapsed: Testing and verification]

[collapsed: Integration test, your head]

[collapsed: Integration test, this PR]

[collapsed: Unit tests, your head and this PR]

[collapsed: Timing, main and the same commits on main]

Related to QubesOS/qubes-core-admin#855.

Written with AI assistance: Claude Fable 5.1 wrote the six commits, ran the measurements and wrote this text; Claude Opus 5.5 put the commits on this branch, adapted the tests and two commit messages, ran the tests here and edited this text; GPT 6.3 Astra reviewed the plan, the patch, both trees and this text; nothing was checked by hand.
