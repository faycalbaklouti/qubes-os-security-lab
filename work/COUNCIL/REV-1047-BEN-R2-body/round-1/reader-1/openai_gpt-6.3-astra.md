1. This speeds up block and PCI device listings by reducing repeated calls to libvirt. It builds on Ben's PCI caching work, adds cache invalidation, and changes how block devices look up their attachments.

2. Users running `qvm-block ls` with many devices on one backend get slow listings because qubesd scans running qubes for each device. PCI listings also read the same XML repeatedly.

3. qubesd caches dom0's PCI inventory and node XML for its lifetime, and each running qube's PCI attachments until attach, detach or shutdown. Block devices share one attachment lookup per listing. The PR also adds a read-only `virt_mode` to AdminVM and removes the PVH check.

4. Sharing the block lookup avoids repeated scans without caching domain XML. The PCI inventory cache assumes no PCI hotplug, while invalidating attachments on shutdown accounts for assignments changed while a qube was halted. The text doesn't explain why AdminVM needs `virt_mode` for this change.

5. Can the four failing PCI tests be fixed in the commit that introduces the failures? I'd also check that unassigning a device while it's still attached preserves the correct listing until detach, that failed enumeration doesn't leave stale results, and how much each listing improves.

6. I skimmed these sentences:
   - “Ben asked to omit his two block commits.”
   - “Like `start_time`, it caches the first successful read so qubesd reads the file once per process.”
   - “A failed read returns an empty string and the next read retries.”
   - “Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.”

7. Yes. The performance gain needs to justify the added cache state. I'd want the before-and-after timings and evidence that attachment listings stay correct across detach, shutdown and restart.
