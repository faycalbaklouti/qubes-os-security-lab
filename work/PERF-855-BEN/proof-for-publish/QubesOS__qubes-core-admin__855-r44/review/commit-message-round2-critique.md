# Review of the credit paragraph of "Cache PCI devices" (18 Dec 2026)

Cut-only and reader review by GPT 6.3 Astra (openai/gpt-6.3-astra), council round 2 of the reply to the pull request,
which reviewed the three texts changed when "Cache PCI devices" became our commit. Result: clean.

## The message as reviewed

```
Cache PCI devices

Skip PVH when listing attached PCI devices, as they can't possibly be
there.

Based on Ben Grande's commit 47888e0f under the same name in
QubesOS/qubes-core-admin#855, rebased onto main. The rebase resolved
conflicts with two later changes to main: the listDevices("pci") loop
and the UnknownDevice branch.
```

## Cut critic

REPLACE "conflicts with two later changes to main:" WITH "conflicts with later changes to" because the previous sentence names main and the list identifies both changes.

## Reader

1. This brings Ben Grande’s PCI device caching change from #855 onto current main. It also skips PVH qubes when looking for attached PCI devices.

2. The lookup checks PVH qubes unnecessarily. Who notices the cost and how much it costs are not stated.

3. It caches PCI devices and skips PVH qubes during the lookup. What gets cached and for how long are not stated.

4. PVH qubes cannot have attached PCI devices, so checking them is unnecessary. The rationale for caching is not stated.

5. I’d check what invalidates the cache, whether attachment changes are reflected immediately, and whether the conflict resolution preserves the current `UnknownDevice` handling. I’d also want a before-and-after timing comparison.

6. “The rebase resolved conflicts with later changes to the listDevices("pci") loop and the UnknownDevice branch.”

7. Yes. I’d want to see the performance gain and evidence that device listings stay accurate. There’s no “Testing and verification” section in this commit message.
