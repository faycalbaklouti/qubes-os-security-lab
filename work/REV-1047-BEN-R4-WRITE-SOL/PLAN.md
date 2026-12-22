# Reply to Ben on #1047

Ben asked how the results change with more PVH qubes, whether the 3.2 s
`qvm-ls` call overlapped block attach or detach, and whether the other open
PRs help. His December 21 top-level comment points back to those questions.

## Options

1. One top-level reply with a small table and a proof link. Start with the
   direct answers: block listings barely grow with more PVH qubes on this
   branch, the earlier probe was concurrent, and the other server PRs help
   restart more than listing or attach. Use one table with `main` and `#1047`
   columns and labeled rows for the separate warm listing and single-shot
   runs. Put run counts, spreads, the four-build matrix, traces and replay
   scripts in the proof. Ben asked for the parallel check and stacked PRs
   in the same comment, so keep those answers together.
2. Put all results in the reply. This puts the full matrix one click closer,
   but makes the distinction between the new experiment, the old maximum,
   and the untested USB/GUI path harder to see.

## Evidence and limits

- These are nested Qubes OS 4.4.1 Rdevel timings, with host and dom0 KSM off.
  Use the RPM and commit records for exact provenance. The scaling run and
  concurrency run are separate. At 30 running qubes (27 PVH qubes, 2 HVM
  qubes and dom0), the forty warm block listings per build gave 2,938 ms
  on `main` and 369 ms on `#1047`. At eight running they gave 2,213 ms and
  352 ms, respectively. The 30-qube PCI medians were 1,003 ms and 761 ms.
- `virt_mode` validation is not on those listings or on block attach/detach.
  In the same boot, replacing 10 PVH qubes with booted HVM qubes raised the
  warm block median on `main` from 2,963 to 3,187 ms. OS-less HVM qubes drew
  14-15% CPU each, which points to CPU load in the older run with 22 of them.
- The earlier `qvm-ls --raw-list` loop ran through attach, detach and the
  pauses between them. The 3.2 s peak lines up with `detachDevice` by
  reconstruction, not direct profiling.
- Launch `qvm-ls` 100 ms into each operation: six overlaps each. The idle
  medians were 157 and 163 ms. Attach medians were 847 and 213 ms, and
  detach medians 918 and 235 ms, on `main` and `#1047`. Profiling measures
  the `admin.vm.device.block.Available` scan separately from synchronous
  `attachDevice` and `detachDevice`. The attach stall drops from 796-839
  to 71-76 ms; `XMLDesc` calls drop from 1,514 to 64.
- `qubes-core-admin` #1046, #1049, #1050 and #1051 lower the median
  `qubesd` restart from 778 ms on `#1047` alone to 658 ms (1,346 ms on
  `main`; eight restarts each). The listing and concurrent tests show
  smaller gains. `qubes-core-admin-client` `main` plus
  QubesOS/qubes-core-admin-client#541 adds no clear one-shot `qvm-ls` gain.
- Ask whether to keep `Fixes QubesOS/qubes-issues#9902`. The synchronous
  libvirt calls remain and neither `qvm-usb attach` nor GUI responsiveness
  was tested. Any later change would need the commit message and body.
- End with the parenthesized AI disclosure. The proof has an actual-model
  table for the benchmark, raw-sample checks, writing and council review.
  Use `PROOF_URL` so the judge can fill a commit permalink. Check that
  every number in the comment has a counterpart on the proof page.

Prefer option 1. Keep the current `Fixes` line unless Ben asks for a change.
Queue one top-level comment against both source URLs, never a branch update.
