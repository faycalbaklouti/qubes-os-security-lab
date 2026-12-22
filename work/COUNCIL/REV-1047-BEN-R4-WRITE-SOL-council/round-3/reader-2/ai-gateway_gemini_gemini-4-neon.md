1. This is a benchmark report measuring `qvm-block ls`, `qvm-pci ls`, `qubesd` restart time, and concurrent `qvm-ls` latency for `qubes-core-admin` PR #1047 (both standalone and stacked with four other server PRs and a client PR) on nested Qubes OS 4.4.1 Rdevel with up to 30 running qubes and 50 USB block devices. It shows that replacing per-device domain XML scans with a per-listing block attachment map and PCI device/attachment caching cuts warm block listings nearly 8x, slashes `XMLDesc` calls during block attach and detach, and reduces `qubesd` event-loop stalls. It also explains away an earlier December 19 slowdown as SeaBIOS CPU load rather than `virt_mode` checks, and caveats that remaining full block scans and synchronous libvirt calls mean the USB/GUI freeze in `qubes-issues#9902` is not proven fixed.

2. Today on `main`, `qubesd` scans domain XML (`XMLDesc`) separately for each block device it lists—about 1,504–1,514 `XMLDesc` calls during a block attach or detach with 50 block devices—which makes warm `qvm-block ls` take 2.2–2.9 s (scaling with running qubes, up to 5.5 s max), warm `qvm-pci ls` take ~1 s, and `admin.vm.device.block.Available` stall the `qubesd` event loop for 749–878 ms during block attach/detach, slowing concurrent `qvm-ls` from ~157 ms idle to 723–958 ms median (up to 2.6–2.7 s). For whom this goes wrong in practice is not stated beyond the synthetic test workload (8–30 running qubes, 38 defined, 50 USB storage block devices on `sys-usb`, 23 PCI devices); `QubesOS/qubes-issues#9902` is mentioned only to say these tests do not establish that its USB or GUI freeze is fixed.

3. For #1047, the text only states that it "builds one attachment map per block listing and caches PCI device and attachment lists." Everything else about the implementation (files changed, data structures, cache lifetime and invalidation rules, locking/race handling) is not stated, and what the other stacked PRs (`#1046`, `#1049`, `#1050`, `#1051`, and `QubesOS/qubes-core-admin-client#541`) do is not stated.

4. Not stated. The text identifies the repeated per-device XML scans on `main`, but does not explain why block attachments use a per-listing map whereas PCI devices and attachments are cached, nor what alternatives or trade-offs were weighed.

5. Before merging #1047, I would check or ask:
- The actual diff and cache-invalidation logic for the PCI device and attachment caches: what invalidates them on domain start/shutdown/kill, PCI attach/detach, persistent assignment or option edits (`strict_reset`, `no-strict-reset`, `permissive`), `qubes-pciback` changes, external libvirt/Xen changes, or errors when a domain vanishes mid-listing? Byte-for-byte identical static listings do not test cache staleness under mutations.
- Whether block attachment mapping and PCI caching belong in one PR or separate commits/PRs, and whether #1047 has any code dependency on `#1046`, `#1049`, `#1050`, or `#1051`.
- Why `qvm-pci ls` only drops from 1,003 ms to 761 ms (~24%) despite caching PCI device and attachment lists, why #1047 still issues 64 `XMLDesc` calls on attach and 33 on detach, and what the omitted `cold` (first-listing) timings look like.
- Why single-shot `qvm-ls` on #1047 still spiked to 416.5 ms on attach and 561.7 ms on detach when the profile reported largest event-loop delays of only 71–94 ms.
- Unit and integration test coverage for cache invalidation, multiple block backends (not just `sys-usb`), partitions/loop devices, paused or stopped domains, and concurrent attach/detach races, since the footer states no manual testing was done and the benchmark only exercises 50 block devices on `sys-usb` in a nested VM.
- Whether the off-by-one header bug admitted in the raw inventory counters affects any other part of the benchmark scripts.

6. Sentences I skimmed or would have skipped:
- "KSM was off on the host and in dom0."
- "The storage was exposed through the block-device interface."
- "The raw inventory counters for block and PCI listings are one low: the commands omitted headers when redirected, but the counting code skipped the first line."
- "Both stacks merged without conflicts."
- "See the source commits, server merge log, client merge log and RPM checksums."
- "`sys-net` and `sys-usb` were HVM qubes at every level."
- "There were 5, 7, 17 or 27 running PVH qubes, plus dom0."
- "One paused PVH disposable did not count as running."
- "The main and #1047 builds alternated twice at each level."
- "For each command and build there were 20 first listings after restart and 40 later listings."
- "The raw files include the samples and outputs, the runner and the listing script."
- "First-listing samples are in the `cold` field of each run's JSON."
- "Neither build checks `virt_mode` for block or PCI listings or block attach/detach."
- "The December 19 run had 24 HVM qubes (22 with no OS, plus `sys-net` and `sys-usb`), five PVH qubes and dom0."
- "Its warm block listing on `main` took 7.7 s."
- "A separate three-way check held the count at 30 on the same December 21 boot."
- "Each cell for listing is the median of ten warm calls."
- "Replacing ten PVH qubes with booted HVM qubes raised the warm block median on `main` by 7.5% and on #1047 by 5.4%."
- "The firmware-only qubes each used 14-15% of one vCPU over a 10 s sample."
- "The comparison points to that extra CPU load, not `virt_mode` validation, as the main reason for the December 19 slowdown."
- "See the same-boot script."
- "On December 19 a background thread looped `qvm-ls --raw-list` while the main thread attached and detached a block device, with 5 s pauses between operations."
- "The probe log pooled all calls and had no per-probe timestamps."
- "Aligning probe durations with the operation schedule puts both peaks in the third detach: 3,335 ms on `main` and 3,209 ms on #1047."
- "They line up with the synchronous `detachDevice` call, but that run did not profile libvirt directly."
- "On December 21 the runner used the 27-PVH setup above."
- "It interleaved two rounds with at most three attach/detach cycles per frontend boot."
- "All six single-shot probes for each arm, operation and variant overlapped."
- "The loop results are the median of the highest overlapping call per operation."
- "Every arm's sample counts, ranges and block operation times are in the summary and raw samples."
- "This timed the restart until the Admin API answered."
- "The interleaved concurrency runs collected their own warm listing baselines, separate from the scaling run."
- "In A through D, warm block listings took 2,951, 400, 376 and 390 ms."
- "PCI listings took 987, 779, 767 and 770 ms."
- "Adding the new client did not show a clear gain for one-shot `qvm-ls`."
- "See the restart samples."
- "The separate profile runs record the Admin API calls, libvirt calls and event-loop delays."
- "Values below are the ranges in the profile breakdown, not the client medians above."
- "From this proof directory, replay the summaries without touching a VM:"
- "The replay scripts and logs use anonymized qube names and paths."
- "The benchmark runners change RPMs and restart `qubesd`."
- "Use a disposable test system if rerunning them."

7. There is no "Testing and verification" section in this text—the whole page is already a benchmark report, and the only collapsed section is `Models used` (which I would not open because which models generated or checked the benchmarks does not help me evaluate the correctness of #1047).
