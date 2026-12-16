Your branch refuses both detach and reattach of a block device. The `device-list-attached:block` cache never updates after the initial lookup before attach, so detach reports no attachment. The attachment map keeps the old frontend, so the reattach says it already is.  Listing dom0's attached PCI devices raises AttributeError because the pvh check reads dom0's missing `virt_mode`. Xen lacks reliable cache invalidation: libvirt's libxl driver emits neither device-added nor device-removed events.

 This drops the block attachment caches and blockStats probe, restoring the original block handlers and `find_unused_frontend`. It also drops the PCI lifetime caches, their attach and detach handlers and the pvh check. Each `PCIDevice` still stores only the node XML string, reading it once per listing instead of twice. The `device-list:block` handler calls the existing `get_device_attachments()` once per listing and shares the resulting map across all listed devices. The snapshot lasts only for the listing, so it needs no invalidation. Domain XML isn't cached. 

On main, each device scans running qubes until it finds its frontend. With 13 running qubes, listing six devices took 63 XMLDesc calls at about 0.15 ms each. One pass cuts the listing to 13 XML reads and qubesd load from 312 to 26.

Outside a listing, each device lookup still reads every running qube's XML.

[collapsed: Testing and verification]

[collapsed: Integration test, your head]

[collapsed: Integration test, this PR]

[collapsed: Unit tests, your head and this PR]

[collapsed: Timing, main and the same commits on main]

Related to QubesOS/qubes-core-admin#855.

Written with AI assistance: Claude Fable 5.1 wrote the six commits, ran the measurements and wrote this text; Claude Opus 5.5 put the commits on this branch, adapted the tests and two commit messages, and ran the tests here; GPT 6.3 Astra reviewed the plan, the patch, both trees and this text; nothing was checked by hand.
