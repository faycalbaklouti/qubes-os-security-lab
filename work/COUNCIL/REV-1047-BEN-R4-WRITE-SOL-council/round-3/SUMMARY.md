# Council REV-1047-BEN-R4-WRITE-SOL-council, round 3 (prose, QubesOS/qubes-core-admin), author openai/gpt-6.2-sol

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.final.md: ai-gateway/gemini/gemini-4-neon | 2 cuts applied, 0 not found | - | - | 112 s |
| reader reply.final.md: ai-gateway/gemini/gemini-4-neon | ok | 1 | not stated: 3 | 126 s |
| cut README.md: ai-gateway/gemini/gemini-4-neon | 2 cuts applied, 0 not found | - | - | 246 s |
| reader README.md: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 118 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Don't run another round: this was round 3, so hold the item for the orchestrator with the reader's gaps.

## reply.final.md

Cut text: `/srv/lanes/council/REV-1047-BEN-R4-WRITE-SOL-council/round-3/cut-reply.final.md` (2 cuts applied, 0 not found in the text).

### Cuts

- DELETE "On `main`, the block listing scans domain XML for each device."
- DELETE "This branch builds one attachment map per listing and caches PCI device and attachment lists."

### Reader

1. This is a follow-up benchmark and profiling comment on PR #1047 that explains an earlier 3.2 s `qvm-ls` slowdown (attributing it to a concurrent call during `detachDevice` and CPU contention from 22 qubes stuck at SeaBIOS) and reports a clean rerun at 30 running qubes. It compares `main` against #1047 on warm block/PCI listings, idle and concurrent `qvm-ls` during block attach/detach, `qubesd` event-loop stalls, and `qubesd` restart times when stacked with #1046, #1049, #1050, and #1051. It closes by noting that `qvm-usb attach` and GUI responsiveness were not tested and asking whether to keep or drop `Fixes QubesOS/qubes-issues#9902` because synchronous libvirt calls can still block the event loop.

2. On `main` at 30 running qubes, warm `qvm-block ls` takes 2,938 ms, warm `qvm-pci ls` takes 1,003 ms, `qubesd` restart takes 1,346 ms, and concurrent `qvm-ls` calls during block attach or detach slow from 157 ms (idle) to 847 ms and 918 ms, with `qubesd` event-loop stalls up to about 800 ms and 1,514 `XMLDesc` calls during attach. Beyond that 30-qube benchmark setup, who is affected in practice and what user-visible failure `QubesOS/qubes-issues#9902` describes are not stated.

3. Not stated. The text only reports measured effects of #1047—warm `qvm-block ls` down from 2,938 ms to 369 ms, warm `qvm-pci ls` from 1,003 ms to 761 ms, concurrent `qvm-ls` during attach/detach down to 213–235 ms, `qubesd` restart down from 1,346 ms to 778 ms, max event-loop stall during attach down from ~800 ms to 75 ms, and `XMLDesc` calls down from 1,514 to 64—and notes what stays unchanged (the block availability scan and synchronous libvirt `attachDevice`/`detachDevice` calls), without describing what code #1047 (or #1046, #1049, #1050, #1051) actually changes.

4. Not stated.

5. Before merging #1047, I would check or ask:
   - Fix the broken placeholder link `[Benchmark scripts, samples and profiles](PROOF_URL)` so the raw samples, scripts, and `qubesd` profiles can actually be inspected.
   - Review the actual code diff behind the drop from 1,514 to 64 `XMLDesc` calls and the "warm" listing numbers: if #1047 caches libvirt XML or device state, check invalidation across attach/detach, VM lifecycle events, and external libvirt changes, as well as cold (first-call) latency rather than warm medians alone.
   - Check the distribution behind the six-sample medians (min/max/spread, not just medians on a nested VM), how long `attachDevice` and `detachDevice` themselves took in each run (so the 100 ms offset actually measures overlap consistently), and whether the slight idle `qvm-ls` regression (157 ms to 163 ms) is just noise.
   - Verify the claim that neither build checks `virt_mode` on those paths, and check whether the 10-booted-HVM comparison was also run on #1047 (only `main` and a relative 7.5% increase are reported, with no baseline value).
   - Read `QubesOS/qubes-issues#9902` before answering the final question: if #9902 is about GUI freezes or `qvm-usb attach` / libvirt blocking the `qubesd` loop, I would ask to drop `Fixes` rather than auto-closing an issue whose synchronous libvirt bottleneck and USB/GUI paths remain untested or unresolved.
   - Confirm that #1047 stands cleanly on `main` without depending on #1046, #1049, #1050, or #1051.

6. - "The 30 included 27 PVH qubes, `sys-net` and `sys-usb` as HVMs, and dom0." (Setup inventory without context on a first pass.)
   - "A background thread looped `qvm-ls --raw-list` across attach, detach and the pauses between them." (Mechanics of an older harness run that is not shown here.)
   - "In the same-boot comparison, ten qubes waiting at SeaBIOS each used 14-15% of one vCPU." (Supporting detail for debugging an earlier flawed benchmark rather than evaluating the current results.)
   - "With ten booted HVM qubes in place of ten PVH qubes, the warm block listing median on `main` was only 7.5% higher." (Missing baseline ms and no #1047 comparison, so easy to skim past.)
   - "All six calls per build and operation overlapped." (Terse harness note; mildly ambiguous as to what overlapped with what.)
   - "#1047 accounts for most of the listing and concurrent-call gains." (High-level summary without numbers immediately after a concrete restart-time comparison.)
   - "Adding client `main` and QubesOS/qubes-core-admin-client#541 made no clear difference to one-shot `qvm-ls`." (Negative result for a separate repository's PR.)
   - "Written with AI assistance (benchmarks and qubesd profiling by Gemini 4 Neon, reply and proof page by GPT 6.2 Sol, reviewed by Gemini 4 Neon)." (Standard footer disclosure.)

7. There is no "Testing and verification" section (or any collapsed section) in this text; there is only an inline link `[Benchmark scripts, samples and profiles](PROOF_URL)` whose target is an unreplaced placeholder. If a working link or collapsed section were present, I would open it to check the raw per-run timings behind the six-call medians, the attach/detach durations, and the `qubesd` profile showing where the remaining 75 ms stall and 64 `XMLDesc` calls come from.

## README.md

Cut text: `/srv/lanes/council/REV-1047-BEN-R4-WRITE-SOL-council/round-3/cut-README.md` (2 cuts applied, 0 not found in the text).

### Cuts

- DELETE "and collection of `FACTS-1047-BEN-R4.md`"
- DELETE "council"

### Reader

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
