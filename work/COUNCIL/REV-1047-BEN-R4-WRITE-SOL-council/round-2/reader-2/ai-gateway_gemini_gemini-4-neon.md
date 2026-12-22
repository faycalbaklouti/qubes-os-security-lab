1. This is a benchmark and profiling report comparing `qubes-core-admin` `main` against PR #1047 (and two combined stacks adding #1046, #1049, #1050, #1051, and `qubes-core-admin-client#541`) on nested Qubes OS 4.4.1 Rdevel. It measures warm `qvm-block ls` and `qvm-pci ls` latency across 8 to 30 running qubes, `qvm-ls` responsiveness during concurrent block attach/detach, `qubesd` restart time, and libvirt/`qubesd` event-loop delays, showing `XMLDesc` calls during block operations dropping from ~1,500 to 33-64 and warm `qvm-block ls` dropping from 2,938 ms to 369 ms. It also investigates why an earlier December 19 run was slower (attributing it to CPU load from SeaBIOS-only HVM qubes rather than `virt_mode` checks) and clarifies that these block-device timings do not prove `qvm-usb attach` or `QubesOS/qubes-issues#9902` are fixed.

2. What goes wrong today is only described in terms of measured timings in this specific setup: on `main` (with 38 defined qubes, 8-30 running, 50 USB storage block devices on `sys-usb`, and 23 PCI devices), warm `qvm-block ls` takes 2,213-2,938 ms median (up to 5,539 ms), warm `qvm-pci ls` takes 966-1,003 ms, `qubesd` restart takes 1,346 ms, and block attach/detach triggers 1,504-1,514 `XMLDesc` calls inside `admin.vm.device.block.Available`, stalling the `qubesd` event loop for 749-878 ms and slowing concurrent `qvm-ls` calls from 156.5 ms idle to 847-918 ms median (up to 2,686.8 ms). For whom this happens in practice is not stated: the text does not describe typical user setups (most users do not have 50 block devices on `sys-usb`) or any concrete user-facing bug that these timings resolve, and it explicitly states these runs do not establish a fix for the USB or GUI freeze in `QubesOS/qubes-issues#9902`.

3. Not stated. The document never explains what code PR #1047 (or #1046, #1049, #1050, #1051, or `qubes-core-admin-client#541`) actually changes. You can only infer from the profile table and output-equality note that #1047 dramatically reduces `XMLDesc` calls during block operations and speeds up `qubesd` restart while keeping listing output identical.

4. Not stated. Because the implementation of #1047 is not described, no design rationale or alternative comparison is given (only the benchmark setup choices are explained).

5. Before merging #1047, I would check or ask:
- What #1047 actually changes in `qubes-core-admin`, and if it caches libvirt XML or device state, how cache invalidation handles hotplug/unplug, failed attach/detach, domain reboot/pause/shutdown, and out-of-band libvirt state changes.
- Where the cold ("first listing after restart") results are: the text states it ran 20 first listings after restart and 40 later listings, yet only tabulates warm listings, which hides cold-path cost.
- How much speedup remains with a realistic block-device count (for example, 2-5 devices rather than 50 on `sys-usb`, since 50 devices across 30 VMs matches the ~1,500 `XMLDesc` calls on `main` and heavily magnifies an O(devices x VMs) path).
- Why the two warm-listing numbers reported for #1047 at 30 running qubes differ (369 ms vs 400 ms for `qvm-block ls`, and 761 ms vs 779 ms for `qvm-pci ls`), and what caused the 416.5 ms attach and 561.7 ms detach spikes on #1047 when the profiled max event-loop delay was 71-94 ms.
- Why `sys-usb` is described as having "50 USB storage block devices" while "`qvm-usb ls` listed no devices", and whether any functional/regression tests beyond byte-for-byte listing comparison were run (given "No manual testing was done" and an off-by-one bug already noted in the benchmark counting code).
- Whether #1047 is completely independent of #1046, #1049, #1050, #1051, and `qubes-core-admin-client#541` (which are bundled into arms C and D without explaining what they do, with arm D showing slight regressions on several concurrent `qvm-ls` medians).
- Whether #1047 targets `main` (R4.4) only or also R4.3, since all runs were on nested Qubes 4.4.1 Rdevel.

6. Sentences I skimmed or would have skipped:
- "The raw inventory counters for block and PCI listings are one low: the commands omitted headers when redirected, but the counting code skipped the first line."
- "Both stacks merged without conflicts."
- "See the [source commits](raw/rpms-SOURCE_COMMITS.txt), [server merge log](raw/git-log-r4armc.txt), [client merge log](raw/git-log-r4c541.txt) and [RPM checksums](raw/rpms-SHA256SUMS.txt)."
- "One paused PVH disposable did not count as running."
- "The raw files include [the samples and outputs](raw/pvh/), the [runner](raw/run_pvh.sh) and the [listing script](raw/bench_pvh_listings.py)."
- "The [December 19 run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6154335b472051d98e6456cece1a7d00d4d7d358/proofs/QubesOS__qubes-core-admin__1047-first-listing/README.md) had 24 HVM qubes (22 with no OS, plus `sys-net` and `sys-usb`), five PVH qubes and dom0."
- "Its warm block listing on `main` took 7.7 s."
- "A separate [three-way check](raw/hvm_mech/) held the count at 30 on the same December 21 boot."
- "The firmware-only qubes each used 14-15% of one vCPU over a 10 s sample."
- "The comparison points to that extra CPU load, not `virt_mode` validation, as the main reason for the December 19 slowdown."
- "See the [same-boot script](raw/check_hvm_mechanism.sh)."
- "On December 19 a background thread looped `qvm-ls --raw-list` while the main thread attached and detached a block device, with 5 s pauses between operations."
- "The probe log pooled all calls and had no per-probe timestamps."
- "Aligning probe durations with the operation schedule puts both peaks in the third detach: 3,335 ms on `main` and 3,209 ms on #1047."
- "They line up with the synchronous `detachDevice` call, but that run did not profile libvirt directly."
- "Every arm's sample counts, ranges and block operation times are in the [summary](raw/concurrent-summary.json) and [raw samples](raw/concurrent/)."
- "In the same benchmark set, warm block listings took 2,951, 400, 376 and 390 ms across A through D."
- "PCI listings took 987, 779, 767 and 770 ms."
- "See the [restart samples](raw/hvm_mech/restart_armABC.json)."
- "The replay scripts and logs use anonymized qube names and paths."

7. There is no "Testing and verification" collapsed section in this text; the entire page is already a benchmark report, and the only collapsed section is "Models used". I would not open "Models used" because which models generated or checked the benchmarks does not help me evaluate whether the patch in #1047 is correct or safe to merge.
