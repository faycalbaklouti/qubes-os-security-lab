1. This brings Ben Grande’s PCI device caching change from #855 onto current main. It also skips PVH qubes when looking for attached PCI devices.

2. The lookup checks PVH qubes unnecessarily. Who notices the cost and how much it costs are not stated.

3. It caches PCI devices and skips PVH qubes during the lookup. What gets cached and for how long are not stated.

4. PVH qubes cannot have attached PCI devices, so checking them is unnecessary. The rationale for caching is not stated.

5. I’d check what invalidates the cache, whether attachment changes are reflected immediately, and whether the conflict resolution preserves the current `UnknownDevice` handling. I’d also want a before-and-after timing comparison.

6. “The rebase resolved conflicts with later changes to the listDevices("pci") loop and the UnknownDevice branch.”

7. Yes. I’d want to see the performance gain and evidence that device listings stay accurate. There’s no “Testing and verification” section in this commit message.
