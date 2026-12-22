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
